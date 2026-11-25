import 'context_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers.dart';

class StudyFlowFilter extends ConsumerWidget {
  const StudyFlowFilter({super.key, this.compact = false});
  final bool compact;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final flows = ref.watch(studyFlowsProvider).asData?.value ?? [];
    final selected = ref.watch(selectedStudyFlowProvider);
    if (compact) {
      final chosen = flows.where((flow) => flow.id == selected).firstOrNull;
      final label = chosen?.name ?? 'Todos os estudos';
      return ContextSelector(
        label: label,
        tooltip: 'Selecionar estudo: $label',
        icon: Icons.folder_outlined,
        value: chosen?.id ?? -1,
        items: [
          const PopupMenuItem(value: -1, child: Text('Todos os estudos')),
          ...flows.map(
            (flow) => PopupMenuItem(value: flow.id!, child: Text(flow.name)),
          ),
        ],
        onSelected: (value) =>
            ref.read(selectedStudyFlowProvider.notifier).state = value == -1
            ? null
            : value,
      );
    }
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1280),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: DropdownButtonFormField<int>(
            key: ValueKey(Object.hash(selected, flows.length, flows.isEmpty ? 0 : flows.first.id)),
            initialValue: flows.any((f) => f.id == selected) ? selected : null,
            isExpanded: true,
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.account_tree_outlined),
              filled: true,
              fillColor: Theme.of(
                context,
              ).colorScheme.surfaceContainerHighest.withValues(alpha: .35),
              labelText: 'Estudo selecionado',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
            ),
            items: [
              const DropdownMenuItem<int>(
                value: null,
                child: Text('Todos os estudos'),
              ),
              ...flows.map(
                (f) => DropdownMenuItem(
                  value: f.id,
                  child: Text(f.name, overflow: TextOverflow.ellipsis),
                ),
              ),
            ],
            onChanged: (id) =>
                ref.read(selectedStudyFlowProvider.notifier).state = id,
          ),
        ),
      ),
    );
  }
}
