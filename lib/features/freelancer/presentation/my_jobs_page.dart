import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../core/widgets/responsive.dart';

/// Candidaturas do freelancer, com filtro por situação.
class MyJobsPage extends ConsumerStatefulWidget {
  const MyJobsPage({super.key});

  @override
  ConsumerState<MyJobsPage> createState() => _MyJobsPageState();
}

class _MyJobsPageState extends ConsumerState<MyJobsPage> {
  Stream<QuerySnapshot<Map<String, dynamic>>>? _stream;
  String _filtro = 'todos';

  static const _filtros = [
    ('todos', 'Todas'),
    ('em_analise', 'Em análise'),
    ('aprovado', 'Aprovadas'),
    ('concluido', 'Concluídas'),
    ('recusado', 'Não selecionadas'),
    ('cancelada_pelo_freelancer', 'Canceladas'),
  ];

  @override
  void initState() {
    super.initState();
    _subscribe();
  }

  void _subscribe() {
    final user = ref.read(firebaseAuthProvider).currentUser;
    _stream = user == null
        ? null
        : ref.read(vagaRepositoryProvider).watchMinhasCandidaturas(user.uid);
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _stream,
      builder: (context, snap) {
        final todas = (snap.data?.docs ?? const [])
            .map((d) => {'id': d.id, ...d.data()})
            .toList();
        final lista = _filtro == 'todos'
            ? todas
            : todas.where((c) => c['status'] == _filtro).toList();
        int contar(String s) =>
            s == 'todos' ? todas.length : todas.where((c) => c['status'] == s).length;

        return ListView(
          padding: pagePadding(context),
          children: [
            const PageHeader(
              title: 'Minhas candidaturas',
              subtitle: 'Acompanhe a resposta de cada empresa.',
            ),
            const SizedBox(height: AppSpacing.lg),
            SizedBox(
              height: 48,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  for (final (valor, rotulo) in _filtros)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(
                          snap.hasData ? '$rotulo (${contar(valor)})' : rotulo,
                        ),
                        selected: _filtro == valor,
                        onSelected: (_) => setState(() => _filtro = valor),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            if (snap.hasError)
              ErrorState(
                message: 'Não foi possível carregar suas candidaturas.',
                onRetry: () => setState(_subscribe),
              )
            else if (!snap.hasData && _stream != null)
              const LoadingCards(count: 3, height: 96)
            else if (lista.isEmpty)
              EmptyState(
                icon: Icons.assignment_outlined,
                title: todas.isEmpty
                    ? 'Você ainda não se candidatou'
                    : 'Nada nesta situação',
                message: todas.isEmpty
                    ? 'Encontre uma diária e envie sua candidatura em poucos toques.'
                    : 'Escolha outro filtro para ver as demais candidaturas.',
                actionLabel: todas.isEmpty ? 'Buscar vagas' : 'Ver todas',
                onAction: todas.isEmpty
                    ? () => context.go('/freelancer/search')
                    : () => setState(() => _filtro = 'todos'),
              )
            else
              ResponsiveCardGrid(
                maxColumns: 2,
                spacing: 12,
                children: [
                  for (final c in lista) _ApplicationCard(data: c),
                ],
              ),
          ],
        );
      },
    );
  }
}

class _ApplicationCard extends StatelessWidget {
  final Map<String, dynamic> data;

  const _ApplicationCard({required this.data});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final vagaId = data['vagaId']?.toString() ?? data['id']?.toString() ?? '';
    final titulo = data['titulo']?.toString() ?? 'Vaga';
    final empresa = data['empresa']?.toString() ?? '';
    final horario = data['horario']?.toString() ?? '';
    final valor = data['valor']?.toString() ?? '';
    final status = data['status']?.toString() ?? 'em_analise';

    return AppCard(
      padding: const EdgeInsets.all(14),
      onTap: vagaId.isEmpty ? null : () => context.go('/freelancer/vaga/$vagaId'),
      semanticLabel: '$titulo, $empresa, ${StatusInfo.of(status).label}',
      child: Row(
        children: [
          DateBlock(data: data['data']?.toString() ?? '', size: 52),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titulo,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall,
                ),
                Text(
                  [empresa, horario].where((t) => t.isNotEmpty).join(', '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 10,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    StatusBadge(status: status),
                    if (valor.isNotEmpty)
                      Text(
                        formatMoney(valor),
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: theme.colorScheme.primary,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          Icon(
            Icons.chevron_right_rounded,
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ],
      ),
    );
  }
}
