import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/app_settings.dart';
import '../services/learning_progress.dart';
import 'widgets/library_widgets.dart';

class StudyAgenda extends ConsumerStatefulWidget {
  const StudyAgenda({super.key});

  @override
  ConsumerState<StudyAgenda> createState() => _StudyAgendaState();
}

class _StudyAgendaState extends ConsumerState<StudyAgenda> {
  static const _tasksKey = 'study_agenda_v1';
  static const _goalKey = 'study_agenda_goal_v1';
  late final Future<AppSettings> _settings;
  var _tasks = <_StudyTask>[];
  var _goal = 0;
  var _saving = false;
  var _showCompleted = false;
  DateTime? _selectedDate;

  @override
  void initState() {
    super.initState();
    _settings = _load();
  }

  Future<AppSettings> _load() async {
    final settings = await AppSettings.getInstance();
    final rows = jsonDecode(settings.getString(_tasksKey) ?? '[]') as List;
    _tasks = rows.map((row) => _StudyTask.fromJson(row as Map)).toList();
    _goal = (settings.getDouble(_goalKey)?.toInt() ?? 0).clamp(0, 7);
    return settings;
  }

  Future<void> _save(Future<void> Function(AppSettings) save) async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await save(await _settings);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Não foi possível salvar a alteração.')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _saveTasks(List<_StudyTask> next) => _save((settings) async {
    await settings.setString(_tasksKey, jsonEncode(next));
    _tasks = next;
  });

  Future<void> _edit([_StudyTask? task]) async {
    final result = await showDialog<_StudyTask>(
      context: context,
      builder: (_) => _TaskDialog(task: task, initialDate: _selectedDate),
    );
    if (!mounted || result == null) return;
    await _saveTasks([
      for (final item in _tasks) identical(item, task) ? result : item,
      if (task == null) result,
    ]);
  }

  Future<void> _delete(_StudyTask task) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Excluir tarefa?'),
        content: Text(task.title),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    await _saveTasks(_tasks.where((item) => !identical(item, task)).toList());
  }

  Future<void> _filterByDate() async {
    final selected = await _pickDate(
      context,
      _selectedDate ?? DateUtils.dateOnly(DateTime.now()),
      helpText: 'Filtrar tarefas por data',
    );
    if (mounted && selected != null) {
      setState(() => _selectedDate = selected);
    }
  }

  @override
  Widget build(BuildContext context) {
    final progress = ref.watch(learningProgressProvider);
    final today = DateUtils.dateOnly(DateTime.now());
    return Scaffold(
      appBar: AppBar(title: const Text('Agenda de estudos')),
      body: FutureBuilder<AppSettings>(
        future: _settings,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text('Não foi possível carregar a agenda.'),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final visible =
              _tasks.where((task) {
                return task.completed == _showCompleted &&
                    (_selectedDate == null ||
                        DateUtils.isSameDay(task.date, _selectedDate));
              }).toList()..sort((a, b) {
                final byDate = a.date.compareTo(b.date);
                return byDate != 0
                    ? byDate
                    : b.priority.index.compareTo(a.priority.index);
              });
          final activeDays = progress.studyDaysInLastWeek;
          return LibraryViewport(
            maxWidth: 760,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  'Meta de estudo',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<int>(
                  key: ValueKey((_goal, _saving)),
                  initialValue: _goal,
                  decoration: const InputDecoration(
                    labelText: 'Dias de estudo em 7 dias',
                  ),
                  items: [
                    const DropdownMenuItem(value: 0, child: Text('Sem meta')),
                    for (var days = 1; days <= 7; days++)
                      DropdownMenuItem(
                        value: days,
                        child: Text(days == 1 ? '1 dia' : '$days dias'),
                      ),
                  ],
                  onChanged: _saving
                      ? null
                      : (value) {
                          if (value == null) return;
                          _save((settings) async {
                            await settings.setDouble(
                              _goalKey,
                              value.toDouble(),
                            );
                            _goal = value;
                          });
                        },
                ),
                if (_goal > 0 && progress.ready) ...[
                  const SizedBox(height: 12),
                  LinearProgressIndicator(
                    value: (activeDays / _goal).clamp(0.0, 1.0),
                    semanticsLabel: 'Progresso da meta de estudo',
                  ),
                  const SizedBox(height: 8),
                  Text('$activeDays de $_goal dias nos últimos 7 dias'),
                ],
                const SizedBox(height: 28),
                Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      'Tarefas',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    FilledButton.icon(
                      onPressed: _saving ? null : () => _edit(),
                      icon: const Icon(Icons.add),
                      label: const Text('Nova tarefa'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    ChoiceChip(
                      label: const Text('Pendentes'),
                      selected: !_showCompleted,
                      onSelected: (_) => setState(() => _showCompleted = false),
                    ),
                    ChoiceChip(
                      label: const Text('Concluídas'),
                      selected: _showCompleted,
                      onSelected: (_) => setState(() => _showCompleted = true),
                    ),
                    ActionChip(
                      avatar: const Icon(Icons.calendar_today_outlined),
                      label: Text(
                        _selectedDate == null
                            ? 'Filtrar por data'
                            : _formatDate(_selectedDate!),
                      ),
                      onPressed: _filterByDate,
                    ),
                    if (_selectedDate != null)
                      IconButton(
                        tooltip: 'Limpar filtro de data',
                        onPressed: () => setState(() => _selectedDate = null),
                        icon: const Icon(Icons.close),
                      ),
                  ],
                ),
                if (visible.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Text(
                      _selectedDate != null
                          ? 'Nenhuma tarefa nesta data com o status selecionado.'
                          : _showCompleted
                          ? 'Nenhuma tarefa concluída.'
                          : 'Nenhuma tarefa pendente.',
                    ),
                  ),
                for (final task in visible)
                  Card(
                    child: ListTile(
                      title: Text(task.title),
                      subtitle: Text(
                        [
                          _formatDate(task.date),
                          if (task.priority != _TaskPriority.normal)
                            'Prioridade ${task.priority.label.toLowerCase()}',
                          if (!task.completed && task.date.isBefore(today))
                            'Atrasada',
                          if (!task.completed && task.date == today) 'Hoje',
                        ].join(' · '),
                      ),
                      leading: Checkbox(
                        value: task.completed,
                        semanticLabel: task.completed
                            ? 'Reabrir ${task.title}'
                            : 'Concluir ${task.title}',
                        onChanged: _saving
                            ? null
                            : (value) => _saveTasks([
                                for (final item in _tasks)
                                  if (identical(item, task))
                                    _StudyTask(
                                      task.title,
                                      task.date,
                                      value!,
                                      task.priority,
                                    )
                                  else
                                    item,
                              ]),
                      ),
                      trailing: PopupMenuButton<String>(
                        enabled: !_saving,
                        tooltip: 'Opções da tarefa',
                        onSelected: (value) =>
                            value == 'edit' ? _edit(task) : _delete(task),
                        itemBuilder: (_) => const [
                          PopupMenuItem(value: 'edit', child: Text('Editar')),
                          PopupMenuItem(
                            value: 'delete',
                            child: Text('Excluir'),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

String _formatDate(DateTime date) =>
    '${date.day.toString().padLeft(2, '0')}/'
    '${date.month.toString().padLeft(2, '0')}/${date.year}';

Future<DateTime?> _pickDate(
  BuildContext context,
  DateTime initial, {
  required String helpText,
}) => showDatePicker(
  context: context,
  initialDate: initial,
  firstDate: DateTime(initial.year - 20),
  lastDate: DateTime(initial.year + 20, 12, 31),
  helpText: helpText,
  cancelText: 'Cancelar',
  confirmText: 'Selecionar',
);

enum _TaskPriority {
  low('Baixa'),
  normal('Normal'),
  high('Alta');

  const _TaskPriority(this.label);
  final String label;
}

class _StudyTask {
  const _StudyTask(this.title, this.date, this.completed, this.priority);

  final String title;
  final DateTime date;
  final bool completed;
  final _TaskPriority priority;

  factory _StudyTask.fromJson(Map json) => _StudyTask(
    json['title'] as String,
    DateTime.parse(json['date'] as String),
    json['completed'] as bool,
    _TaskPriority.values
            .where((value) => value.name == json['priority'])
            .firstOrNull ??
        _TaskPriority.normal,
  );

  Map<String, Object> toJson() => {
    'title': title,
    'date': date.toIso8601String(),
    'completed': completed,
    'priority': priority.name,
  };
}

class _TaskDialog extends StatefulWidget {
  const _TaskDialog({this.task, this.initialDate});

  final _StudyTask? task;
  final DateTime? initialDate;

  @override
  State<_TaskDialog> createState() => _TaskDialogState();
}

class _TaskDialogState extends State<_TaskDialog> {
  final _form = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.task?.title);
  late DateTime _date =
      widget.task?.date ??
      widget.initialDate ??
      DateUtils.dateOnly(DateTime.now());
  late _TaskPriority _priority = widget.task?.priority ?? _TaskPriority.normal;

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_form.currentState!.validate()) return;
    Navigator.pop(
      context,
      _StudyTask(
        _title.text.trim(),
        _date,
        widget.task?.completed ?? false,
        _priority,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      title: Text(widget.task == null ? 'Nova tarefa' : 'Editar tarefa'),
      content: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextFormField(
              controller: _title,
              autofocus: true,
              maxLength: 120,
              decoration: const InputDecoration(
                labelText: 'O que você vai estudar?',
              ),
              validator: (value) => value?.trim().isNotEmpty == true
                  ? null
                  : 'Informe o título da tarefa.',
              onFieldSubmitted: (_) => _submit(),
            ),
            DropdownButtonFormField<_TaskPriority>(
              initialValue: _priority,
              decoration: const InputDecoration(labelText: 'Prioridade'),
              items: [
                for (final priority in _TaskPriority.values)
                  DropdownMenuItem(
                    value: priority,
                    child: Text(priority.label),
                  ),
              ],
              onChanged: (value) {
                if (value != null) setState(() => _priority = value);
              },
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              icon: const Icon(Icons.calendar_today_outlined),
              label: Text('Prazo: ${_formatDate(_date)}'),
              onPressed: () async {
                final selected = await _pickDate(
                  context,
                  _date,
                  helpText: 'Prazo da tarefa',
                );
                if (mounted && selected != null) {
                  setState(() => _date = selected);
                }
              },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Salvar')),
      ],
    );
  }
}
