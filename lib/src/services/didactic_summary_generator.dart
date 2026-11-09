import '../utils/text_normalization.dart';
import 'local_ai_service.dart';

final _sourceUrlRegex = RegExp(r'\n*Fonte:\s*https?://\S+', caseSensitive: false);
final _doubleNewlineRegex = RegExp(r'\n{2,}');

class DidacticSummaryGenerator {
  /// Gera ou ajusta um resumo para o tema utilizando a IA Local (Gemma 4 E2B),
  /// com fallback heurístico automático caso a IA não esteja ativa.
  static Future<String> generateOrAdjustSummary({
    required String topic,
    String? subcategory,
    String? categoryId,
    String? focus,
    String? description,
    String? existingContent,
    void Function(String)? onProgress,
  }) async {
    final ai = LocalAiService.instance;
    await ai.initialize();
    return ai.adjustOrGenerateDidacticSummary(
      topic: topic,
      subcategory: subcategory,
      categoryId: categoryId,
      focus: focus,
      description: description,
      existingContent: existingContent,
      onText: onProgress,
    );
  }

  /// Gerador heurístico estruturado para quando o modelo local de IA estiver desativado.
  static String heuristicGenerate({
    required String topic,
    String? subcategory,
    String? categoryId,
    String? focus,
    String? description,
    String? existingContent,
  }) {
    final sub = subcategory ?? topic;
    final norm = normalizeText('$sub ${focus ?? ''} ${categoryId ?? ''}');
    final buffer = StringBuffer();

    final titleHeader = focus != null && focus.trim().isNotEmpty
        ? '$sub · ${focus.trim()}'
        : sub;

    buffer.writeln('# 📚 Resumo Didático: $titleHeader\n');

    if (description != null && description.trim().isNotEmpty) {
      buffer.writeln('> 🎯 **Foco & Objetivo do Aluno:** ${description.trim()}\n');
    }

    // 1. VISÃO GERAL
    buffer.writeln('## 🎯 Visão Geral & Propósito do Estudo\n');
    if (existingContent != null && existingContent.trim().isNotEmpty) {
      final clean = existingContent
          .replaceAll(_sourceUrlRegex, '')
          .trim();
      final paragraphs = clean
          .split(_doubleNewlineRegex)
          .where((p) => p.trim().length > 40 && !p.startsWith('> 🎯'))
          .toList();
      if (paragraphs.isNotEmpty) {
        buffer.writeln('${paragraphs.first.trim()}\n');
      } else {
        buffer.writeln('Este estudo aprofunda os conceitos fundamentais de **$sub**, '
            'estruturando os princípios essenciais para domínio do conteúdo.\n');
      }
    } else {
      buffer.writeln('Este módulo didático desenvolve os eixos estruturantes de **$sub**, '
          'proporcionando compreensão teórica e capacidade de resolução prática.\n');
    }

    // 2. FUNDAMENTOS E COMO AS FÓRMULAS / CONCEITOS FUNCIONAM
    buffer.writeln('## 🧠 Fundamentos & Mecânica do Conceito\n');
    if (norm.contains('matemat') || norm.contains('calculo') || norm.contains('algebra') || norm.contains('deriv') || norm.contains('integ')) {
      buffer.writeln('### 📐 Como as Fórmulas e Conceitos Matemáticos Funcionam:\n'
          'Na matemática, cada fórmula é a expressão condensada de uma relação geométrica ou física contínua.\n\n'
          '• **Dissecação dos Termos e Variáveis:**\n'
          '  - Cada variável representa uma dimensão mensurável do sistema sob análise.\n'
          '  - Os operadores relacionam taxas de variação instantânea (como no cálculo diferencial) ou acúmulo contínuo de áreas/volumes (como no cálculo integral).\n\n'
          '• **A Lógica da Construção:**\n'
          '  - A dedução parte da passagem ao limite de retas secantes ou somas discretas de Riemann, transformando aproximações finitas em valores contínuos exatos.\n');
    } else if (norm.contains('fisic') || norm.contains('astrofis') || norm.contains('quantic') || norm.contains('relativid')) {
      buffer.writeln('### 🌌 Leis Físicas e Fenomenologia Cósmica:\n'
          'As equações da física e astrofísica modelam leis de conservação fundamentais do universo (energia, momento linear e angular).\n\n'
          '• **Significado das Grandezas:**\n'
          '  - As constantes universais (c, G, ℏ) atuam como fatores de escala entre espaço, tempo, massa e radiação.\n'
          '  - A curvatura do espaço-tempo e as flutuações quânticas delimitam o comportamento de objetos compactos e campos gravitacionais.\n');
    } else if (norm.contains('idioma') || norm.contains('ingles') || norm.contains('alem') || norm.contains('espanh') || norm.contains('franc')) {
      buffer.writeln('### 🌍 Estrutura Gramatical e Mecânica da Língua:\n'
          '• **Padrões e Regras Essenciais:**\n'
          '  - Observe a ordem dos constituintes na oração (sujeito, verbo, complementos diretos e indiretos).\n'
          '  - Preste atenção nas desinências de tempo, modo e concordância que diferem do português.\n');
    } else {
      buffer.writeln('• **Princípios Fundamentais:**\n'
          '  - Identificação dos axiomas e premissas estruturais da matéria.\n'
          '  - Análise sistemática das causas, consequências e correlações entre os tópicos.\n');
    }

    // 3. APLICAÇÃO PRÁTICA E EXEMPLO RESOLVIDO PASSO A PASSO
    buffer.writeln('## 📐 Aplicação Prática & Exemplo Resolvido Passo a Passo\n');
    if (norm.contains('matemat') || norm.contains('calculo') || norm.contains('algebra')) {
      buffer.writeln('**Exemplo Metodológico de Resolução:**\n'
          '1. **Passo 1 (Mapeamento dos Dados):** Extraia as variáveis e identifique claramente a incógnita ou a taxa a ser determinada.\n'
          '2. **Passo 2 (Escolha e Aplicação da Fórmula):** Selecione a relação fundamental correspondente à operação necessária.\n'
          '3. **Passo 3 (Desenvolvimento Algébrico):** Execute as etapas algébricas com atenção redobrada aos sinais e regras de precedência.\n'
          '4. **Passo 4 (Interpretação e Verificação):** Analise se a grandeza e a unidade do resultado são consistentes com a realidade do problema.\n');
    } else if (norm.contains('idioma') || norm.contains('ingles') || norm.contains('alem')) {
      buffer.writeln('**Exemplo Prático Contextualizado:**\n'
          '• Aplique as estruturas aprendidas em situações reais de diálogo e leitura de textos autênticos.\n'
          '• Pratique a formulação ativa de frases e a resposta a perguntas cotidianas.\n');
    } else {
      buffer.writeln('**Estudo de Caso / Aplicação Concreta:**\n'
          '• Conecte a fundamentação teórica aos problemas práticos reais enfrentados em exames, provas e desafios profissionais.\n');
    }

    // 4. SÍNTESE E PONTOS DE FIXAÇÃO
    buffer.writeln('## ⚡ Síntese Rápida & Pontos de Fixação\n'
        '• **Regra de Ouro:** Revise periodicamente os conceitos centrais para garantir consolidação de longo prazo.\n'
        '• **Atenção aos Detalhes:** Evite erros frequentes praticando ativamente com os exercícios e flashcards deste StudyFlow.\n'
        '• **Próximo Passo:** Teste seu entendimento resolvendo as questões práticas associadas.');

    return buffer.toString();
  }
}
