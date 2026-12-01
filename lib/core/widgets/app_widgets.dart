import 'dart:convert';

import 'package:flutter/material.dart';

import '../models/vaga_model.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

// Componentes visuais reutilizados pelas telas do iFree.

/// Logo oficial. Use [negative] sobre fundos escuros (texto branco).
class BrandLogo extends StatelessWidget {
  final double height;
  final bool negative;

  const BrandLogo({super.key, this.height = 40, this.negative = false});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final useNegative = negative || dark;
    return Image.asset(
      useNegative
          ? 'assets/images/logo_ifree_negativo.png'
          : 'assets/images/logo_ifree.png',
      height: height,
      fit: BoxFit.contain,
      semanticLabel: 'iFree',
      filterQuality: FilterQuality.medium,
    );
  }
}

/// Só o símbolo da marca (quadrado vermelho com a vitrine e o profissional).
class BrandSymbol extends StatelessWidget {
  final double size;

  const BrandSymbol({super.key, this.size = 40});

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/images/ifree_simbolo.png',
      width: size,
      height: size,
      semanticLabel: 'iFree',
      filterQuality: FilterQuality.medium,
    );
  }
}

/// Mensagens rápidas no rodapé, sempre com ícone + texto.
class AppSnack {
  AppSnack._();

  static void success(BuildContext context, String message) =>
      _show(context, message, Icons.check_circle_rounded, AppColors.success);

  static void error(BuildContext context, String message) =>
      _show(context, message, Icons.error_rounded, AppColors.error);

  static void info(BuildContext context, String message) =>
      _show(context, message, Icons.info_rounded, AppColors.charcoal);

  static void _show(
    BuildContext context,
    String message,
    IconData icon,
    Color color,
  ) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          backgroundColor: color,
          content: Row(
            children: [
              Icon(icon, color: Colors.white, size: 20),
              const SizedBox(width: 10),
              Expanded(child: Text(message)),
            ],
          ),
        ),
      );
  }
}

/// Pergunta de confirmação. Retorna true quando a pessoa confirma.
Future<bool> confirmAction(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  String cancelLabel = 'Voltar',
  bool destructive = false,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          style: TextButton.styleFrom(
            foregroundColor: Theme.of(context).colorScheme.onSurface,
          ),
          child: Text(cancelLabel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          style: destructive
              ? FilledButton.styleFrom(backgroundColor: AppColors.error)
              : null,
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return result ?? false;
}

/// Título da página dentro do conteúdo (com subtítulo e ações opcionais).
class PageHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final List<Widget> actions;

  const PageHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.actions = const [],
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final heading = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(title, style: theme.textTheme.headlineSmall),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 4),
          Text(subtitle!, style: theme.textTheme.bodyMedium),
        ],
      ],
    );

    if (actions.isEmpty) return heading;

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 520) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              heading,
              const SizedBox(height: AppSpacing.md),
              Wrap(spacing: 8, runSpacing: 8, children: actions),
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(child: heading),
            const SizedBox(width: AppSpacing.lg),
            Wrap(spacing: 8, runSpacing: 8, children: actions),
          ],
        );
      },
    );
  }
}

/// Título de seção com ação opcional à direita (ex.: "Ver todas").
class SectionTitle extends StatelessWidget {
  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  const SectionTitle({
    super.key,
    required this.title,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(title, style: Theme.of(context).textTheme.titleLarge),
          ),
        ),
        if (actionLabel != null && onAction != null)
          TextButton(onPressed: onAction, child: Text(actionLabel!)),
      ],
    );
  }
}

/// Cartão branco com borda. Com [onTap], vira clicável (com foco e hover).
class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? color;
  final String? semanticLabel;

  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
    this.onTap,
    this.color,
    this.semanticLabel,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
      side: BorderSide(color: scheme.outline),
    );

    final content = Padding(padding: padding, child: child);

    return Semantics(
      button: onTap != null,
      label: semanticLabel,
      child: Material(
        color: color ?? scheme.surface,
        shape: shape,
        clipBehavior: Clip.antiAlias,
        child: onTap == null ? content : InkWell(onTap: onTap, child: content),
      ),
    );
  }
}

