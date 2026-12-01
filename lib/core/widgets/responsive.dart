import 'package:flutter/material.dart';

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

  const ResponsiveCardGrid({
    super.key,
    required this.children,
    this.spacing = 14,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = Breakpoints.columnsFor(constraints.maxWidth);
        if (columns == 1) {
          return Column(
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

/// Estrutura de navegação adaptável: menu inferior em telas estreitas e
/// menu lateral (NavigationRail) em telas largas.
class AdaptiveShell extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final List<AdaptiveDestination> destinations;
  final Widget child;

  const AdaptiveShell({
    super.key,
    required this.selectedIndex,
    required this.onSelected,
    required this.destinations,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final wide = Breakpoints.isWide(context);
    final body = MaxWidthBody(child: child);

    if (!wide) {
      return Scaffold(
        body: body,
        bottomNavigationBar: NavigationBar(
          selectedIndex: selectedIndex,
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
      );
    }

    return Scaffold(
      body: Row(
        children: [
          NavigationRail(
            selectedIndex: selectedIndex,
            onDestinationSelected: onSelected,
            labelType: NavigationRailLabelType.all,
            destinations: [
              for (final d in destinations)
                NavigationRailDestination(
                  icon: Icon(d.icon),
                  selectedIcon: Icon(d.selectedIcon),
                  label: Text(d.label),
                ),
            ],
          ),
          const VerticalDivider(width: 1),
          Expanded(child: body),
        ],
      ),
    );
  }
}

class AdaptiveDestination {
  final IconData icon;
  final IconData selectedIcon;
  final String label;

  const AdaptiveDestination(this.icon, this.selectedIcon, this.label);
}
