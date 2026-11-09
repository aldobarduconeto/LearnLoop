import 'package:flutter/material.dart';

/// Seletor compacto, limpo e acessível com menu popup para seleções em telas estreitas.
class ContextSelector extends StatelessWidget {
  const ContextSelector({
    super.key,
    required this.label,
    required this.icon,
    required this.value,
    required this.items,
    required this.onSelected,
    required this.tooltip,
  });

  final String label, tooltip;
  final IconData icon;
  final int value;
  final List<PopupMenuEntry<int>> items;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;

    return PopupMenuButton<int>(
      initialValue: value,
      tooltip: tooltip,
      onSelected: onSelected,
      itemBuilder: (_) => items,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: colors.outlineVariant.withValues(alpha: dark ? 0.25 : 0.45),
        ),
      ),
      child: Container(
        constraints: const BoxConstraints(minHeight: 40),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: colors.surfaceContainerLow,
          border: Border.all(
            color: colors.outlineVariant.withValues(alpha: dark ? 0.25 : 0.45),
            width: 1.0,
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(icon, size: 17, color: colors.primary),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: 4),
            Icon(
              Icons.expand_more_rounded,
              size: 18,
              color: colors.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }
}
