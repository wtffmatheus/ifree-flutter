import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/models/vaga_model.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../core/widgets/responsive.dart';

/// Detalhes de uma vaga, com candidatura, acompanhamento e conversa.
/// Tem endereço próprio (/freelancer/vaga/ID), então funciona com F5,
/// botão voltar do navegador e link compartilhado.
class JobDetailScreen extends ConsumerStatefulWidget {
  final String vagaId;

  const JobDetailScreen({super.key, required this.vagaId});

  @override
  ConsumerState<JobDetailScreen> createState() => _JobDetailScreenState();
}

class _JobDetailScreenState extends ConsumerState<JobDetailScreen> {
  late final Stream<VagaModel?> _vaga;
  Stream<Map<String, dynamic>?>? _candidatura;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final repo = ref.read(vagaRepositoryProvider);
    final user = ref.read(firebaseAuthProvider).currentUser;
    _vaga = repo.watchVaga(widget.vagaId);
    if (user != null) {
      _candidatura = repo.watchMinhaCandidatura(
        freelancerId: user.uid,
        vagaId: widget.vagaId,
      );
    }
  }

  String _erro(Object e) => e.toString().replaceFirst('Exception: ', '');

  Future<void> _candidatar(VagaModel vaga) async {
    final user = ref.read(firebaseAuthProvider).currentUser;
    if (user == null) return;

    final ok = await confirmAction(
      context,
      title: 'Enviar candidatura?',
      message:
          'A empresa ${vaga.empresa} vai ver seu perfil e responder pelo iFree.',
      confirmLabel: 'Enviar candidatura',
    );
    if (!ok || !mounted) return;

    setState(() => _busy = true);
    try {
      final perfil =
          await ref.read(authRepositoryProvider).getUserData(user.uid) ?? {};
      await ref
          .read(vagaRepositoryProvider)
          .candidatar(
            vagaId: vaga.id,
            freelancerId: user.uid,
            freelancerData: perfil,
          );
      if (mounted) AppSnack.success(context, 'Candidatura enviada.');
    } catch (e) {
      if (mounted) AppSnack.error(context, _erro(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _cancelar(VagaModel vaga) async {
    final user = ref.read(firebaseAuthProvider).currentUser;
    if (user == null) return;
    final ok = await confirmAction(
      context,
      title: 'Cancelar candidatura?',
      message: 'A empresa será avisada. Não é possível se candidatar de novo.',
      confirmLabel: 'Cancelar candidatura',
      cancelLabel: 'Manter',
      destructive: true,
    );
    if (!ok || !mounted) return;

    setState(() => _busy = true);
    try {
      await ref
          .read(vagaRepositoryProvider)
          .cancelarCandidatura(vagaId: vaga.id, freelancerId: user.uid);
      if (mounted) AppSnack.success(context, 'Candidatura cancelada.');
    } catch (e) {
      if (mounted) AppSnack.error(context, _erro(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _conversar(VagaModel vaga) async {
    final user = ref.read(firebaseAuthProvider).currentUser;
    if (user == null) return;
    setState(() => _busy = true);
    try {
      final perfil =
          await ref.read(authRepositoryProvider).getUserData(user.uid) ?? {};
      final id = await ref
          .read(chatRepositoryProvider)
          .createOrGetConversation(
            vagaId: vaga.id,
            empresaId: vaga.empresaId,
            freelancerId: user.uid,
            empresaName: vaga.empresa,
            freelancerName: perfil['name']?.toString() ?? 'Freelancer',
            vagaTitulo: vaga.titulo,
          );
      if (!mounted) return;
      context.go(
        Uri(
          path: '/chat',
          queryParameters: {'conversationId': id, 'title': vaga.empresa},
        ).toString(),
      );
    } catch (_) {
      if (mounted) AppSnack.error(context, 'Não foi possível abrir a conversa.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<VagaModel?>(
      stream: _vaga,
      builder: (context, snap) {
        Widget body;
        VagaModel? vaga;

        if (snap.hasError) {
          body = const Padding(
            padding: EdgeInsets.all(16),
            child: ErrorState(message: 'Não foi possível carregar a vaga.'),
          );
        } else if (snap.connectionState == ConnectionState.waiting) {
          body = const Padding(
            padding: EdgeInsets.all(16),
            child: LoadingCards(count: 2, height: 180),
          );
        } else if (snap.data == null) {
          body = Padding(
            padding: const EdgeInsets.all(16),
            child: EmptyState(
              icon: Icons.search_off_rounded,
              title: 'Vaga não encontrada',
              message: 'Ela pode ter sido removida pela empresa.',
              actionLabel: 'Ver outras vagas',
              onAction: () => context.go('/freelancer/search'),
            ),
          );
        } else {
          vaga = snap.data!;
          body = StreamBuilder<Map<String, dynamic>?>(
            stream: _candidatura,
            builder: (context, candSnap) => _content(vaga!, candSnap.data),
          );
        }

        return Scaffold(
          appBar: AppBar(
            leading: const BackTo('/freelancer/search'),
            title: const Text('Detalhes da vaga'),
          ),
          body: body,
        );
      },
    );
  }

  Widget _content(VagaModel vaga, Map<String, dynamic>? candidatura) {
    final wide = MediaQuery.sizeOf(context).width >= Breakpoints.desktop;
    final action = _ActionPanel(
      vaga: vaga,
      candidatura: candidatura,
      busy: _busy,
      onApply: () => _candidatar(vaga),
      onCancel: () => _cancelar(vaga),
      onChat: () => _conversar(vaga),
    );

    final details = _Details(vaga: vaga);

    if (wide) {
      return SingleChildScrollView(
        padding: pagePadding(context),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(flex: 3, child: details),
            const SizedBox(width: AppSpacing.xl),
            Expanded(flex: 2, child: action),
          ],
        ),
      );
    }

    return ListView(
      padding: pagePadding(context),
      children: [details, const SizedBox(height: AppSpacing.lg), action],
    );
  }
}

class _Details extends StatelessWidget {
  final VagaModel vaga;

  const _Details({required this.vaga});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCard(
          padding: const EdgeInsets.all(20),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DateBlock(data: vaga.data, size: 64),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        vaga.titulo,
                        style: theme.textTheme.headlineSmall,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(vaga.empresa, style: theme.textTheme.bodyLarge),
                    const SizedBox(height: 10),
                    StatusBadge(status: vaga.status),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        AppCard(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          child: Column(
            children: [
              _Row(
                icon: jobCategoryIcon(vaga.tipo),
                label: 'Função',
                value: vaga.tipo,
              ),
              _Row(
                icon: Icons.event_rounded,
                label: 'Data',
                value: vaga.data.isEmpty ? 'A combinar' : vaga.data,
              ),
              _Row(
                icon: Icons.schedule_rounded,
                label: 'Horário',
                value: vaga.horario.isEmpty ? 'A combinar' : vaga.horario,
              ),
              _Row(
                icon: Icons.place_outlined,
                label: 'Local',
                value: vaga.local,
              ),
              _Row(
                icon: Icons.groups_outlined,
                label: 'Profissionais',
                value: vaga.quantidade == 1
                    ? '1 pessoa'
                    : '${vaga.quantidade} pessoas',
                last: true,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        AppCard(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Sobre o trabalho', style: theme.textTheme.titleMedium),
              const SizedBox(height: 8),
              Text(
                vaga.descricao.isEmpty
                    ? 'A empresa não incluiu uma descrição.'
                    : vaga.descricao,
                style: theme.textTheme.bodyLarge,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Row extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final bool last;

  const _Row({
    required this.icon,
    required this.label,
    required this.value,
    this.last = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        border: last
            ? null
            : Border(bottom: BorderSide(color: theme.colorScheme.outline)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 20, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(width: 12),
          Text(label, style: theme.textTheme.bodyMedium),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: theme.textTheme.titleSmall,
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionPanel extends StatelessWidget {
  final VagaModel vaga;
  final Map<String, dynamic>? candidatura;
  final bool busy;
  final VoidCallback onApply;
  final VoidCallback onCancel;
  final VoidCallback onChat;

  const _ActionPanel({
    required this.vaga,
    required this.candidatura,
    required this.busy,
    required this.onApply,
    required this.onCancel,
    required this.onChat,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final status = candidatura?['status']?.toString();

    final List<Widget> children = [
      Text('Valor da diária', style: theme.textTheme.bodyMedium),
      const SizedBox(height: 2),
      Text(
        formatMoney(vaga.valor),
        style: theme.textTheme.displaySmall?.copyWith(
          color: theme.colorScheme.primary,
        ),
      ),
      const SizedBox(height: 4),
      Text(
        'Pagamento combinado diretamente com a empresa.',
        style: theme.textTheme.bodySmall,
      ),
      const SizedBox(height: 20),
    ];

    Widget spinner() => const SizedBox(
      width: 22,
      height: 22,
      child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white),
    );

    if (status == null) {
      if (vaga.isAtiva) {
        children.add(
          FilledButton.icon(
            onPressed: busy ? null : onApply,
            icon: busy ? spinner() : const Icon(Icons.send_rounded),
            label: const Text('Candidatar-me'),
          ),
        );
      } else {
        children.add(
          Text(
            'Esta vaga não está mais recebendo candidaturas.',
            style: theme.textTheme.bodyMedium,
          ),
        );
      }
    } else {
      final info = StatusInfo.of(status);
      children.addAll([
        Row(
          children: [
            Text('Sua candidatura', style: theme.textTheme.titleSmall),
            const Spacer(),
            StatusBadge(status: status),
          ],
        ),
        const SizedBox(height: 8),
        Text(_explicacao(status), style: theme.textTheme.bodyMedium),
        const SizedBox(height: 16),
      ]);
      if (status == 'aprovado' || status == 'concluido') {
        children.add(
          FilledButton.icon(
            onPressed: busy ? null : onChat,
            icon: const Icon(Icons.forum_outlined),
            label: const Text('Conversar com a empresa'),
          ),
        );
      }
      if (status == 'em_analise') {
        children.add(
          OutlinedButton.icon(
            onPressed: busy ? null : onCancel,
            icon: Icon(info.icon),
            label: const Text('Cancelar candidatura'),
          ),
        );
      }
    }

    return AppCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }

  String _explicacao(String status) {
    switch (status) {
      case 'aprovado':
        return 'Você foi aprovado. Combine os detalhes com a empresa pela conversa.';
      case 'recusado':
        return 'A empresa escolheu outro profissional desta vez.';
      case 'concluido':
        return 'Trabalho concluído. A avaliação aparece no seu perfil.';
      case 'cancelada_pelo_freelancer':
        return 'Você cancelou esta candidatura.';
      default:
        return 'A empresa ainda vai analisar seu perfil. Você recebe uma notificação quando houver resposta.';
    }
  }
}
