import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/models/vaga_model.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../core/widgets/responsive.dart';

/// Candidatos de uma vaga: aprovar, recusar, conversar e finalizar com avaliação.
class CandidatesScreen extends ConsumerStatefulWidget {
  final String vagaId;

  const CandidatesScreen({super.key, required this.vagaId});

  @override
  ConsumerState<CandidatesScreen> createState() => _CandidatesScreenState();
}

class _CandidatesScreenState extends ConsumerState<CandidatesScreen> {
  late final Stream<VagaModel?> _vaga;
  late final Stream<QuerySnapshot<Map<String, dynamic>>> _candidaturas;
  String? _ocupado;

  @override
  void initState() {
    super.initState();
    final repo = ref.read(vagaRepositoryProvider);
    _vaga = repo.watchVaga(widget.vagaId);
    _candidaturas = repo.watchCandidaturas(widget.vagaId);
  }

  Future<void> _status(
    String freelancerId,
    String status,
    VagaModel vaga,
    int aprovados,
  ) async {
    if (status == 'aprovado' && aprovados >= vaga.quantidade) {
      final ok = await confirmAction(
        context,
        title: 'Aprovar mais um?',
        message:
            'A vaga pede ${vaga.quantidade} ${vaga.quantidade == 1 ? 'pessoa' : 'pessoas'} '
            'e você já aprovou $aprovados.',
        confirmLabel: 'Aprovar mesmo assim',
      );
      if (!ok || !mounted) return;
    }
    if (status == 'recusado') {
      final ok = await confirmAction(
        context,
        title: 'Recusar candidato?',
        message: 'O freelancer recebe uma notificação de que não foi selecionado.',
        confirmLabel: 'Recusar',
        destructive: true,
      );
      if (!ok) return;
    }
    setState(() => _ocupado = freelancerId);
    try {
      await ref
          .read(vagaRepositoryProvider)
          .atualizarStatusCandidatura(
            vagaId: widget.vagaId,
            freelancerId: freelancerId,
            status: status,
          );
      if (mounted) {
        AppSnack.success(
          context,
          status == 'aprovado' ? 'Candidato aprovado.' : 'Candidato recusado.',
        );
      }
    } catch (_) {
      if (mounted) AppSnack.error(context, 'Não foi possível atualizar.');
    } finally {
      if (mounted) setState(() => _ocupado = null);
    }
  }

  Future<void> _chat(String freelancerId, String nome, VagaModel vaga) async {
    final user = ref.read(firebaseAuthProvider).currentUser;
    if (user == null) return;
    setState(() => _ocupado = freelancerId);
    try {
      final id = await ref
          .read(chatRepositoryProvider)
          .createOrGetConversation(
            vagaId: vaga.id,
            empresaId: user.uid,
            freelancerId: freelancerId,
            empresaName: vaga.empresa,
            freelancerName: nome,
            vagaTitulo: vaga.titulo,
          );
      if (!mounted) return;
      context.go(
        Uri(
          path: '/chat',
          queryParameters: {'conversationId': id, 'title': nome},
        ).toString(),
      );
    } catch (_) {
      if (mounted) AppSnack.error(context, 'Não foi possível abrir a conversa.');
    } finally {
      if (mounted) setState(() => _ocupado = null);
    }
  }

