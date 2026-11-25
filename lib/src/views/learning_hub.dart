import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'widgets/study_flow_filter.dart';

class HubSection {
  const HubSection(
    this.label,
    this.icon,
    this.page, {
    this.filterByFlow = true,
    this.isVisible,
  });

  final String label;
  final IconData icon;
  final Widget page;
  final bool filterByFlow;
  final bool Function(WidgetRef ref)? isVisible;
}

/// Um seletor de seção moderno, elegante e clean com abas estilizadas em cápsula.
class LearningHub extends ConsumerStatefulWidget {
  const LearningHub({
    super.key,
    required this.sections,
    this.practice = false,
  });

  final List<HubSection> sections;
  final bool practice;

  @override
  ConsumerState<LearningHub> createState() => _LearningHubState();
}

class _LearningHubState extends ConsumerState<LearningHub> {
  int _selected = 0;
  String? _selectedLabel;
  final _visitedLabels = <String>{};

  List<HubSection> _visibleSections() {
    return widget.sections
        .where((s) => s.isVisible?.call(ref) ?? true)
        .toList();
  }

  void _select(int value, List<HubSection> visible) {
    if (value < 0 || value >= visible.length) return;
    if (value == _selected) return;
    setState(() {
      _selected = value;
      _selectedLabel = visible[value].label;
      _visitedLabels.add(visible[value].label);
    });
  }

  Widget _buildTabBar(BuildContext context, List<HubSection> visible) {
    final colors = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(3.5),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: colors.outlineVariant.withValues(alpha: dark ? 0.22 : 0.40),
          width: 1,
        ),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < visible.length; i++) ...[
              if (i > 0) const SizedBox(width: 3),
              _buildTabItem(context, i, visible[i], visible, colors, dark),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildTabItem(
    BuildContext context,
    int index,
    HubSection section,
    List<HubSection> visible,
    ColorScheme colors,
    bool dark,
  ) {
    final isSelected = index == _selected;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _select(index, visible),
        borderRadius: BorderRadius.circular(10),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7.5),
          decoration: BoxDecoration(
            color: isSelected
                ? (dark ? colors.surfaceContainerHighest : Colors.white)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            boxShadow: isSelected && !dark
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 4,
                      offset: const Offset(0, 1),
                    ),
                  ]
                : null,
            border: isSelected && dark
                ? Border.all(
                    color: colors.outlineVariant.withValues(alpha: 0.35),
                    width: 1,
                  )
                : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                section.icon,
                size: 16,
                color: isSelected ? colors.primary : colors.onSurfaceVariant,
              ),
              const SizedBox(width: 7),
              Text(
                section.label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                  color: isSelected ? colors.onSurface : colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final dividerColor = colors.outlineVariant.withValues(
      alpha: dark ? 0.20 : 0.40,
    );

    final visible = _visibleSections();
    if (visible.isEmpty) {
      return const SizedBox.shrink();
    }

    if (_selectedLabel != null) {
      final index = visible.indexWhere((s) => s.label == _selectedLabel);
      if (index != -1) {
        _selected = index;
      } else {
        _selected = 0;
        _selectedLabel = visible.first.label;
      }
    } else {
      if (_selected >= visible.length) {
        _selected = 0;
      }
      _selectedLabel = visible[_selected].label;
    }
    _visitedLabels.add(visible[_selected].label);

    return Column(
      children: [
        Container(
          decoration: BoxDecoration(
            color: colors.surface,
            border: Border(bottom: BorderSide(color: dividerColor, width: 1)),
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1280),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final wide = constraints.maxWidth >= 700;
                  final filter = visible[_selected].filterByFlow;

                  return Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 9,
                    ),
                    child: wide
                        ? Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              _buildTabBar(context, visible),
                              if (filter)
                                const SizedBox(
                                  width: 250,
                                  child: StudyFlowFilter(compact: true),
                                ),
                            ],
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _buildTabBar(context, visible),
                              if (filter) ...[
                                const SizedBox(height: 10),
                                const StudyFlowFilter(compact: true),
                              ],
                            ],
                          ),
                  );
                },
              ),
            ),
          ),
        ),
        Expanded(
          child: IndexedStack(
            index: _selected,
            children: [
              for (var i = 0; i < visible.length; i++)
                _visitedLabels.contains(visible[i].label)
                    ? KeyedSubtree(
                        key: ValueKey(visible[i].label),
                        child: TickerMode(
                          enabled: i == _selected,
                          child: visible[i].page,
                        ),
                      )
                    : const SizedBox.shrink(),
            ],
          ),
        ),
      ],
    );
  }
}
