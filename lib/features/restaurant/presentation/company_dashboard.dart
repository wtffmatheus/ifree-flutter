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

/// Painel da empresa: números das vagas publicadas e gestão de cada vaga.
class CompanyDashboard extends ConsumerStatefulWidget {
  const CompanyDashboard({super.key});

  @override
  ConsumerState<CompanyDashboard> createState() => _CompanyDashboardState();
}

class _CompanyDashboardState extends ConsumerState<CompanyDashboard> {
  Stream<List<VagaModel>>? _vagas;
  String _filtro = 'ativa';

  @override
  void initState() {
    super.initState();
    _subscribe();
  }

  void _subscribe() {
    final user = ref.read(firebaseAuthProvider).currentUser;
    _vagas = user == null
        ? null
        : ref.read(vagaRepositoryProvider).watchVagasDaEmpresa(user.uid);
  }

  Future<void> _mudarStatus(VagaModel vaga, String acao) async {
    final finalizar = acao == 'finalizar';
    final ok = await confirmAction(
      context,
      title: finalizar ? 'Finalizar a vaga?' : 'Cancelar a vaga?',
      message: finalizar
          ? 'A vaga sai da busca. Os candidatos aprovados continuam aparecendo para você avaliar.'
          : 'A vaga sai da busca e não recebe mais candidaturas.',
      confirmLabel: finalizar ? 'Finalizar vaga' : 'Cancelar vaga',
      cancelLabel: 'Manter aberta',
      destructive: !finalizar,
    );
    if (!ok) return;
    try {
      final repo = ref.read(vagaRepositoryProvider);
      if (finalizar) {
        await repo.encerrarVaga(vaga.id);
      } else {
        await repo.cancelarVaga(vaga.id);
      }
      if (mounted) {
        AppSnack.success(
          context,
          finalizar ? 'Vaga finalizada.' : 'Vaga cancelada.',
        );
      }
    } catch (_) {
      if (mounted) AppSnack.error(context, 'Não foi possível atualizar a vaga.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(currentUserDataProvider).value ?? {};
    final nome = (profile['companyName'] ?? profile['name'] ?? '').toString();

    return StreamBuilder<List<VagaModel>>(
      stream: _vagas,
      builder: (context, snap) {
        final vagas = snap.data ?? const <VagaModel>[];
        int contar(String s) => vagas.where((v) => v.status == s).length;
        final lista = switch (_filtro) {
          'ativa' => vagas.where((v) => v.status == 'ativa').toList(),
          'encerradas' => vagas.where((v) => v.status != 'ativa').toList(),
          _ => vagas,
        };

        return ListView(
          padding: pagePadding(context),
          children: [
            PageHeader(
              title: nome.isEmpty ? 'Painel da empresa' : nome,
              subtitle: 'Publique diárias e escolha quem vai trabalhar com você.',
              actions: [
                FilledButton.icon(
                  onPressed: () => context.go('/company/create-vacancy'),
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Publicar vaga'),
                ),
              ],
            ),
            if (profile.isNotEmpty && profile['profileComplete'] != true) ...[
              const SizedBox(height: AppSpacing.lg),
              AppCard(
                onTap: () => context.go('/company/profile'),
                color: Theme.of(context).colorScheme.primaryContainer,
                child: Row(
                  children: [
                    Icon(
                      Icons.storefront_outlined,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text(
                        'Complete o perfil do estabelecimento (telefone e endereço) para passar mais confiança aos freelancers.',
                      ),
                    ),
                    const Icon(Icons.chevron_right_rounded),
                  ],
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.xl),
            LayoutBuilder(
              builder: (context, c) {
                final cols = c.maxWidth >= 760 ? 4 : 2;
                final w = (c.maxWidth - 12 * (cols - 1)) / cols;
                final tiles = [
                  StatTile(
                    label: 'Publicadas',
                    value: snap.hasData ? '${vagas.length}' : '–',
                    icon: Icons.work_outline_rounded,
                  ),
                  StatTile(
                    label: 'Abertas',
                    value: '${contar('ativa')}',
                    icon: Icons.radio_button_checked_rounded,
                    accent: AppColors.success,
                  ),
                  StatTile(
                    label: 'Finalizadas',
                    value: '${contar('finalizada')}',
                    icon: Icons.flag_outlined,
                    accent: AppColors.info,
                  ),
                  StatTile(
                    label: 'Canceladas',
                    value: '${contar('cancelada')}',
                    icon: Icons.block_rounded,
                    accent: AppColors.textSecondary,
                  ),
                ];
                return Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    for (final t in tiles) SizedBox(width: w, child: t),
                  ],
                );
              },
            ),
            const SizedBox(height: AppSpacing.xl),
            const SectionTitle(title: 'Suas vagas'),
            const SizedBox(height: AppSpacing.md),
            SegmentedButton<String>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: 'ativa', label: Text('Abertas')),
                ButtonSegment(value: 'encerradas', label: Text('Encerradas')),
                ButtonSegment(value: 'todas', label: Text('Todas')),
              ],
              selected: {_filtro},
              onSelectionChanged: (s) => setState(() => _filtro = s.first),
            ),
            const SizedBox(height: AppSpacing.lg),
            if (snap.hasError)
              ErrorState(
                message: 'Não foi possível carregar suas vagas.',
                onRetry: () => setState(_subscribe),
              )
            else if (!snap.hasData && _vagas != null)
              const LoadingCards(count: 2, height: 170)
            else if (lista.isEmpty)
              EmptyState(
                icon: Icons.post_add_rounded,
                title: vagas.isEmpty
                    ? 'Publique sua primeira vaga'
                    : 'Nenhuma vaga neste filtro',
                message: vagas.isEmpty
                    ? 'Informe a função, a data, o horário e o valor da diária. Os freelancers veem na hora.'
                    : 'Troque o filtro para ver as outras vagas.',
                actionLabel: vagas.isEmpty ? 'Publicar vaga' : null,
                onAction: vagas.isEmpty
                    ? () => context.go('/company/create-vacancy')
                    : null,
              )
            else
              ResponsiveCardGrid(
                maxColumns: 2,
                children: [
                  for (final vaga in lista)
                    _CompanyJobCard(
                      vaga: vaga,
                      onCandidates: () =>
                          context.go('/company/candidates/${vaga.id}'),
                      onEdit: () =>
                          context.go('/company/vaga/${vaga.id}/editar'),
                      onFinish: () => _mudarStatus(vaga, 'finalizar'),
                      onCancel: () => _mudarStatus(vaga, 'cancelar'),
                    ),
                ],
              ),
          ],
        );
      },
    );
  }
}