/// Número de resumo do painel, com rótulo e ícone.
class StatTile extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color? accent;

  const StatTile({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    this.accent,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = accent ?? theme.colorScheme.primary;

    final iconBox = Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icon, color: color, size: 22),
    );
    final texts = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: theme.textTheme.headlineSmall?.copyWith(height: 1.1),
        ),
        Text(
          label,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.labelMedium?.copyWith(height: 1.25),
        ),
      ],
    );

    return AppCard(
      padding: const EdgeInsets.all(14),
      semanticLabel: '$label: $value',
      child: ExcludeSemantics(
        // Cartão estreito (celular): ícone em cima, para o rótulo caber inteiro.
        child: LayoutBuilder(
          builder: (context, c) => c.maxWidth < 190
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [iconBox, const SizedBox(height: 10), texts],
                )
              : Row(
                  children: [
                    iconBox,
                    const SizedBox(width: AppSpacing.md),
                    Expanded(child: texts),
                  ],
                ),
        ),
      ),
    );
  }
}

/// Informações de cada situação (vaga ou candidatura): texto, cor e ícone.
class StatusInfo {
  final String label;
  final Color color;
  final Color soft;
  final IconData icon;

  const StatusInfo(this.label, this.color, this.soft, this.icon);

  static StatusInfo of(String status) {
    switch (status) {
      case 'ativa':
        return const StatusInfo(
          'Aberta',
          AppColors.success,
          AppColors.successSoft,
          Icons.radio_button_checked_rounded,
        );
      case 'finalizada':
        return const StatusInfo(
          'Finalizada',
          AppColors.info,
          AppColors.infoSoft,
          Icons.flag_rounded,
        );
      case 'cancelada':
        return const StatusInfo(
          'Cancelada',
          AppColors.textSecondary,
          AppColors.surfaceMuted,
          Icons.block_rounded,
        );
      case 'aprovado':
        return const StatusInfo(
          'Aprovado',
          AppColors.success,
          AppColors.successSoft,
          Icons.check_circle_rounded,
        );
      case 'recusado':
        return const StatusInfo(
          'Não selecionado',
          AppColors.error,
          AppColors.errorSoft,
          Icons.cancel_rounded,
        );
      case 'concluido':
        return const StatusInfo(
          'Concluído',
          AppColors.info,
          AppColors.infoSoft,
          Icons.task_alt_rounded,
        );
      case 'cancelada_pelo_freelancer':
        return const StatusInfo(
          'Cancelada por você',
          AppColors.textSecondary,
          AppColors.surfaceMuted,
          Icons.undo_rounded,
        );
      case 'em_analise':
      default:
        return const StatusInfo(
          'Em análise',
          AppColors.warning,
          AppColors.warningSoft,
          Icons.schedule_rounded,
        );
    }
  }
}

/// Etiqueta de situação. Mostra ícone + texto (não depende só da cor).
class StatusBadge extends StatelessWidget {
  final String status;
  final String? labelOverride;

  const StatusBadge({super.key, required this.status, this.labelOverride});

  @override
  Widget build(BuildContext context) {
    final info = StatusInfo.of(status);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final fg = dark ? Colors.white : info.color;
    final bg = dark ? info.color.withValues(alpha: 0.35) : info.soft;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(info.icon, size: 15, color: fg),
          const SizedBox(width: 5),
          Text(
            labelOverride ?? info.label,
            style: TextStyle(
              color: fg,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              height: 1.2,
            ),
          ),
        ],
      ),
    );
  }
}

/// Pequena informação com ícone (local, horário, vagas...).
class InfoPill extends StatelessWidget {
  final IconData icon;
  final String label;

