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

/// Painel administrativo (somente consulta). O acesso é bloqueado pelo router
/// e também pelas regras do Firestore, que só liberam a leitura geral ao admin.
class AdminDashboardPage extends ConsumerStatefulWidget {
  const AdminDashboardPage({super.key});

  @override
  ConsumerState<AdminDashboardPage> createState() => _AdminDashboardPageState();
}

class _AdminDashboardPageState extends ConsumerState<AdminDashboardPage> {
  late Future<List<int>> _numeros;
  late Stream<QuerySnapshot<Map<String, dynamic>>> _vagas;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  void _carregar() {
    final db = ref.read(firestoreProvider);
    Future<int> contar(Query<Map<String, dynamic>> q) async =>
        (await q.count().get()).count ?? 0;
    _numeros = Future.wait([
      contar(db.collection('users').where('role', isEqualTo: 'freelancer')),
      contar(db.collection('users').where('role', isEqualTo: 'company')),
      contar(db.collection('vagas')),
      contar(db.collection('vagas').where('status', isEqualTo: 'ativa')),
    ]);
    _vagas = db
        .collection('vagas')
        .orderBy('createdAt', descending: true)
        .limit(20)
        .snapshots();
  }

  Future<void> _sair() async {
    await ref.read(authRepositoryProvider).signOut();
    if (mounted) context.go('/login');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 20,
        title: const BrandLogo(height: 30),
        actions: [
          TextButton.icon(
            onPressed: _sair,
            icon: const Icon(Icons.logout_rounded),
            label: const Text('Sair'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: MaxWidthBody(
        child: ListView(
          padding: pagePadding(context),
          children: [
            const PageHeader(
              title: 'Administração',
              subtitle: 'Visão geral do uso da plataforma (somente leitura).',
            ),
            const SizedBox(height: AppSpacing.xl),
            FutureBuilder<List<int>>(
              future: _numeros,
              builder: (context, snap) {
                if (snap.hasError) {
                  return ErrorState(
                    message: 'Não foi possível contar os registros.',
                    onRetry: () => setState(_carregar),
                  );
                }
                final n = snap.data;
                String v(int i) => n == null ? '–' : '${n[i]}';
                return LayoutBuilder(
                  builder: (context, c) {
                    final cols = c.maxWidth >= 760 ? 4 : 2;
                    final w = (c.maxWidth - 12 * (cols - 1)) / cols;
                    return Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        for (final t in [
                          StatTile(
                            label: 'Freelancers',
                            value: v(0),
                            icon: Icons.badge_outlined,
                          ),
                          StatTile(
                            label: 'Empresas',
                            value: v(1),
                            icon: Icons.storefront_outlined,
                            accent: AppColors.charcoal,
                          ),
                          StatTile(
                            label: 'Vagas publicadas',
                            value: v(2),
                            icon: Icons.work_outline_rounded,
                            accent: AppColors.info,
                          ),
                          StatTile(
                            label: 'Vagas abertas',
                            value: v(3),
                            icon: Icons.radio_button_checked_rounded,
                            accent: AppColors.success,
                          ),
                        ])
                          SizedBox(width: w, child: t),
                      ],
                    );
                  },
                );
              },
            ),
            const SizedBox(height: AppSpacing.xl),
            const SectionTitle(title: 'Últimas vagas'),
            const SizedBox(height: AppSpacing.md),
            StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: _vagas,
              builder: (context, snap) {
                if (snap.hasError) {
                  return const ErrorState(
                    message: 'Não foi possível carregar as vagas.',
                  );
                }
                if (!snap.hasData) return const LoadingCards(count: 3, height: 64);
                final vagas = snap.data!.docs.map(VagaModel.fromDoc).toList();
                if (vagas.isEmpty) {
                  return const EmptyState(
                    icon: Icons.work_off_outlined,
                    title: 'Nenhuma vaga publicada',
                  );
                }
                return AppCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      for (var i = 0; i < vagas.length; i++) ...[
                        if (i > 0) const Divider(),
                        ListTile(
                          leading: Icon(jobCategoryIcon(vagas[i].tipo)),
                          title: Text(vagas[i].titulo),
                          subtitle: Text(
                            [vagas[i].empresa, vagas[i].data]
                                .where((t) => t.isNotEmpty)
                                .join(', '),
                          ),
                          trailing: StatusBadge(status: vagas[i].status),
                        ),
                      ],
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
