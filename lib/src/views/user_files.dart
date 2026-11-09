import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../providers.dart';
import '../services/user_files_service.dart';

String fileSizeLabel(int size) => size >= 1024 * 1024
    ? '${(size / (1024 * 1024)).toStringAsFixed(1)} MB'
    : size >= 1024
    ? '${(size / 1024).toStringAsFixed(1)} KB'
    : '$size B';

class UserFiles extends ConsumerStatefulWidget {
  const UserFiles({super.key});
  @override
  ConsumerState<UserFiles> createState() => _UserFilesState();
}

class _UserFilesState extends ConsumerState<UserFiles> {
  String _query = '', _format = 'Todos';
  bool _busy = false, _newestFirst = true;

  void _message(String message) {
    if (mounted)
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _upload() async {
    setState(() => _busy = true);
    try {
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'txt', 'md', 'markdown'],
      );
      if (files.isEmpty || !mounted) return;
      final file = files.single;
      final bytes = await file.readAsBytes();
      final text = extractUserFileText(file.name, bytes);
      if (!mounted) return;
      final generated = await importStudyDocument(
        ref.read(appStoreProvider),
        file.name,
        bytes,
        text,
      );
      if (!mounted) return;
      await refreshStudyContent(ref, includeFiles: true);
      _message(
        generated.exercises > 0
            ? '${generated.exercises} exercícios extraídos. Texto completo salvo na biblioteca.'
            : 'Texto explicativo salvo na biblioteca. ${generated.cards} flashcards para revisão.',
      );
    } catch (e) {
      _message(
        e is FormatException
            ? e.message
            : 'Não foi possível importar. Verifique se o arquivo é válido e tente novamente.',
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete(Map<String, Object?> file) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Excluir arquivo?'),
        content: Text(
          '“${file['name']}” será removido da biblioteca. O arquivo de origem e os exercícios e flashcards já gerados serão preservados.',
        ),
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
    if (confirmed != true || !mounted) return;
    try {
      await ref.read(appStoreProvider).delete('user_files', file['id'] as int);
      if (!mounted) return;
      ref.invalidate(userFilesProvider);
      _message('Arquivo removido da biblioteca.');
    } catch (_) {
      _message('Não foi possível excluir o arquivo. Tente novamente.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final files = ref.watch(userFilesProvider);
    final colors = Theme.of(context).colorScheme;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 16,
                runSpacing: 12,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Sua biblioteca de arquivos',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text('PDF, TXT e Markdown · até 25 MB por arquivo'),
                    ],
                  ),
                  FilledButton.icon(
                    onPressed: _busy ? null : _upload,
                    icon: const Icon(Icons.upload_file_outlined),
                    label: Text(_busy ? 'Importando…' : 'Enviar arquivo'),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              TextField(
                onChanged: (value) => setState(() => _query = value),
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search),
                  hintText: 'Buscar por nome do arquivo',
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  for (final format in ['Todos', 'PDF', 'TXT', 'Markdown'])
                    ChoiceChip(
                      label: Text(format),
                      selected: _format == format,
                      onSelected: (_) => setState(() => _format = format),
                    ),
                  TextButton.icon(
                    onPressed: () =>
                        setState(() => _newestFirst = !_newestFirst),
                    icon: const Icon(Icons.sort),
                    label: Text(_newestFirst ? 'Mais recentes' : 'Nome A–Z'),
                  ),
                ],
              ),
              if (_busy)
                const Padding(
                  padding: EdgeInsets.only(top: 12),
                  child: LinearProgressIndicator(),
                ),
            ],
          ),
        ),
        Expanded(
          child: files.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, __) => Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Não foi possível carregar seus arquivos.'),
                  TextButton(
                    onPressed: () => ref.invalidate(userFilesProvider),
                    child: const Text('Tentar novamente'),
                  ),
                ],
              ),
            ),
            data: (all) {
              final filtered = all.where((file) {
                final ext = file['extension'] as String;
                final matchesFormat =
                    _format == 'Todos' ||
                    (_format == 'Markdown'
                        ? ['md', 'markdown'].contains(ext)
                        : ext == _format.toLowerCase());
                return matchesFormat &&
                    (file['name'] as String).toLowerCase().contains(
                      _query.trim().toLowerCase(),
                    );
              }).toList();
              if (!_newestFirst)
                filtered.sort(
                  (a, b) => (a['name'] as String).toLowerCase().compareTo(
                    (b['name'] as String).toLowerCase(),
                  ),
                );
              if (filtered.isEmpty)
                return SingleChildScrollView(
                  padding: const EdgeInsets.all(28),
                  child: Center(
                    child: Column(
                      children: [
                        const SizedBox(height: 24),
                        Icon(
                          all.isEmpty
                              ? Icons.folder_open_outlined
                              : Icons.search_off,
                          size: 60,
                          color: colors.primary,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          all.isEmpty
                              ? 'Seus materiais começam aqui'
                              : 'Nenhum arquivo encontrado',
                          style: Theme.of(context).textTheme.titleLarge,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          all.isEmpty
                              ? 'Envie um documento para guardar e consultar o texto quando precisar.\nArquivos importados antes desta biblioteca precisam ser reenviados.'
                              : 'Experimente outro nome ou formato.',
                          textAlign: TextAlign.center,
                        ),
                        if (all.isEmpty) ...[
                          const SizedBox(height: 20),
                          OutlinedButton.icon(
                            onPressed: _busy ? null : _upload,
                            icon: const Icon(Icons.add),
                            label: const Text('Adicionar primeiro arquivo'),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              return ListView.separated(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                itemCount: filtered.length + 1,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  if (index == 0)
                    return Text(
                      '${filtered.length} de ${all.length} arquivos',
                      style: TextStyle(color: colors.onSurfaceVariant),
                    );
                  final file = filtered[index - 1];
                  final pdf = file['extension'] == 'pdf';
                  return Card(
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      leading: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: colors.primaryContainer,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          pdf
                              ? Icons.picture_as_pdf_outlined
                              : Icons.description_outlined,
                          color: colors.onPrimaryContainer,
                        ),
                      ),
                      title: Text(
                        file['name'] as String,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(
                        '${(file['extension'] as String).toUpperCase()} · ${fileSizeLabel(file['size'] as int)}\nEnviado em ${DateFormat('dd/MM/yyyy · HH:mm').format(DateTime.parse(file['createdAt'] as String))}',
                      ),
                      isThreeLine: true,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => UserFileReader(
                            fileId: file['id'] as int,
                            name: file['name'] as String,
                          ),
                        ),
                      ),
                      trailing: IconButton(
                        tooltip: 'Excluir arquivo',
                        onPressed: () => _delete(file),
                        icon: Icon(Icons.delete_outline, color: colors.error),
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

class UserFileReader extends ConsumerStatefulWidget {
  const UserFileReader({super.key, required this.fileId, required this.name});
  final int fileId;
  final String name;
  @override
  ConsumerState<UserFileReader> createState() => _UserFileReaderState();
}

class _UserFileReaderState extends ConsumerState<UserFileReader> {
  late Future<Map<String, Object?>> _document;
  bool _saving = false;
  double _fontSize = 16;

  @override
  void initState() {
    super.initState();
    _document = _load();
  }

  Future<Map<String, Object?>> _load() async {
    final rows = await ref
        .read(appStoreProvider)
        .query(
          'user_files',
          where: 'id = ?',
          whereArgs: [widget.fileId],
          limit: 1,
        );
    if (rows.isEmpty) throw StateError('Arquivo não encontrado.');
    return rows.single;
  }

  Future<void> _save(Map<String, Object?> file) async {
    setState(() => _saving = true);
    try {
      final uri = await FilePicker.saveFile(
        fileName: file['name'] as String,
        bytes: file['original'] as Uint8List,
        mimeType: file['extension'] == 'pdf' ? 'application/pdf' : 'text/plain',
        dialogTitle: 'Salvar cópia do arquivo original',
      );
      if (uri != null && mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Cópia salva.')));
    } catch (_) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Não foi possível salvar a cópia. Tente novamente.'),
          ),
        );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.name)),
    body: FutureBuilder<Map<String, Object?>>(
      future: _document,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done)
          return const Center(child: CircularProgressIndicator());
        if (snapshot.hasError)
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Não foi possível abrir este arquivo.'),
                TextButton(
                  onPressed: () => setState(() => _document = _load()),
                  child: const Text('Tentar novamente'),
                ),
              ],
            ),
          );
        final file = snapshot.data!;
        final text = file['content'] as String;
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Wrap(
                spacing: 12,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Chip(
                    label: Text(
                      '${(file['extension'] as String).toUpperCase()} · ${fileSizeLabel(file['size'] as int)}',
                    ),
                  ),
                  IconButton(
                    tooltip: 'Diminuir texto',
                    onPressed: _fontSize <= 12
                        ? null
                        : () => setState(() => _fontSize -= 2),
                    icon: const Icon(Icons.text_decrease),
                  ),
                  IconButton(
                    tooltip: 'Aumentar texto',
                    onPressed: _fontSize >= 28
                        ? null
                        : () => setState(() => _fontSize += 2),
                    icon: const Icon(Icons.text_increase),
                  ),
                  FilledButton.icon(
                    onPressed: _saving ? null : () => _save(file),
                    icon: const Icon(Icons.download_outlined),
                    label: Text(_saving ? 'Salvando…' : 'Salvar original'),
                  ),
                ],
              ),
            ),
            if (file['extension'] == 'pdf')
              const Padding(
                padding: EdgeInsets.fromLTRB(20, 0, 20, 12),
                child: Text(
                  'Prévia do texto extraído do PDF. Imagens e diagramação estão disponíveis no arquivo original.',
                ),
              ),
            const Divider(height: 1),
            Expanded(
              child: SelectionArea(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 820),
                      child: Text(
                        text.trim().isEmpty
                            ? 'Este arquivo não possui texto extraível. Salve o original para visualizar seu conteúdo em um leitor de PDF.'
                            : text,
                        style: TextStyle(fontSize: _fontSize, height: 1.8),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    ),
  );
}