  const InfoPill({super.key, required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: scheme.onSurfaceVariant),
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13,
              color: scheme.onSurfaceVariant,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}

/// Tela ou bloco vazio, com convite para agir.
class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? message;
  final String? actionLabel;
  final VoidCallback? onAction;

  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: theme.colorScheme.primaryContainer,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: theme.colorScheme.primary, size: 28),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            title,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium,
          ),
          if (message != null) ...[
            const SizedBox(height: 6),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Text(
                message!,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium,
              ),
            ),
          ],
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: AppSpacing.lg),
            FilledButton(onPressed: onAction, child: Text(actionLabel!)),
          ],
        ],
      ),
    );
  }
}

/// Bloco de erro com botão para tentar de novo.
class ErrorState extends StatelessWidget {
  final String message;
  final VoidCallback? onRetry;

  const ErrorState({super.key, required this.message, this.onRetry});

  @override
  Widget build(BuildContext context) {
    return EmptyState(
      icon: Icons.wifi_off_rounded,
      title: message,
      message: 'Confira sua conexão com a internet e tente novamente.',
      actionLabel: onRetry == null ? null : 'Tentar novamente',
      onAction: onRetry,
    );
  }
}

/// Esqueleto de carregamento (blocos cinza no lugar dos cartões).
class LoadingCards extends StatelessWidget {
  final int count;
  final double height;

  const LoadingCards({super.key, this.count = 3, this.height = 120});

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.surfaceContainerHighest;
    return Semantics(
      label: 'Carregando',
      child: Column(
        children: [
          for (var i = 0; i < count; i++)
            Container(
              height: height,
              margin: const EdgeInsets.only(bottom: AppSpacing.md),
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
              ),
            ),
        ],
      ),
    );
  }
}

/// Foto do usuário ou iniciais. Aceita URL comum e imagem em base64.
class UserAvatar extends StatelessWidget {
  final String name;
  final String? photoUrl;
  final double size;

  const UserAvatar({
    super.key,
    required this.name,
    this.photoUrl,
    this.size = 48,
  });

