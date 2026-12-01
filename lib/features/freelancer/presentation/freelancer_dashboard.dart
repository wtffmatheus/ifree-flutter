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

/// Início do freelancer: resumo das candidaturas, próximos trabalhos,
/// atalhos por categoria e vagas recentes.
class FreelancerDashboard extends ConsumerStatefulWidget {
  const FreelancerDashboard({super.key});

  @override
  ConsumerState<FreelancerDashboard> createState() =>
      _FreelancerDashboardState();
}

class _FreelancerDashboardState extends ConsumerState<FreelancerDashboard> {
  late Stream<List<VagaModel>> _vagas;
  Stream<QuerySnapshot<Map<String, dynamic>>>? _candidaturas;

  @override
  void initState() {
    super.initState();
    _subscribe();
  }

  // Os streams são criados uma vez (e não a cada build) para não reabrir
  // a consulta no Firestore toda vez que a tela redesenha.
  void _subscribe() {
    final repo = ref.read(vagaRepositoryProvider);
    final user = ref.read(firebaseAuthProvider).currentUser;
    _vagas = repo.watchVagasAtivas();
    _candidaturas = user == null
        ? null
        : repo.watchMinhasCandidaturas(user.uid);
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(firebaseAuthProvider).currentUser;
    final profile = ref.watch(currentUserDataProvider).value;
    final name = (profile?['name'] ?? user?.displayName ?? '').toString();
    final firstName = name.trim().split(' ').first;

    return StreamBuilder<List<VagaModel>>(
      stream: _vagas,
      builder: (context, vagasSnap) {
        return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: _candidaturas,
          builder: (context, candSnap) {
            final vagas = vagasSnap.data ?? const <VagaModel>[];
            final candidaturas = (candSnap.data?.docs ?? const [])
                .map((d) => d.data())
                .toList();
            int count(String s) =>
                candidaturas.where((c) => c['status'] == s).length;
            final aprovadas = candidaturas
                .where((c) => c['status'] == 'aprovado')
                .toList();

            return RefreshIndicator(
              onRefresh: () async => setState(_subscribe),
              child: ListView(
                padding: pagePadding(context),
                children: [
                  PageHeader(
                    title: firstName.isEmpty ? 'Olá!' : 'Olá, $firstName',
                    subtitle:
                        'Veja as diárias abertas e o andamento das suas candidaturas.',
                    actions: [
                      FilledButton.icon(
                        onPressed: () => context.go('/freelancer/search'),
                        icon: const Icon(Icons.search_rounded),
                        label: const Text('Buscar vagas'),
                      ),
                    ],
                  ),
                  if (profile != null && profile['profileComplete'] != true) ...[
                    const SizedBox(height: AppSpacing.lg),
                    _ProfileNudge(
                      onTap: () => context.go('/freelancer/profile'),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.xl),
                  _StatsGrid(
                    tiles: [
                      StatTile(
                        label: 'Vagas abertas',
                        value: vagasSnap.hasData ? '${vagas.length}' : '–',
                        icon: Icons.work_outline_rounded,
                      ),
                      StatTile(
                        label: 'Em análise',
                        value: '${count('em_analise')}',
                        icon: Icons.schedule_rounded,
                        accent: AppColors.warning,
                      ),
                      StatTile(
                        label: 'Aprovadas',
                        value: '${count('aprovado')}',
                        icon: Icons.check_circle_outline_rounded,
                        accent: AppColors.success,
                      ),
                      StatTile(
                        label: 'Concluídos',
                        value: '${count('concluido')}',
                        icon: Icons.task_alt_rounded,
                        accent: AppColors.info,
                      ),
                    ],
                  ),
                  if (aprovadas.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.xl),
                    SectionTitle(
                      title: 'Próximos trabalhos',
                      actionLabel: 'Ver candidaturas',
                      onAction: () => context.go('/freelancer/my-jobs'),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    for (final c in aprovadas.take(3))
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _UpcomingJob(data: c),
                      ),
                  ],
                  const SizedBox(height: AppSpacing.xl),
                  const SectionTitle(title: 'Buscar por função'),
                  const SizedBox(height: AppSpacing.md),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final categoria in VagaModel.categorias)
                        if (categoria != 'Outro')
                          ActionChip(
                            avatar: Icon(jobCategoryIcon(categoria), size: 18),
                            label: Text(categoria),
                            onPressed: () => context.go(
                              Uri(
                                path: '/freelancer/search',
                                queryParameters: {'tipo': categoria},
                              ).toString(),
                            ),
                          ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  SectionTitle(
                    title: 'Vagas recentes',
                    actionLabel: 'Ver todas',
                    onAction: () => context.go('/freelancer/search'),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  if (vagasSnap.hasError)
                    ErrorState(
                      message: 'Não foi possível carregar as vagas.',
                      onRetry: () => setState(_subscribe),
                    )
                  else if (!vagasSnap.hasData)
                    const LoadingCards(count: 2, height: 150)
                  else if (vagas.isEmpty)
                    const EmptyState(
                      icon: Icons.work_off_outlined,
                      title: 'Nenhuma vaga aberta agora',
                      message:
                          'Quando uma empresa publicar uma diária, ela aparece aqui.',
                    )
                  else
                    ResponsiveCardGrid(
                      children: [
                        for (final vaga in vagas.take(6))
                          JobCard(
                            vaga: vaga,
                            onTap: () =>
                                context.go('/freelancer/vaga/${vaga.id}'),
                          ),
                      ],
                    ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _StatsGrid extends StatelessWidget {
  final List<Widget> tiles;

  const _StatsGrid({required this.tiles});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 760 ? 4 : 2;
        const gap = 12.0;
        final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final t in tiles) SizedBox(width: width, child: t),
          ],
        );
      },
    );
  }
}

class _ProfileNudge extends StatelessWidget {
  final VoidCallback onTap;

  const _ProfileNudge({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppCard(
      onTap: onTap,
      color: theme.colorScheme.primaryContainer,
      child: Row(
        children: [
          Icon(Icons.account_circle_outlined, color: theme.colorScheme.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Complete seu perfil', style: theme.textTheme.titleSmall),
                Text(
                  'Cidade, telefone e habilidades ajudam a empresa a escolher você.',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: theme.colorScheme.primary),
        ],
      ),
    );
  }
}

class _UpcomingJob extends StatelessWidget {
  final Map<String, dynamic> data;

  const _UpcomingJob({required this.data});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final vagaId = data['vagaId']?.toString() ?? '';
    return AppCard(
      padding: const EdgeInsets.all(12),
      onTap: vagaId.isEmpty
          ? null
          : () => context.go('/freelancer/vaga/$vagaId'),
      child: Row(
        children: [
          DateBlock(data: data['data']?.toString() ?? '', size: 48),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  data['titulo']?.toString() ?? 'Vaga',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall,
                ),
                Text(
                  [
                    data['empresa']?.toString() ?? '',
                    data['horario']?.toString() ?? '',
                  ].where((t) => t.isNotEmpty).join(', '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const StatusBadge(status: 'aprovado'),
        ],
      ),
    );
  }
}
