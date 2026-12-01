import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/providers/app_providers.dart';
import '../../../core/services/user_role_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../core/widgets/responsive.dart';
import '../data/notification_repository.dart';

/// Avisos do usuário (candidaturas, aprovações, conversas). Tocar em um aviso
/// marca como lido e abre a tela relacionada.
class NotificationsPage extends ConsumerStatefulWidget {
  const NotificationsPage({super.key});

  @override
  ConsumerState<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends ConsumerState<NotificationsPage> {
  Stream<List<AppNotification>>? _stream;

  @override
  void initState() {
    super.initState();
    final user = ref.read(firebaseAuthProvider).currentUser;
    if (user != null) {
      _stream = ref
          .read(notificationRepositoryProvider)
          .watchNotifications(user.uid);
    }
  }

  void _abrir(AppNotification n) {
    final user = ref.read(firebaseAuthProvider).currentUser;
    if (user == null) return;
    if (!n.read) {
      ref
          .read(notificationRepositoryProvider)
          .markAsRead(uid: user.uid, notificationId: n.id);
    }
    final empresa =
        UserRoleService.normalize(UserRoleService.cachedRole) == 'company';
    if (n.conversationId != null && n.conversationId!.isNotEmpty) {
      context.go(
        Uri(
          path: '/chat',
          queryParameters: {'conversationId': n.conversationId!},
        ).toString(),
      );
    } else if (n.vagaId != null && n.vagaId!.isNotEmpty) {
      context.go(
        empresa
            ? '/company/candidates/${n.vagaId}'
            : '/freelancer/vaga/${n.vagaId}',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(firebaseAuthProvider).currentUser;

    return StreamBuilder<List<AppNotification>>(
      stream: _stream,
      builder: (context, snap) {
        final lista = snap.data ?? const <AppNotification>[];
        final naoLidas = lista.where((n) => !n.read).length;

        final wide = Breakpoints.isWide(context);
        final empresa =
            UserRoleService.normalize(UserRoleService.cachedRole) == 'company';

        final lista0 = ListView(
          padding: pagePadding(context),
          children: [
            PageHeader(
              title: wide ? 'Notificações' : 'Seus avisos',
              subtitle: naoLidas == 0
                  ? 'Você está em dia.'
                  : naoLidas == 1
                  ? '1 aviso não lido'
                  : '$naoLidas avisos não lidos',
              actions: [
                if (naoLidas > 0 && user != null)
                  OutlinedButton.icon(
                    onPressed: () => ref
                        .read(notificationRepositoryProvider)
                        .markAllAsRead(user.uid),
                    icon: const Icon(Icons.done_all_rounded),
                    label: const Text('Marcar todas como lidas'),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            if (snap.hasError)
              const ErrorState(message: 'Não foi possível carregar os avisos.')
            else if (!snap.hasData && _stream != null)
              const LoadingCards(count: 4, height: 76)
            else if (lista.isEmpty)
              const EmptyState(
                icon: Icons.notifications_none_rounded,
                title: 'Nenhum aviso ainda',
                message:
                    'Candidaturas, aprovações e conversas novas aparecem aqui.',
              )
            else
              AppCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    for (var i = 0; i < lista.length; i++) ...[
                      if (i > 0) const Divider(),
                      _NotificationTile(
                        notification: lista[i],
                        onTap: () => _abrir(lista[i]),
                      ),
                    ],
                  ],
                ),
              ),
          ],
        );

        // No celular a página abre sem o menu inferior, então tem barra
        // própria com o botão de voltar.
        if (wide) return lista0;
        return Scaffold(
          appBar: AppBar(
            leading: BackTo(empresa ? '/company' : '/freelancer'),
            title: const Text('Notificações'),
          ),
          body: lista0,
        );
      },
    );
  }
}

class _NotificationTile extends StatelessWidget {
  final AppNotification notification;
  final VoidCallback onTap;

  const _NotificationTile({required this.notification, required this.onTap});

  IconData get _icon => switch (notification.type) {
    'candidatura' => Icons.person_add_alt_1_rounded,
    'aprovado' => Icons.check_circle_rounded,
    'recusado' => Icons.cancel_rounded,
    'concluido' => Icons.task_alt_rounded,
    'cancelada' => Icons.undo_rounded,
    'mensagem' => Icons.forum_rounded,
    _ => Icons.notifications_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final n = notification;
    final cor = n.type == 'candidatura' || n.type == 'mensagem'
        ? theme.colorScheme.primary
        : StatusInfo.of(n.type).color;

    return Semantics(
      label: n.read ? null : 'Não lida',
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: cor.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(_icon, color: cor, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      n.title,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: n.read ? FontWeight.w500 : FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(n.message, style: theme.textTheme.bodyMedium),
                    if (n.createdAt != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        formatRelative(n.createdAt!),
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ],
                ),
              ),
              if (!n.read)
                Container(
                  margin: const EdgeInsets.only(left: 8, top: 6),
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary,
                    shape: BoxShape.circle,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
