import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../theme/app_theme.dart';
import 'app_widgets.dart';

/// Pontos de quebra usados no app inteiro (largura da janela em pixels).
class Breakpoints {
  Breakpoints._();

  /// Abaixo disso: celular (menu inferior, 1 coluna).
  static const double tablet = 600;

  /// A partir daqui: computador (menu lateral, até 3 colunas).
  static const double desktop = 900;

  /// Largura máxima do conteúdo, para não esticar em telas grandes.
  static const double contentMax = 1200;

  /// Largura máxima de formulários (login, cadastro, recuperar senha).
  static const double formMax = 440;

  static bool isWide(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= desktop;

  /// Número de colunas de cartões para uma largura disponível.
  static int columnsFor(double width) {
    if (width >= desktop) return 3;
    if (width >= tablet) return 2;
    return 1;
  }
}

/// Espaçamento lateral das páginas conforme a largura.
EdgeInsets pagePadding(BuildContext context) {
  final width = MediaQuery.sizeOf(context).width;
  final horizontal = width >= Breakpoints.desktop
      ? 32.0
      : width >= Breakpoints.tablet
      ? 24.0
      : 16.0;
  return EdgeInsets.fromLTRB(horizontal, 20, horizontal, 32);
}

/// Centraliza o conteúdo e limita a largura máxima.
class MaxWidthBody extends StatelessWidget {
  final Widget child;
  final double maxWidth;

  const MaxWidthBody({
    super.key,
    required this.child,
    this.maxWidth = Breakpoints.contentMax,
  });

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: child,
        ),
      ),
    );
  }
}

/// Distribui cartões em 1, 2 ou 3 colunas conforme a largura disponível.
/// Funciona dentro de ListView (não precisa de altura definida).
class ResponsiveCardGrid extends StatelessWidget {
  final List<Widget> children;
  final double spacing;
  final int maxColumns;

  const ResponsiveCardGrid({
    super.key,
    required this.children,
    this.spacing = 16,
    this.maxColumns = 3,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        var columns = Breakpoints.columnsFor(constraints.maxWidth);
        if (columns > maxColumns) columns = maxColumns;
        if (columns == 1) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < children.length; i++) ...[
                if (i > 0) SizedBox(height: spacing),
                children[i],
              ],
            ],
          );
        }
        final itemWidth =
            (constraints.maxWidth - spacing * (columns - 1)) / columns;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (final c in children) SizedBox(width: itemWidth, child: c),
          ],
        );
      },
    );
  }
}

class AdaptiveDestination {
  final IconData icon;
  final IconData selectedIcon;
  final String label;

  const AdaptiveDestination(this.icon, this.selectedIcon, this.label);
}

/// Estrutura das áreas logadas.
/// - Celular/tablet (< 900 px): barra superior com logo e sino, menu inferior.
/// - Computador (>= 900 px): menu lateral com logo, itens, notificações e usuário.
/// Quando [selectedIndex] é null (páginas internas, como detalhes da vaga),
/// o celular mostra só a página, que tem o próprio botão de voltar.
class AdaptiveShell extends StatelessWidget {
  final int? selectedIndex;
  final ValueChanged<int> onSelected;
  final List<AdaptiveDestination> destinations;
  final Widget child;
  final int unreadNotifications;
  final bool notificationsSelected;
  final VoidCallback onNotifications;
  final String userName;
  final String userRoleLabel;
  final String? userPhoto;
  final VoidCallback onProfile;

  const AdaptiveShell({
    super.key,
    required this.selectedIndex,
    required this.onSelected,
    required this.destinations,
    required this.child,
    required this.onNotifications,
    required this.onProfile,
    this.unreadNotifications = 0,
    this.notificationsSelected = false,
    this.userName = '',
    this.userRoleLabel = '',
    this.userPhoto,
  });

