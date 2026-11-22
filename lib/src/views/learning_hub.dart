import 'package:flutter/material.dart';
import 'widgets/study_flow_filter.dart';

class HubSection {
  const HubSection(
    this.label,
    this.icon,
    this.page, {
    this.filterByFlow = true,
  });

  final String label;
  final IconData icon;
  final Widget page;
  final bool filterByFlow;
}

/// Um seletor de seção moderno, elegante e limpo com abas estilizadas e carregamento sob demanda.
class LearningHub extends StatefulWidget {
  const LearningHub({
    super.key,
    required this.sections,
    this.practice = false,
  });

  final List<HubSection> sections;
  final bool practice;

  @override
  State<LearningHub> createState() => _LearningHubState();
}

class _LearningHubState extends State<LearningHub> {
  int _selected = 0;
  final _visited = <int>{0};

  void _select(int value) => setState(() {
        _selected = value;
        _visited.add(value);
      });

  Widget _buildTabBar(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: colors.outlineVariant.withValues(alpha: dark ? 0.25 : 0.45),
          width: 1,
        ),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < widget.sections.length; i++) ...[
              if (i > 0) const SizedBox(width: 4),
              _buildTabItem(context, i, colors, dark),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildTabItem(
    BuildContext context,
    int index,
    ColorScheme colors,
    bool dark,
  ) {
    final isSelected = index == _selected;
    final section = widget.sections[index];

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _select(index),
        borderRadius: BorderRadius.circular(10),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: isSelected
                ? (dark ? colors.surfaceContainerHighest : Colors.white)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            boxShadow: isSelected && !dark
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.06),
                      blurRadius: 4,
                      offset: const Offset(0, 1),
                    ),
                  ]
                : null,
            border: isSelected && dark
                ? Border.all(
                    color: colors.outlineVariant.withValues(alpha: 0.4),
                    width: 1,
                  )
                : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                section.icon,
                size: 17,
                color: isSelected ? colors.primary : colors.onSurfaceVariant,
              ),
              const SizedBox(width: 8),
              Text(
                section.label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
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
      alpha: dark ? 0.25 : 0.45,
    );

    return Column(
      children: [
        Container(
          decoration: BoxDecoration(
            color: colors.surface,
            border: Border(bottom: BorderSide(color: dividerColor)),
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1280),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final wide = constraints.maxWidth >= 700;
                  final filter = widget.sections[_selected].filterByFlow;

                  return Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 10,
                    ),
                    child: wide
                        ? Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              _buildTabBar(context),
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
                              _buildTabBar(context),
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
              for (var i = 0; i < widget.sections.length; i++)
                _visited.contains(i)
                    ? TickerMode(
                        enabled: i == _selected,
                        child: widget.sections[i].page,
                      )
                    : const SizedBox.shrink(),
            ],
          ),
        ),
      ],
    );
  }
}
