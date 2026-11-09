import '../widgets/local_ai_activity.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../services/user_files_service.dart';
import '../../providers.dart';

/// Importa PDF/TXT/MD e distingue questões originais de texto explicativo.
/// A geração é local e baseada em heurísticas; não exige uma API de IA.
Future<void> showImportMaterialDialog(
  BuildContext context,
  WidgetRef ref,
) async {
  final selected = ref.read(selectedStudyFlowProvider);
  final flows = await ref.read(studyFlowsProvider.future);
  final flow = flows.where((f) => f.id == selected).firstOrNull;
  if (!context.mounted) return;
  if (selected != null && flow == null) return;
  bool busy = false;
  String status =
      'Envie uma apostila, lista de exercícios ou texto explicativo. O conteúdo será organizado automaticamente.';
  String? error;
  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) => StatefulBuilder(
      builder: (context, setState) => PopScope(
        canPop: !busy,
        child: AlertDialog(
          title: const Text('Importar material de estudo'),
          content: SizedBox(
            width: 440,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(status),
                  if (busy) ...[
                    const SizedBox(height: 16),
                    const LinearProgressIndicator(),
                    const LocalAiActivity(),
                  ],
                  if (error != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      error!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  const Text(
                    'Formatos aceitos: PDF, TXT e Markdown (.md). PDFs digitalizados como imagem podem exigir OCR e não são reconhecidos nesta versão.',
                    style: TextStyle(fontSize: 12),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: busy ? null : () => Navigator.pop(dialogContext),
              child: const Text('Fechar'),
            ),
            FilledButton.icon(
              onPressed: busy
                  ? null
                  : () async {
                      setState(() {
                        busy = true;
                        error = null;
                        status = 'Abrindo seletor de arquivos…';
                      });
                      try {
                        final result = await FilePicker.pickFiles(
                          type: FileType.custom,
                          allowedExtensions: ['pdf', 'txt', 'md', 'markdown'],
                        );
                        if (result.isEmpty) {
                          if (dialogContext.mounted)
                            setState(() {
                              busy = false;
                              status = 'Nenhum arquivo selecionado.';
                            });
                          return;
                        }
                        final file = result.single;
                        final bytes = await file.readAsBytes();
                        if (!dialogContext.mounted) return;
                        setState(
                          () => status = 'Extraindo texto de ${file.name}…',
                        );
                        final text = extractUserFileText(file.name, bytes);
                        if (text.trim().isEmpty)
                          throw Exception(
                            'O arquivo não contém texto suficiente. Se for PDF digitalizado, será necessário OCR.',
                          );
                        setState(
                          () => status =
                              'Processando 100% local no aparelho com a IA local instalada (Gemma 4 E2B offline)…',
                        );
                        final generated = await importStudyDocument(
                          ref.read(appStoreProvider),
                          file.name,
                          bytes,
                          text,
                          flow: flow,
                        );
                        if (!dialogContext.mounted) return;
                        await refreshStudyContent(ref, includeFiles: true);
                        if (dialogContext.mounted) Navigator.pop(dialogContext);
                        if (context.mounted)
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                generated.exercises > 0
                                    ? '${generated.exercises} exercícios em Estudar → Exercícios. Texto completo em Biblioteca → Textos.'
                                    : 'Conteúdo salvo em Biblioteca → Textos. ${generated.cards} flashcards para revisão.',
                              ),
                            ),
                          );
                      } catch (e) {
                        if (dialogContext.mounted)
                          setState(() {
                            busy = false;
                            error = e.toString().replaceFirst(
                              'Exception: ',
                              '',
                            );
                            status = 'A importação não foi concluída.';
                          });
                      }
                    },
              icon: const Icon(Icons.upload_file),
              label: const Text('Selecionar arquivo'),
            ),
          ],
        ),
      ),
    ),
  );
}