  String get _initials {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  ImageProvider? get _image {
    final url = photoUrl?.trim() ?? '';
    if (url.isEmpty) return null;
    if (url.startsWith('data:image')) {
      try {
        return MemoryImage(base64Decode(url.split(',').last));
      } catch (_) {
        return null;
      }
    }
    if (url.startsWith('http')) return NetworkImage(url);
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final image = _image;
    return Semantics(
      label: 'Foto de $name',
      image: true,
      child: CircleAvatar(
        radius: size / 2,
        backgroundColor: AppColors.charcoal,
        foregroundImage: image,
        onForegroundImageError: image == null ? null : (_, _) {},
        child: Text(
          _initials,
          style: TextStyle(
            color: Colors.white,
            fontSize: size * 0.36,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

/// Ícone de cada categoria de vaga.
IconData jobCategoryIcon(String tipo) {
  switch (tipo.toLowerCase()) {
    case 'garçom':
      return Icons.room_service_rounded;
    case 'auxiliar':
      return Icons.soup_kitchen_rounded;
    case 'pizzaiolo':
      return Icons.local_pizza_rounded;
    case 'barista':
      return Icons.coffee_rounded;
    case 'chapeiro':
      return Icons.outdoor_grill_rounded;
    case 'atendente':
      return Icons.point_of_sale_rounded;
    default:
      return Icons.work_rounded;
  }
}

/// Valor no formato "R$ 120,00".
String formatMoney(String valor) {
  final text = valor.trim();
  if (text.isEmpty) return 'A combinar';
  return text.startsWith('R\$') ? text : 'R\$ $text';
}

/// Tempo desde a data ("agora", "há 5 min", "há 2 h", "12/11/2026").
String formatRelative(DateTime date, {DateTime? now}) {
  final diff = (now ?? DateTime.now()).difference(date);
  if (diff.inMinutes < 1) return 'agora';
  if (diff.inMinutes < 60) return 'há ${diff.inMinutes} min';
  if (diff.inHours < 24) return 'há ${diff.inHours} h';
  if (diff.inDays < 7) {
    return diff.inDays == 1 ? 'ontem' : 'há ${diff.inDays} dias';
  }
  return '${date.day.toString().padLeft(2, '0')}/'
      '${date.month.toString().padLeft(2, '0')}/${date.year}';
}

/// Distância em texto ("850 m" ou "3,2 km").
String formatDistance(double km) {
  if (km < 1) return '${(km * 1000).round()} m';
  return '${km.toStringAsFixed(1).replaceAll('.', ',')} km';
}

/// Bloco com dia e mês da vaga. Se a data não estiver em dd/mm/aaaa,
/// mostra só um ícone de calendário.
class DateBlock extends StatelessWidget {
  final String data;
  final double size;

  const DateBlock({super.key, required this.data, this.size = 56});

  static const _months = [
    'jan', 'fev', 'mar', 'abr', 'mai', 'jun',
    'jul', 'ago', 'set', 'out', 'nov', 'dez',
  ];

  @override
  Widget build(BuildContext context) {
    final date = VagaModel.parseData(data);
    final scheme = Theme.of(context).colorScheme;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: scheme.primaryContainer,
        borderRadius: BorderRadius.circular(14),
      ),
      child: date == null
          ? Icon(Icons.event_rounded, color: scheme.primary)
          : Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  date.day.toString().padLeft(2, '0'),
                  style: TextStyle(
                    fontSize: size * 0.36,
                    fontWeight: FontWeight.w700,
                    color: scheme.onPrimaryContainer,
                    height: 1,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _months[date.month - 1],
                  style: TextStyle(
                    fontSize: size * 0.22,
                    fontWeight: FontWeight.w600,
                    color: scheme.onPrimaryContainer,
                    height: 1,
                  ),
                ),
              ],
            ),
    );
  }
}

/// Cartão de vaga usado na busca e no início do freelancer.
/// Destaca data e valor da diária, que são o que mais pesa na decisão.
class JobCard extends StatelessWidget {
  final VagaModel vaga;
  final VoidCallback onTap;
  final double? distanceKm;
  final Widget? footer;
  final bool showStatus;

  const JobCard({
    super.key,
    required this.vaga,
    required this.onTap,
    this.distanceKm,
    this.footer,
    this.showStatus = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return AppCard(
      onTap: onTap,
      padding: EdgeInsets.zero,
      semanticLabel:
          '${vaga.titulo}, ${vaga.empresa}, ${formatMoney(vaga.valor)}. Abrir detalhes.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DateBlock(data: vaga.data),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        vaga.titulo,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        vaga.empresa,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
                if (showStatus) ...[
                  const SizedBox(width: 8),
                  StatusBadge(status: vaga.status),
                ],
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Wrap(
              spacing: 14,
              runSpacing: 6,
              children: [
                InfoPill(icon: jobCategoryIcon(vaga.tipo), label: vaga.tipo),
                if (vaga.horario.isNotEmpty)
                  InfoPill(icon: Icons.schedule_rounded, label: vaga.horario),
                InfoPill(
                  icon: Icons.place_outlined,
                  label: distanceKm == null
                      ? vaga.local
                      : '${vaga.local} (${formatDistance(distanceKm!)})',
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: scheme.outline)),
            ),
            child: Row(
              children: [
                Text(
                  formatMoney(vaga.valor),
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: scheme.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(width: 4),
                Text('/ diária', style: theme.textTheme.bodySmall),
                const Spacer(),
                Text(
                  vaga.quantidade == 1
                      ? '1 vaga'
                      : '${vaga.quantidade} vagas',
                  style: theme.textTheme.labelMedium,
                ),
              ],
            ),
          ),
          if (footer != null) footer!,
        ],
      ),
    );
  }
}
