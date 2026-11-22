import 'dart:convert';

import 'package:flutter/material.dart';

import '../models/category.dart';
import '../services/app_settings.dart';
import 'focus_session.dart';

class OabStudyTools extends StatefulWidget {
  const OabStudyTools({super.key});

  @override
  State<OabStudyTools> createState() => _OabStudyToolsState();
}

class _OabStudyToolsState extends State<OabStudyTools> {
  static const _storageKey = 'oab_study_tools_v1';
  static const _tasks = {
    'notice': 'Ler o edital da edição escolhida',
    'ethics': 'Revisar Ética Profissional',
    'objective': 'Resolver uma prova objetiva anterior com tempo marcado',
    'review': 'Revisar os erros do simulado',
    'practice': 'Treinar uma peça e questões discursivas da 2ª fase',
  };

  AppSettings? _settings;
  bool _loadFailed = false;
  bool _saving = false;
  Set<String> _completed = {};
  List<String> _notes = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final settings = await AppSettings.getInstance();
      final stored = jsonDecode(settings.getString(_storageKey) ?? '{}');
      if (stored is! Map ||
          (stored['completed'] != null && stored['completed'] is! List) ||
          (stored['notes'] != null && stored['notes'] is! List)) {
        throw const FormatException('Dados de preparação inválidos.');
      }
      final completed = (stored['completed'] as List? ?? [])
          .whereType<String>()
          .where(_tasks.containsKey)
          .toSet();
      final notes = (stored['notes'] as List? ?? [])
          .whereType<String>()
          .toList();
      if (!mounted) return;
      setState(() {
        _settings = settings;
        _completed = completed;
        _notes = notes;
      });
    } on Exception {
      if (mounted) setState(() => _loadFailed = true);
    }
  }

  Future<void> _save({Set<String>? completed, List<String>? notes}) async {
    if (_saving) return;
    final settings = _settings!;
    final nextCompleted = completed ?? _completed;
    final nextNotes = notes ?? _notes;
    setState(() => _saving = true);
    try {
      await settings.setString(
        _storageKey,
        jsonEncode({'completed': nextCompleted.toList(), 'notes': nextNotes}),
      );
      if (!mounted) return;
      setState(() {
        _completed = nextCompleted;
        _notes = nextNotes;
      });
    } on Exception {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Não foi possível salvar. Tente novamente.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _editNote([int? index]) async {
    var draft = index == null ? '' : _notes[index];
    final note = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(index == null ? 'Registrar erro' : 'Editar registro'),
        content: TextFormField(
          initialValue: draft,
          autofocus: true,
          minLines: 3,
          maxLines: 6,
          maxLength: 1000,
          decoration: const InputDecoration(
            labelText: 'Questão, erro e ponto para revisar',
          ),
          onChanged: (value) => draft = value,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () {
              if (draft.trim().isNotEmpty) Navigator.pop(context, draft.trim());
            },
            child: const Text('Salvar'),
          ),
        ],
      ),
    );
    if (!mounted || note == null) return;
    final notes = [..._notes];
    if (index == null) {
      notes.insert(0, note);
    } else {
      notes[index] = note;
    }
    await _save(notes: notes);
  }

  Future<void> _deleteNote(int index) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Excluir este registro?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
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
    await _save(notes: [..._notes]..removeAt(index));
  }

  @override
  Widget build(BuildContext context) =>
      PopScope(canPop: !_saving, child: _buildPage(context));

  Widget _buildPage(BuildContext context) {
    final titles = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text(Category.oabPreparation)),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Card(
                child: ListTile(
                  leading: const Icon(Icons.timer_outlined),
                  title: const Text('Cronômetro de simulado'),
                  subtitle: const Text(
                    'Treine com sessões de 30, 90 ou 300 minutos.',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const FocusSession.oab(),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              if (_settings == null)
                Center(
                  child: _loadFailed
                      ? OutlinedButton(
                          onPressed: () {
                            setState(() => _loadFailed = false);
                            _load();
                          },
                          child: const Text(
                            'Falha ao carregar. Tentar novamente',
                          ),
                        )
                      : const CircularProgressIndicator(),
                )
              else ...[
                Text('Checklist de estudo', style: titles.titleLarge),
                Text(
                  '${_completed.length} de ${_tasks.length} etapas concluídas',
                ),
                for (final task in _tasks.entries)
                  CheckboxListTile(
                    title: Text(task.value),
                    value: _completed.contains(task.key),
                    onChanged: _saving
                        ? null
                        : (checked) {
                            final next = {..._completed};
                            if (checked == true) {
                              next.add(task.key);
                            } else {
                              next.remove(task.key);
                            }
                            _save(completed: next);
                          },
                  ),
                const SizedBox(height: 16),
                Text('Caderno de erros', style: titles.titleLarge),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: OutlinedButton.icon(
                    onPressed: _saving ? null : () => _editNote(),
                    icon: const Icon(Icons.add),
                    label: const Text('Registrar erro'),
                  ),
                ),
                for (var index = 0; index < _notes.length; index++)
                  Card(
                    child: ListTile(
                      title: Text(_notes[index]),
                      onTap: _saving ? null : () => _editNote(index),
                      trailing: IconButton(
                        tooltip: 'Excluir registro',
                        onPressed: _saving ? null : () => _deleteNote(index),
                        icon: const Icon(Icons.delete_outline),
                      ),
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
