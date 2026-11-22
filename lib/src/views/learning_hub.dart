import 'package:flutter/material.dart';
import 'widgets/context_selector.dart';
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

/// Um seletor de seção moderno e limpo com carregamento sob demanda.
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

  Widget _buildPicker(BuildContext context, bool wide) {
    if (wide) {
      return SegmentedButton<int>(
        showSelectedIcon: false,
        segments: [
          for (var i = 0; i < widget.sections.length; i++)
            ButtonSegment(
              value: i,
              icon: Icon(widget.sections[i].icon, size: 18),
              label: Text(widget.sections[i].label),
            ),
        ],
        selected: {_selected},
        onSelectionChanged: (value) => _select(value.first),
      );
    }

    return ContextSelector(
      label: widget.sections[_selected].label,
      icon: widget.sections[_selected].icon,
      value: _selected,
      tooltip: widget.practice
          ? 'Escolher como estudar'
          : 'Escolher tipo de material',
      items: [
        for (var i = 0; i < widget.sections.length; i++)
          PopupMenuItem(value: i, child: Text(widget.sections[i].label)),
      ],
      onSelected: _select,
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
                  final pickerWidth = widget.sections.length * 145.0;
                  final scaledPickerWidth =
                      pickerWidth * MediaQuery.textScalerOf(context).scale(1);
                  final wide =
                      constraints.maxWidth >= 640 &&
                      constraints.maxWidth >= scaledPickerWidth + 292;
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
                              _buildPicker(context, true),
                              if (filter)
                                const SizedBox(
                                  width: 240,
                                  child: StudyFlowFilter(compact: true),
                                ),
                            ],
                          )
                        : Row(
                            children: [
                              Expanded(child: _buildPicker(context, false)),
                              if (filter) ...[
                                const SizedBox(width: 8),
                                const Expanded(
                                  child: StudyFlowFilter(compact: true),
                                ),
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
                        child: KeyedSubtree(
                          key: ValueKey('hub-page-$i'),
                          child: widget.sections[i].page,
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
