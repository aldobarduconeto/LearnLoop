import 'package:flutter/material.dart';

class LibraryTag extends StatelessWidget {
  const LibraryTag(this.label, {super.key, this.icon, this.color});
  final String label;
  final IconData? icon;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final tint = color ?? Theme.of(context).colorScheme.primary;
    final colors = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4.5),
      decoration: BoxDecoration(
        color: tint.withValues(alpha: dark ? .14 : .08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: tint.withValues(alpha: dark ? .28 : .18),
          width: 1.0,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13.5, color: tint),
            const SizedBox(width: 5),
          ],
          Flexible(
            child: Text(
              label,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: colors.onSurface,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

class LiquidGlassCard extends StatelessWidget {
  const LiquidGlassCard({
    super.key,
    required this.child,
    this.onTap,
    this.accent,
    this.borderRadius = 16,
    this.padding,
    this.margin = EdgeInsets.zero,
  });

  final Widget child;
  final VoidCallback? onTap;
  final Color? accent;
  final double borderRadius;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry margin;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final corners = BorderRadius.circular(borderRadius);
    final content = Padding(padding: padding ?? EdgeInsets.zero, child: child);

    final borderColor = accent?.withValues(alpha: .30) ??
        colors.outlineVariant.withValues(alpha: dark ? .25 : .45);

    return Padding(
      padding: margin,
      child: Material(
        color: colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: corners,
          side: BorderSide(color: borderColor, width: 1.0),
        ),
        clipBehavior: Clip.antiAlias,
        child: onTap == null
            ? content
            : InkWell(onTap: onTap, borderRadius: corners, child: content),
      ),
    );
  }
}

class LibraryCard extends StatelessWidget {
  const LibraryCard({super.key, required this.child, this.onTap, this.accent});
  final Widget child;
  final VoidCallback? onTap;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    return LiquidGlassCard(
      accent: accent,
      onTap: onTap,
      borderRadius: 16,
      child: child,
    );
  }
}

/// Comfortable reading width and natural paragraph spacing for saved content.
class ReadingContent extends StatelessWidget {
  const ReadingContent(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: SelectionArea(
            child: Text(
              text,
              style: Theme.of(context)
                  .textTheme
                  .bodyLarge
                  ?.copyWith(fontSize: 16.5, height: 1.75),
            ),
          ),
        ),
      );
}

class AnswerOption extends StatelessWidget {
  const AnswerOption({
    super.key,
    required this.index,
    required this.text,
    required this.selected,
    required this.answered,
    required this.correct,
    this.onTap,
  });

  final int index;
  final String text;
  final bool selected, answered, correct;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final colors = Theme.of(context).colorScheme;
    final highlighted = answered && (correct || selected);
    final tint = answered && selected && !correct
        ? colors.error
        : colors.secondary;

    final optionBg = highlighted
        ? tint.withValues(alpha: dark ? .14 : .08)
        : (dark
            ? colors.surfaceContainerLow
            : Colors.white);

    final optionBorder = highlighted
        ? tint.withValues(alpha: dark ? .55 : .45)
        : colors.outlineVariant.withValues(alpha: dark ? .22 : .40);

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: RepaintBoundary(
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          decoration: BoxDecoration(
            color: optionBg,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: optionBorder,
              width: highlighted ? 1.3 : 1.0,
            ),
            boxShadow: highlighted
                ? [
                    BoxShadow(
                      color: tint.withValues(alpha: dark ? .20 : .12),
                      blurRadius: 10,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          clipBehavior: Clip.antiAlias,
          child: Material(
            color: Colors.transparent,
            child: Semantics(
              selected: selected,
              child: InkWell(
                onTap: onTap,
                splashColor: tint.withValues(alpha: .10),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 26,
                        height: 26,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: highlighted
                              ? tint.withValues(alpha: dark ? .22 : .14)
                              : colors.surfaceContainerHighest.withValues(
                                  alpha: dark ? .35 : .6,
                                ),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: highlighted
                                ? tint.withValues(alpha: .4)
                                : colors.outlineVariant.withValues(
                                    alpha: dark ? .25 : .4,
                                  ),
                            width: 1,
                          ),
                        ),
                        child: answered && correct
                            ? Icon(Icons.check_rounded, size: 16, color: tint)
                            : Text(
                                '${index + 1}',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: highlighted
                                      ? tint
                                      : colors.onSurfaceVariant,
                                ),
                              ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          text,
                          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                height: 1.45,
                                fontWeight: highlighted
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                              ),
                        ),
                      ),
                      if (answered && selected && !correct)
                        Icon(
                          Icons.close_rounded,
                          size: 18,
                          color: colors.error,
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Lazy rows with natural heights, including when accessibility text is enlarged.
class LibrarySliver extends StatelessWidget {
  const LibrarySliver({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    this.maxColumns = 3,
  });

  final int itemCount, maxColumns;
  final IndexedWidgetBuilder itemBuilder;

  @override
  Widget build(BuildContext context) => SliverLayoutBuilder(
        builder: (context, constraints) {
          final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
          final columns =
              (constraints.crossAxisExtent / (330 * scale.clamp(1, 1.5)))
                  .floor()
                  .clamp(1, maxColumns);
          return SliverList.builder(
            itemCount: (itemCount / columns).ceil(),
            itemBuilder: (context, row) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var col = 0; col < columns; col++) ...[
                    if (col > 0) const SizedBox(width: 12),
                    Expanded(
                      child: row * columns + col < itemCount
                          ? itemBuilder(context, row * columns + col)
                          : const SizedBox.shrink(),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      );
}

class LibraryEmblem extends StatelessWidget {
  const LibraryEmblem({
    super.key,
    required this.icon,
    required this.color,
    this.size = 44,
  });

  final IconData icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: color.withValues(alpha: .10),
          border: Border.all(color: color.withValues(alpha: .18)),
        ),
        child: Icon(icon, color: color, size: size * .46),
      );
}

class LibraryViewport extends StatelessWidget {
  const LibraryViewport({super.key, required this.child, this.maxWidth = 1280});
  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) => Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: SizedBox(width: double.infinity, child: child),
        ),
      );
}