class _CompanyJobCard extends ConsumerStatefulWidget {
  final VagaModel vaga;
  final VoidCallback onCandidates;
  final VoidCallback onEdit;
  final VoidCallback onFinish;
  final VoidCallback onCancel;

  const _CompanyJobCard({
    required this.vaga,
    required this.onCandidates,
    required this.onEdit,
    required this.onFinish,
    required this.onCancel,
  });

  @override
  ConsumerState<_CompanyJobCard> createState() => _CompanyJobCardState();
}

class _CompanyJobCardState extends ConsumerState<_CompanyJobCard> {
  late final Stream<QuerySnapshot<Map<String, dynamic>>> _candidaturas = ref
      .read(vagaRepositoryProvider)
      .watchCandidaturas(widget.vaga.id);

  @override
  Widget build(BuildContext context) {
    final vaga = widget.vaga;
    final theme = Theme.of(context);

    return JobCard(
      vaga: vaga,
      showStatus: true,
      onTap: widget.onCandidates,
      footer: Container(
        padding: const EdgeInsets.fromLTRB(16, 4, 8, 8),
        child: Row(
          children: [
            Expanded(
              child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: _candidaturas,
                builder: (context, snap) {
                  final docs = snap.data?.docs ?? const [];
                  final pendentes = docs
                      .where((d) => d.data()['status'] == 'em_analise')
                      .length;
                  final total = docs
                      .where(
                        (d) =>
                            d.data()['status'] != 'cancelada_pelo_freelancer',
                      )
                      .length;
                  final texto = !snap.hasData
                      ? 'Carregando candidatos...'
                      : total == 0
                      ? 'Nenhum candidato ainda'
                      : '$total ${total == 1 ? 'candidato' : 'candidatos'}'
                            '${pendentes > 0 ? ', $pendentes aguardando' : ''}';
                  return Row(
                    children: [
                      Icon(
                        Icons.people_alt_outlined,
                        size: 18,
                        color: pendentes > 0
                            ? theme.colorScheme.primary
                            : theme.colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          texto,
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: pendentes > 0
                                ? theme.colorScheme.onSurface
                                : null,
                            fontWeight: pendentes > 0 ? FontWeight.w600 : null,
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
            TextButton(
              onPressed: widget.onCandidates,
              child: const Text('Ver candidatos'),
            ),
            if (vaga.isAtiva)
              PopupMenuButton<String>(
                tooltip: 'Mais ações',
                onSelected: (v) {
                  if (v == 'editar') widget.onEdit();
                  if (v == 'finalizar') widget.onFinish();
                  if (v == 'cancelar') widget.onCancel();
                },
                itemBuilder: (context) => const [
                  PopupMenuItem(
                    value: 'editar',
                    child: ListTile(
                      leading: Icon(Icons.edit_outlined),
                      title: Text('Editar vaga'),
                    ),
                  ),
                  PopupMenuItem(
                    value: 'finalizar',
                    child: ListTile(
                      leading: Icon(Icons.flag_outlined),
                      title: Text('Finalizar vaga'),
                    ),
                  ),
                  PopupMenuItem(
                    value: 'cancelar',
                    child: ListTile(
                      leading: Icon(Icons.block_rounded),
                      title: Text('Cancelar vaga'),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