  @override
  Widget build(BuildContext context) {
    final wide = Breakpoints.isWide(context);

    if (!wide) {
      if (selectedIndex == null) return child;
      return Scaffold(
        appBar: AppBar(
          toolbarHeight: 60,
          titleSpacing: 16,
          title: const BrandLogo(height: 30),
          actions: [
            _NotificationButton(
              count: unreadNotifications,
              onPressed: onNotifications,
            ),
            const SizedBox(width: 8),
          ],
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(1),
            child: Divider(color: Theme.of(context).colorScheme.outline),
          ),
        ),
        body: SafeArea(top: false, child: MaxWidthBody(child: child)),
        bottomNavigationBar: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(
              top: BorderSide(color: Theme.of(context).colorScheme.outline),
            ),
          ),
          child: NavigationBar(
            selectedIndex: selectedIndex!,
            onDestinationSelected: onSelected,
            destinations: [
              for (final d in destinations)
                NavigationDestination(
                  icon: Icon(d.icon),
                  selectedIcon: Icon(d.selectedIcon),
                  label: d.label,
                ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      body: Row(
        children: [
          _Sidebar(
            selectedIndex: notificationsSelected ? null : selectedIndex,
            destinations: destinations,
            onSelected: onSelected,
            unreadNotifications: unreadNotifications,
            notificationsSelected: notificationsSelected,
            onNotifications: onNotifications,
            userName: userName,
            userRoleLabel: userRoleLabel,
            userPhoto: userPhoto,
            onProfile: onProfile,
          ),
          Expanded(child: MaxWidthBody(child: child)),
        ],
      ),
    );
  }
}

class _NotificationButton extends StatelessWidget {
  final int count;
  final VoidCallback onPressed;

  const _NotificationButton({required this.count, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final label = count == 0
        ? 'Notificações'
        : 'Notificações, $count não lidas';
    return IconButton(
      tooltip: label,
      onPressed: onPressed,
      icon: Badge(
        isLabelVisible: count > 0,
        label: Text(count > 9 ? '9+' : '$count'),
        child: const Icon(Icons.notifications_none_rounded),
      ),
    );
  }
}

class _Sidebar extends StatelessWidget {
  final int? selectedIndex;
  final List<AdaptiveDestination> destinations;
  final ValueChanged<int> onSelected;
  final int unreadNotifications;
  final bool notificationsSelected;
  final VoidCallback onNotifications;
  final String userName;
  final String userRoleLabel;
  final String? userPhoto;
  final VoidCallback onProfile;

  const _Sidebar({
    required this.selectedIndex,
    required this.destinations,
    required this.onSelected,
    required this.unreadNotifications,
    required this.notificationsSelected,
    required this.onNotifications,
    required this.userName,
    required this.userRoleLabel,
    required this.userPhoto,
    required this.onProfile,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: 248,
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border(right: BorderSide(color: scheme.outline)),
      ),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 24, 20, 28),
              child: Align(
                alignment: Alignment.centerLeft,
                child: BrandLogo(height: 34),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                children: [
                  for (var i = 0; i < destinations.length; i++)
                    _SidebarItem(
                      icon: destinations[i].icon,
                      selectedIcon: destinations[i].selectedIcon,
                      label: destinations[i].label,
                      selected: selectedIndex == i,
                      onTap: () => onSelected(i),
                    ),
                  const SizedBox(height: 8),
                  _SidebarItem(
                    icon: Icons.notifications_none_rounded,
                    selectedIcon: Icons.notifications_rounded,
                    label: 'Notificações',
                    selected: notificationsSelected,
                    badge: unreadNotifications,
                    onTap: onNotifications,
                  ),
                ],
              ),
            ),
            Divider(color: scheme.outline),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(AppSpacing.radius),
                  onTap: onProfile,
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: Row(
                      children: [
                        UserAvatar(
                          name: userName.isEmpty ? 'iFree' : userName,
                          photoUrl: userPhoto,
                          size: 38,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                userName.isEmpty ? 'Minha conta' : userName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.titleSmall,
                              ),
                              Text(
                                userRoleLabel,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SidebarItem extends StatelessWidget {
  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final bool selected;
  final int badge;
  final VoidCallback onTap;

  const _SidebarItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.selected,
    required this.onTap,
    this.badge = 0,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fg = selected ? scheme.onSurface : scheme.onSurfaceVariant;

    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Semantics(
        selected: selected,
        button: true,
        child: Material(
          color: selected ? scheme.primaryContainer : Colors.transparent,
          borderRadius: BorderRadius.circular(AppSpacing.radius),
          child: InkWell(
            borderRadius: BorderRadius.circular(AppSpacing.radius),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  Icon(
                    selected ? selectedIcon : icon,
                    color: selected ? scheme.primary : scheme.onSurfaceVariant,
                    size: 22,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      label,
                      style: TextStyle(
                        color: fg,
                        fontSize: 14.5,
                        fontWeight: selected
                            ? FontWeight.w600
                            : FontWeight.w500,
                      ),
                    ),
                  ),
                  if (badge > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: scheme.primary,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        badge > 9 ? '9+' : '$badge',
                        semanticsLabel: '$badge não lidas',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Botão "voltar" das páginas internas. Volta para [fallback] quando não há
/// histórico (por exemplo, quando a página foi aberta direto pelo endereço).
class BackTo extends StatelessWidget {
  final String fallback;

  const BackTo(this.fallback, {super.key});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Voltar',
      icon: const Icon(Icons.arrow_back_rounded),
      onPressed: () {
        if (context.canPop()) {
          context.pop();
        } else {
          context.go(fallback);
        }
      },
    );
  }
}