  Future<void> _finalizar(String freelancerId, String nome) async {
    final result = await showDialog<_Avaliacao>(
      context: context,
      builder: (_) => _RatingDialog(nome: nome),
    );
    if (result == null) return;
    setState(() => _ocupado = freelancerId);
    try {
      await ref
          .read(vagaRepositoryProvider)
          .finalizarJobComAvaliacao(
            vagaId: widget.vagaId,
            freelancerId: freelancerId,
            rating: result.nota.toDouble(),
            comment: result.comentario,
          );
      if (mounted) AppSnack.success(context, 'Trabalho concluído e avaliado.');
    } catch (e) {
      if (mounted) {
        AppSnack.error(context, e.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => _ocupado = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: const BackTo('/company'),
        title: const Text('Candidatos'),
      ),
      body: StreamBuilder<VagaModel?>(
        stream: _vaga,
        builder: (context, vagaSnap) {
          final vaga = vagaSnap.data;
          if (vagaSnap.connectionState == ConnectionState.waiting) {
            return const Padding(
              padding: EdgeInsets.all(16),
              child: LoadingCards(count: 3),
            );
          }
          if (vaga == null) {
            return Padding(
              padding: const EdgeInsets.all(16),
              child: EmptyState(
                icon: Icons.search_off_rounded,
                title: 'Vaga não encontrada',
                actionLabel: 'Voltar ao painel',
                onAction: () => context.go('/company'),
              ),
            );
          }
          return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: _candidaturas,
            builder: (context, snap) {
              final docs = snap.data?.docs ?? const [];
              final aprovados = docs
                  .where(
                    (d) =>
                        d.data()['status'] == 'aprovado' ||
                        d.data()['status'] == 'concluido',
                  )
                  .length;

              return ListView(
                padding: pagePadding(context),
                children: [
                  _VagaResumo(vaga: vaga, aprovados: aprovados),
                  const SizedBox(height: AppSpacing.xl),
                  SectionTitle(
                    title: docs.isEmpty
                        ? 'Candidatos'
                        : 'Candidatos (${docs.length})',
                  ),
                  const SizedBox(height: AppSpacing.md),
                  if (snap.hasError)
                    const ErrorState(
                      message: 'Não foi possível carregar os candidatos.',
                    )
                  else if (!snap.hasData)
                    const LoadingCards(count: 2, height: 140)
                  else if (docs.isEmpty)
                    const EmptyState(
                      icon: Icons.hourglass_empty_rounded,
                      title: 'Ninguém se candidatou ainda',
                      message:
                          'A vaga já aparece na busca dos freelancers. Você recebe uma notificação a cada candidatura.',
                    )
                  else
                    ResponsiveCardGrid(
                      maxColumns: 2,
                      children: [
                        for (final doc in docs)
                          _CandidateCard(
                            freelancerId: doc.id,
                            data: doc.data(),
                            busy: _ocupado == doc.id,
                            onApprove: () =>
                                _status(doc.id, 'aprovado', vaga, aprovados),
                            onReject: () =>
                                _status(doc.id, 'recusado', vaga, aprovados),
                            onChat: (nome) => _chat(doc.id, nome, vaga),
                            onFinish: (nome) => _finalizar(doc.id, nome),
                          ),
                      ],
                    ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

class _VagaResumo extends StatelessWidget {
  final VagaModel vaga;
  final int aprovados;

  const _VagaResumo({required this.vaga, required this.aprovados});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppCard(
      padding: const EdgeInsets.all(20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DateBlock(data: vaga.data, size: 60),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(vaga.titulo, style: theme.textTheme.titleLarge),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 14,
                  runSpacing: 6,
                  children: [
                    if (vaga.horario.isNotEmpty)
                      InfoPill(icon: Icons.schedule_rounded, label: vaga.horario),
                    InfoPill(icon: Icons.place_outlined, label: vaga.local),
                    InfoPill(
                      icon: Icons.payments_outlined,
                      label: formatMoney(vaga.valor),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    StatusBadge(status: vaga.status),
                    Text(
                      '$aprovados de ${vaga.quantidade} '
                      '${vaga.quantidade == 1 ? 'vaga preenchida' : 'vagas preenchidas'}',
                      style: theme.textTheme.labelMedium,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CandidateCard extends ConsumerStatefulWidget {
  final String freelancerId;
  final Map<String, dynamic> data;
  final bool busy;
  final VoidCallback onApprove;
  final VoidCallback onReject;
  final ValueChanged<String> onChat;
  final ValueChanged<String> onFinish;

  const _CandidateCard({
    required this.freelancerId,
    required this.data,
    required this.busy,
    required this.onApprove,
    required this.onReject,
    required this.onChat,
    required this.onFinish,
  });

  @override
  ConsumerState<_CandidateCard> createState() => _CandidateCardState();
}

class _CandidateCardState extends ConsumerState<_CandidateCard> {
  // Perfil do freelancer (habilidades, nota, bio). A regra do Firestore
  // permite que a empresa leia perfis de freelancer.
  late final Future<Map<String, dynamic>?> _perfil = ref
      .read(authRepositoryProvider)
      .getUserData(widget.freelancerId)
      .catchError((_) => null);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final d = widget.data;
    final status = d['status']?.toString() ?? 'em_analise';
    final nome = (d['freelancerName']?.toString().trim().isNotEmpty ?? false)
        ? d['freelancerName'].toString()
        : 'Freelancer';
    final liberado = status == 'aprovado' || status == 'concluido';

    return AppCard(
      padding: const EdgeInsets.all(16),
      child: FutureBuilder<Map<String, dynamic>?>(
        future: _perfil,
        builder: (context, snap) {
          final p = snap.data ?? {};
          final media = (p['avaliacaoMedia'] as num?)?.toDouble() ?? 0;
          final total = (p['totalJobs'] as num?)?.toInt() ?? 0;
          final skills = p['skills'] is List
              ? (p['skills'] as List).map((e) => e.toString()).toList()
              : <String>[];
          final bio = p['bio']?.toString() ?? '';
          final cidade = (d['freelancerCity'] ?? p['city'] ?? '').toString();

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  UserAvatar(
                    name: nome,
                    photoUrl: d['freelancerPhotoUrl']?.toString(),
                    size: 48,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(nome, style: theme.textTheme.titleMedium),
                        Wrap(
                          spacing: 12,
                          children: [
                            if (cidade.isNotEmpty)
                              InfoPill(
                                icon: Icons.place_outlined,
                                label: cidade,
                              ),
                            InfoPill(
                              icon: Icons.star_rounded,
                              label: total == 0
                                  ? 'Sem avaliações'
                                  : '${media.toStringAsFixed(1)} ($total)',
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerLeft,
                child: StatusBadge(status: status),
              ),
              if (skills.isNotEmpty) ...[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final s in skills.take(5))
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(s, style: theme.textTheme.labelSmall),
                      ),
                  ],
                ),
              ],
              if (bio.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  bio,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium,
                ),
              ],
              if (liberado) ...[
                const SizedBox(height: 10),
                if ((d['freelancerPhone'] ?? '').toString().isNotEmpty)
                  InfoPill(
                    icon: Icons.phone_outlined,
                    label: d['freelancerPhone'].toString(),
                  ),
                if ((d['freelancerEmail'] ?? '').toString().isNotEmpty)
                  InfoPill(
                    icon: Icons.mail_outline_rounded,
                    label: d['freelancerEmail'].toString(),
                  ),
              ],
              if (status == 'concluido' && d['rating'] != null) ...[
                const SizedBox(height: 10),
                Text(
                  'Sua avaliação: ${(d['rating'] as num).toStringAsFixed(0)} de 5',
                  style: theme.textTheme.labelMedium,
                ),
              ],
              const SizedBox(height: 14),
              _actions(status, nome),
            ],
          );
        },
      ),
    );
  }

  Widget _actions(String status, String nome) {
    if (widget.busy) {
      return const Center(
        child: SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(strokeWidth: 2.4),
        ),
      );
    }
    final List<Widget> botoes = switch (status) {
      'em_analise' => [
        FilledButton(onPressed: widget.onApprove, child: const Text('Aprovar')),
        OutlinedButton(onPressed: widget.onReject, child: const Text('Recusar')),
      ],
      'recusado' => [
        OutlinedButton(
          onPressed: widget.onApprove,
          child: const Text('Aprovar mesmo assim'),
        ),
      ],
      'aprovado' => [
        FilledButton.icon(
          onPressed: () => widget.onFinish(nome),
          icon: const Icon(Icons.task_alt_rounded),
          label: const Text('Concluir e avaliar'),
        ),
        OutlinedButton.icon(
          onPressed: () => widget.onChat(nome),
          icon: const Icon(Icons.forum_outlined),
          label: const Text('Conversar'),
        ),
      ],
      'concluido' => [
        OutlinedButton.icon(
          onPressed: () => widget.onChat(nome),
          icon: const Icon(Icons.forum_outlined),
          label: const Text('Conversar'),
        ),
      ],
      _ => const [],
    };
    return Wrap(spacing: 8, runSpacing: 8, children: botoes);
  }
}

class _Avaliacao {
  final int nota;
  final String comentario;

  const _Avaliacao(this.nota, this.comentario);
}

class _RatingDialog extends StatefulWidget {
  final String nome;

  const _RatingDialog({required this.nome});

  @override
  State<_RatingDialog> createState() => _RatingDialogState();
}

class _RatingDialogState extends State<_RatingDialog> {
  int _nota = 0;
  final _comentario = TextEditingController();

  @override
  void dispose() {
    _comentario.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Avaliar ${widget.nome}'),
      content: SizedBox(
        width: 400,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'A avaliação aparece no perfil do freelancer e conclui o trabalho.',
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 1; i <= 5; i++)
                  IconButton(
                    tooltip: '$i ${i == 1 ? 'estrela' : 'estrelas'}',
                    isSelected: i <= _nota,
                    onPressed: () => setState(() => _nota = i),
                    icon: Icon(
                      i <= _nota
                          ? Icons.star_rounded
                          : Icons.star_outline_rounded,
                      color: AppColors.star,
                      size: 34,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _comentario,
              maxLines: 3,
              maxLength: 300,
              decoration: const InputDecoration(
                labelText: 'Comentário (opcional)',
                alignLabelWithHint: true,
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Voltar'),
        ),
        FilledButton(
          onPressed: _nota == 0
              ? null
              : () => Navigator.pop(
                  context,
                  _Avaliacao(_nota, _comentario.text.trim()),
                ),
          child: const Text('Concluir trabalho'),
        ),
      ],
    );
  }
}
