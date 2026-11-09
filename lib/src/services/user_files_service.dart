import 'local_ai_service.dart';
import '../utils/text_normalization.dart';
import 'dart:convert';
import 'dart:typed_data';
import 'package:syncfusion_flutter_pdf/pdf.dart';
import 'app_store.dart';
import '../models/exercise.dart';
import '../models/flashcard.dart';
import '../models/study_flow.dart';
import '../models/summary.dart';
import 'study_material_builder.dart';

final _extensionRegex = RegExp(r'\.[^.]+$');

Future<({int cards, int exercises})> importStudyDocument(
  AppStore db,
  String name,
  Uint8List bytes,
  String text, {
  StudyFlow? flow,
}) async {
  if (text.trim().isEmpty) {
    throw const FormatException(
      'Não foi encontrado texto no arquivo. PDFs digitalizados precisam de OCR antes da importação.',
    );
  }
  final title = name.replaceFirst(_extensionRegex, '');
  final material = StudyMaterialBuilder.fromText(text, title, plan: flow?.plan);
  final cards = <Flashcard>[];
  final exercises = <Exercise>[];
  var content = text;
  var summaryTitle = title;

  final ai = LocalAiService.instance;
  await ai.initialize();
  final isAiActive = ai.installed && ai.enabled;

  if (isAiActive) {
    try {
      // Otimização para documentos longos: processa os trechos essenciais com o Gemma 4 para evitar travamentos
      final textToProcess = text.length > 7000 ? text.substring(0, 7000) : text;
      final remodeled = await ai.interpretAndRemodel(
        textToProcess,
        title: title,
        plan: flow?.plan,
        sourceName: name,
      );
      if (remodeled.summaries.isNotEmpty) {
        summaryTitle = remodeled.summaries.first.title;
        content =
            '${remodeled.summaries.map((s) => s.content).join('\n\n')}\n\n'
            '── Arquivo Original Enviado: $name ──\n\n$text';
        cards.addAll(remodeled.flashcards);
        exercises.addAll(remodeled.exercises);
      }
    } catch (_) {
      content =
          '$text\n\n── Nota ──\nA interpretação e remodelagem por Gemma 4 não pôde ser concluída. O texto original foi preservado.';
    }
  }
  // Se não gerou flashcards ou exercícios pelo Gemma (ou IA inativa), usa os identificados na apostila/texto
  if (cards.isEmpty) {
    cards.addAll(material.cards);
  }
  if (exercises.isEmpty) {
    exercises.addAll(material.exercises);
  } else {
    final existingNorms = exercises
        .map((exercise) => normalizeText(exercise.question))
        .toSet();
    for (final originalEx in material.exercises) {
      final norm = normalizeText(originalEx.question);
      final isDuplicate =
          norm.isNotEmpty &&
          existingNorms.any(
            (existing) =>
                existing.isNotEmpty &&
                (existing.contains(norm) || norm.contains(existing)),
          );
      if (!isDuplicate) {
        exercises.add(originalEx);
        if (norm.isNotEmpty) existingNorms.add(norm);
      }
    }
  }

  if (!isAiActive && content == text) {
    content =
        '$text\n\n── Nota: Gemma 4 inativo ──\nArquivo importado no formato original. Ative o Gemma 4 em Configurações para interpretação e remodelagem pedagógica automática.';
  }

  await db.importStudyDocument(
    file: userFileRecord(name, bytes, text),
    summary: Summary(
      title: summaryTitle,
      content: content,
      createdAt: DateTime.now(),
    ).toMap(),
    cards: cards.map((c) => c.toMap()).toList(),
    exercises: exercises.map((e) => e.toMap()).toList(),
    studyFlowId: flow?.id,
  );
  return (cards: cards.length, exercises: exercises.length);
}

const maxUserFileBytes = 25 * 1024 * 1024;

String extractUserFileText(String name, Uint8List bytes) {
  if (bytes.length > maxUserFileBytes) {
    throw const FormatException('O arquivo deve ter no máximo 25 MB.');
  }
  final extension = name.split('.').last.toLowerCase();
  if (!['pdf', 'txt', 'md', 'markdown'].contains(extension)) {
    throw const FormatException('Selecione um arquivo PDF, TXT ou Markdown.');
  }
  if (extension == 'pdf') {
    final document = PdfDocument(inputBytes: bytes);
    try {
      return PdfTextExtractor(document).extractText();
    } finally {
      document.dispose();
    }
  }
  return utf8.decode(bytes, allowMalformed: true);
}

Map<String, Object?> userFileRecord(
  String name,
  Uint8List bytes,
  String text,
) => {
  'name': name,
  'extension': name.split('.').last.toLowerCase(),
  'size': bytes.length,
  'content': text,
  'original': bytes,
  'createdAt': DateTime.now().toIso8601String(),
};
