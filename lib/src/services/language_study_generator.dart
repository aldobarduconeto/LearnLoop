import '../models/exercise.dart';
import '../models/flashcard.dart';
import '../models/summary.dart';
import '../utils/text_normalization.dart';

class LanguageStudyPackage {
  final List<Exercise> exercises;
  final List<Flashcard> flashcards;
  final List<Summary> summaries;

  const LanguageStudyPackage({
    required this.exercises,
    required this.flashcards,
    required this.summaries,
  });
}

class LanguageStudyGenerator {
  static bool isLanguageTopic(String? categoryId, String? subcategory, [String? name]) {
    if (categoryId == 'languages') return true;
    final text = normalizeText('${subcategory ?? ''} ${name ?? ''}');
    const known = [
      'alemao', 'alemã', 'german', 'deutsch',
      'ingles', 'inglesa', 'english',
      'espanhol', 'espanhola', 'spanish',
      'frances', 'francesa', 'french',
      'italiano', 'italiana', 'italian',
      'japones', 'japonesa', 'japanese',
      'chines', 'chinesa', 'chinese',
      'russo', 'russa', 'russian',
      'coreano', 'coreana', 'korean',
      'idioma', 'lingua',
    ];
    return known.any(text.contains);
  }

  static String detectLanguage(String? subcategory, [String? name]) {
    final text = normalizeText('${subcategory ?? ''} ${name ?? ''}');
    if (text.contains('alem') || text.contains('german') || text.contains('deutsch')) return 'Alemão';
    if (text.contains('ingl') || text.contains('english')) return 'Inglês';
    if (text.contains('espanh') || text.contains('spanish') || text.contains('castelh')) return 'Espanhol';
    if (text.contains('franc') || text.contains('french')) return 'Francês';
    if (text.contains('ital') || text.contains('italian')) return 'Italiano';
    return subcategory ?? 'Alemão';
  }

  static LanguageStudyPackage generateCompletePackage({
    required String language,
    int difficulty = 0,
    String? subcategory,
    String? labelPrefix,
    String? description,
  }) {
    final lang = detectLanguage(subcategory, language);
    final now = DateTime.now();
    final sub = subcategory ?? lang;
    final prefix = labelPrefix ?? '$sub — ';

    LanguageStudyPackage pkg;
    switch (lang) {
      case 'Alemão':
        pkg = _buildGermanPackage(sub, prefix, difficulty, now);
        break;
      case 'Inglês':
        pkg = _buildEnglishPackage(sub, prefix, difficulty, now);
        break;
      case 'Espanhol':
        pkg = _buildSpanishPackage(sub, prefix, difficulty, now);
        break;
      case 'Francês':
        pkg = _buildFrenchPackage(sub, prefix, difficulty, now);
        break;
      case 'Italiano':
        pkg = _buildItalianPackage(sub, prefix, difficulty, now);
        break;
      default:
        pkg = _buildGenericLanguagePackage(lang, sub, prefix, difficulty, now);
        break;
    }

    if (description != null && description.trim().isNotEmpty) {
      final goalHeader = '> 🎯 **Objetivo & Motivo do Estudo:** ${description.trim()}\n\n';
      final enrichedSummaries = [
        for (var i = 0; i < pkg.summaries.length; i++)
          i == 0
              ? Summary(
                  id: pkg.summaries[i].id,
                  title: pkg.summaries[i].title,
                  content: '$goalHeader${pkg.summaries[i].content}',
                  createdAt: pkg.summaries[i].createdAt,
                )
              : pkg.summaries[i],
      ];
      return LanguageStudyPackage(
        exercises: pkg.exercises,
        flashcards: pkg.flashcards,
        summaries: enrichedSummaries,
      );
    }
    return pkg;
  }

  static LanguageStudyPackage _buildGermanPackage(
    String subcategory,
    String prefix,
    int difficulty,
    DateTime now,
  ) {
    final exercises = <Exercise>[
      // --- 1. VOCABULÁRIO (VOCABULARY) ---
      Exercise(
        question: 'Vocabulário · Qual é o significado correto da saudação "Guten Morgen" em alemão?',
        options: const [
          'Bom dia (usado pela manhã)',
          'Boa noite ao se despedir',
          'Até logo / Tchau',
          'Muito obrigado',
        ],
        correctIndex: 0,
        explanation: '"Guten Morgen" significa "Bom dia" em alemão e é usado durante o período da manhã até cerca de 11h. "Guten Tag" é usado ao longo do dia e "Guten Abend" à noite.',
        difficulty: 0,
        categoryId: 'languages',
        subcategory: subcategory,
        createdAt: now,
      ),
      Exercise(
        question: 'Vocabulário · No vocabulário essencial, como se diz "por favor" e "obrigado(a)" em alemão?',
        options: const [
          'Bitte e Danke',
          'Hallo e Tschüss',
          'Ja e Nein',
          'Guten Tag e Auf Wiedersehen',
        ],
        correctIndex: 0,
        explanation: '"Danke" significa "obrigado(a)" e "Bitte" significa "por favor" (além de ser usado como "de nada" em resposta a Danke).',
        difficulty: 0,
        categoryId: 'languages',
        subcategory: subcategory,
        createdAt: now,
      ),
      Exercise(
        question: 'Vocabulário · Qual é a palavra correta para "água" em alemão, acompanhada de seu artigo?',
        options: const [
          'das Wasser',
          'der Apfel',
          'die Milch',
          'das Brot',
        ],
        correctIndex: 0,
        explanation: '"Das Wasser" é a palavra para água em alemão (substantivo neutro). "Der Apfel" é maçã, "die Milch" é leite e "das Brot" é pão.',
        difficulty: 0,
        categoryId: 'languages',
        subcategory: subcategory,
        createdAt: now,
      ),
      Exercise(
        question: 'Vocabulário · Qual alternativa apresenta a sequência correta dos números 1, 2, 3 e 4 em alemão?',
        options: const [
          'eins, zwei, drei, vier',
          'uno, due, tre, quattro',
          'un, deux, trois, quatre',
          'one, two, three, four',
        ],
        correctIndex: 0,
        explanation: 'A contagem básica em alemão é: 1 = eins, 2 = zwei, 3 = drei, 4 = vier, 5 = fünf, 6 = sechs, 7 = sieben, 8 = acht, 9 = neun, 10 = zehn.',
        difficulty: 0,
        categoryId: 'languages',
        subcategory: subcategory,
        createdAt: now,
      ),

      // --- 2. GRAMÁTICA (GRAMMAR) ---
      Exercise(
        question: 'Gramática · Quais são os três artigos definidos no caso nominativo singular em alemão (masculino, feminino e neutro)?',
        options: const [
          'der (masculino), die (feminino), das (neutro)',
          'ein (masculino), eine (feminino), ein (neutro)',
          'den (masculino), die (feminino), das (neutro)',
          'dem (masculino), der (feminino), dem (neutro)',
        ],
        correctIndex: 0,
        explanation: 'Em alemão, o gênero gramatical no caso nominativo é marcado por: "der" (masculino - ex: der Mann), "die" (feminino - ex: die Frau) e "das" (neutro - ex: das Kind).',
        difficulty: 0,
        categoryId: 'languages',
        subcategory: subcategory,
        createdAt: now,
      ),
      Exercise(
        question: 'Gramática · Complete a frase com a conjugação correta do verbo "sein" (ser/estar): "Ich ___ Student."',
        options: const [
          'bin',
          'bist',
          'ist',
          'sind',
        ],
        correctIndex: 0,
        explanation: 'O verbo irregular "sein" (ser/estar) conjuga-se no presente como: Ich bin, du bist, er/sie/es ist, wir sind, ihr seid, sie/Sie sind. Logo: "Ich bin Student".',
        difficulty: 0,
        categoryId: 'languages',
        subcategory: subcategory,
        createdAt: now,
      ),
      Exercise(
        question: 'Gramática · Como se conjuga o verbo regular "lernen" (aprender) para a 1ª pessoa do singular (ich)?',
        options: const [
          'Ich lerne',
          'Ich lernst',
          'Ich lernt',
          'Ich lernen',
        ],
        correctIndex: 0,
        explanation: 'A terminação regular da 1ª pessoa do singular (ich) no presente é "-e": lern- + e = lerne ("Ich lerne Deutsch" = Eu aprendo alemão).',
        difficulty: 0,
        categoryId: 'languages',
        subcategory: subcategory,
        createdAt: now,
      ),
      Exercise(
        question: 'Gramática · Qual é o pronome pessoal correto para "nós" em alemão?',
        options: const [
          'wir',
          'ihr',
          'sie',
          'du',
        ],
        correctIndex: 0,
        explanation: 'Os pronomes pessoais em alemão são: ich (eu), du (tu/você), er (ele), sie (ela), es (neutro), wir (nós), ihr (vocês), sie/Sie (eles/elas / o senhor / a senhora).',
        difficulty: 0,
        categoryId: 'languages',
        subcategory: subcategory,
        createdAt: now,
      ),

      // --- 3. LEITURA & INTERPRETAÇÃO (READING COMPREHENSION) ---
      Exercise(
        question: 'Leitura · Leia o diálogo:\n— Hallo! Wie heißt du?\n— Hallo! Ich heiße Thomas und komme aus Berlin. Und du?\nDe acordo com a leitura, qual é a cidade de origem de Thomas?',
        options: const [
          'Berlim',
          'Munique',
          'Viena',
          'Hamburgo',
        ],
        correctIndex: 0,
        explanation: 'No texto, Thomas afirma explicitamente: "Ich heiße Thomas und komme aus Berlin" (Eu me chamo Thomas e venho de Berlim). O verbo "kommen aus" indica procedência.',
        difficulty: 0,
        categoryId: 'languages',
        subcategory: subcategory,
        createdAt: now,
      ),
      Exercise(
        question: 'Leitura · Leia o pequeno texto:\n"Guten Tag! Mein Name ist Anna. Ich lerne seit drei Monaten Deutsch und finde die Sprache sehr schön und interessant."\nO que Anna declara sobre o idioma alemão?',
        options: const [
          'Que considera o idioma muito bonito e interessante',
          'Que já fala alemão fluentemente sem dificuldades',
          'Que desistiu de estudar porque acha muito complicado',
          'Que estuda alemão há dez anos na universidade',
        ],
        correctIndex: 0,
        explanation: 'A expressão "finde die Sprache sehr schön und interessant" traduz-se como "acho o idioma muito bonito e interessante" ("sehr schön" = muito bonito, "interessant" = interessante).',
        difficulty: 0,
        categoryId: 'languages',
        subcategory: subcategory,
        createdAt: now,
      ),
      Exercise(
        question: 'Leitura · Leia o convite:\n"Liebe Freunde, am Samstag feiere ich meinen Geburtstag um 19 Uhr zu Hause. Es gibt Musik, Kuchen und Getränke. Herzlich willkommen!"\nQual é a comemoração anunciada no convite?',
        options: const [
          'Uma festa de aniversário em casa no sábado',
          'Um almoço de formatura em um restaurante',
          'Um concerto de música clássica no teatro',
          'Uma aula coletiva de conversação no domingo',
        ],
        correctIndex: 0,
        explanation: '"Geburtstag" é aniversário ("feiere ich meinen Geburtstag" = comemoro meu aniversário). "Am Samstag" = no sábado, "zu Hause" = em casa.',
        difficulty: 0,
        categoryId: 'languages',
        subcategory: subcategory,
        createdAt: now,
      ),
    ];

    final flashcards = <Flashcard>[
      Flashcard(
        question: 'Como se diz "Bom dia" e "Boa tarde" em alemão?',
        answer: 'Guten Morgen (pela manhã) e Guten Tag (durante o dia / boa tarde).',
        difficulty: 0,
        categoryId: 'languages',
        subcategory: subcategory,
        createdAt: now,
      ),
      Flashcard(
        question: 'Quais são os 3 artigos definidos no alemão?',
        answer: 'Der (masculino), Die (feminino), Das (neutro). Plural para todos: Die.',
        difficulty: 0,
        categoryId: 'languages',
        subcategory: subcategory,
        createdAt: now,
      ),
      Flashcard(
        question: 'Como se conjuga o verbo "sein" (ser/estar) para ich, du e wir?',
        answer: 'Ich bin (eu sou/estou), Du bist (tu és/estás), Wir sind (nós somos/estamos).',
        difficulty: 0,
        categoryId: 'languages',
        subcategory: subcategory,
        createdAt: now,
      ),
      Flashcard(
        question: 'O que significa a pergunta "Wie geht es dir?" em alemão?',
        answer: '"Como vai você?" / "Como você está?". Resposta comum: "Gut, danke!" (Bem, obrigado!).',
        difficulty: 0,
        categoryId: 'languages',
        subcategory: subcategory,
        createdAt: now,
      ),
      Flashcard(
        question: 'Como se diz "Sim", "Não" e "Por favor / De nada" em alemão?',
        answer: 'Ja (sim), Nein (não), Bitte (por favor / de nada).',
        difficulty: 0,
        categoryId: 'languages',
        subcategory: subcategory,
        createdAt: now,
      ),
    ];

    final summaries = <Summary>[
      Summary(
        title: '${prefix}Vocabulário Essencial e Expressões Cotidianas',
        content: '''# Vocabulário Essencial em Alemão (A1/A2)

O aprendizado de vocabulário é a base da comunicação diária em alemão. Domine estas palavras e expressões essenciais:

## 1. Saudações e Despedidas
* **Hallo!** — Olá! / Oi!
* **Guten Morgen** — Bom dia (usado até por volta das 11h).
* **Guten Tag** — Boa tarde / Olá (usado das 11h às 18h).
* **Guten Abend** — Boa noite (ao se encontrar à noite).
* **Gute Nacht** — Boa noite (ao ir dormir ou se despedir para a noite).
* **Auf Wiedersehen** — Adeus / Até a vista (formal).
* **Tschüss!** — Tchau! (informal e muito popular).

## 2. Cortesia e Diálogo Básico
* **Bitte** — Por favor / De nada / Pois não.
* **Danke / Danke schön** — Obrigado / Muito obrigado.
* **Vielen Dank** — Muitíssimo obrigado.
* **Entschuldigung!** — Desculpe! / Com licença!
* **Ja / Nein** — Sim / Não.
* **Wie geht es Ihnen?** — Como vai o(a) senhor(a)? (formal).
* **Wie geht's?** — Como vai? (informal).
* **Mir geht es gut, danke!** — Vou bem, obrigado!

## 3. Números Básicos (0 a 10)
* 0 = null, 1 = eins, 2 = zwei, 3 = drei, 4 = vier, 5 = fünf.
* 6 = sechs, 7 = sieben, 8 = acht, 9 = neun, 10 = zehn.''',
        createdAt: now,
      ),
      Summary(
        title: '${prefix}Gramática Fundamental: Artigos, Pronomes e Verbos',
        content: '''# Gramática Fundamental da Língua Alemã

A gramática alemã é lógica e estruturada. Os pilares para o nível iniciante e intermediário são:

## 1. Os Três Gêneros e Artigos Definidos (Nominativo)
Em alemão, todos os substantivos são escritos com inicial MAIÚSCULA e possuem um de três gêneros:
* **Masculino**: der Mann (o homem), der Tisch (a mesa/o balcão), der Apfel (a maçã).
* **Feminino**: die Frau (a mulher), die Schule (a escola), die Stadt (a cidade).
* **Neutro**: das Kind (a criança), das Buch (o livro), das Haus (a casa).
* **Plural (todos)**: die Männer, die Frauen, die Kinder.

## 2. Pronomes Pessoais
* **ich** = eu | **du** = tu / você informal | **er** = ele | **sie** = ela | **es** = neutro (para coisas com artigo 'das')
* **wir** = nós | **ihr** = vocês | **sie** = eles/elas | **Sie** (com maiúscula) = o(a) senhor(a) (formal).

## 3. O Verbo Essencial "sein" (ser/estar)
* ich **bin** (eu sou/estou)
* du **bist** (tu és/estás)
* er/sie/es **ist** (ele/ela é/está)
* wir **sind** (nós somos/estamos)
* ihr **seid** (vocês são/estão)
* sie/Sie **sind** (eles são / o senhor é)

## 4. Ordem das Palavras (Satzbau)
Numa oração afirmativa principal, o **verbo conjugado ocupa SEMPRE a 2ª posição**:
* *Ich lerne heute Deutsch.* (Eu aprendo alemão hoje.)
* *Heute lerne ich Deutsch.* (Hoje aprendo eu alemão.)''',
        createdAt: now,
      ),
      Summary(
        title: '${prefix}Textos de Leitura e Diálogos com Tradução',
        content: '''# Leitura e Diálogos Práticos em Alemão

Praticar a leitura de textos reais e diálogos acelera a compreensão auditiva e a solidez do vocabulário:

## Diálogo 1: Apresentação Pessoal (Sich vorstellen)
**Lucas:** Hallo! Wie heißt du?
*(Olá! Como você se chama?)*

**Maria:** Hallo! Ich heiße Maria. Und wie heißt du?
*(Olá! Eu me chamo Maria. E como você se chama?)*

**Lucas:** Mein Name ist Lucas. Woher kommst du, Maria?
*(Meu nome é Lucas. De onde você vem, Maria?)*

**Maria:** Ich komme aus Brasilien, aber ich wohne jetzt in Frankfurt. Und du?
*(Eu venho do Brasil, mas moro agora em Frankfurt. E você?)*

**Lucas:** Ich bin Deutscher und komme aus München. Was machst du beruflich?
*(Eu sou alemão e venho de Munique. O que você faz profissionalmente?)*

**Maria:** Ich bin Informatikerin und lerne Deutsch für die Arbeit.
*(Eu sou profissional de TI e aprendo alemão para o trabalho.)*

## Diálogo 2: No Café (Im Café)
**Garçom:** Guten Tag! Was möchten Sie bestellen?
*(Boa tarde! O que os senhores gostariam de pedir?)*

**Cliente:** Guten Tag! Ich möchte bitte einen Kaffee und ein Stück Apfelkuchen.
*(Boa tarde! Eu gostaria de um café e um pedaço de torta de maçã, por favor.)*

**Garçom:** Sehr gerne. Mit Milch und Zucker?
*(Com prazer. Com leite e açúcar?)*

**Cliente:** Nur mit etwas Milch, danke!
*(Apenas com um pouco de leite, obrigado!)*''',
        createdAt: now,
      ),
    ];

    return LanguageStudyPackage(
      exercises: exercises,
      flashcards: flashcards,
      summaries: summaries,
    );
  }

  static LanguageStudyPackage _buildEnglishPackage(
    String subcategory,
    String prefix,
    int difficulty,
    DateTime now,
  ) {
    final exercises = <Exercise>[
      // Vocabulário
      Exercise(
        question: 'Vocabulário · Qual é o significado correto da expressão "How are you doing?" em inglês?',
        options: const [
          'Como você está? / Como vai?',
          'O que você está fazendo agora?',
          'De onde você veio?',
          'Quantos anos você tem?',
        ],
        correctIndex: 0,
        explanation: '"How are you doing?" é uma saudação muito comum no dia a dia que significa "Como vai você?" ou "Como você está?".',
        difficulty: 0,
        categoryId: 'languages',
        subcategory: subcategory,
        createdAt: now,
      ),
      Exercise(
        question: 'Vocabulário · Qual das palavras abaixo significa "sucesso" em inglês?',
        options: const [
          'Success',
          'Exit',
          'Custom',
          'Prejudice',
        ],
        correctIndex: 0,
        explanation: '"Success" é sucesso. "Exit" significa saída (falso cognato), "custom" significa costume e "prejudice" preconceito.',
        difficulty: 0,
        categoryId: 'languages',
        subcategory: subcategory,
        createdAt: now,
      ),
      // Gramática
      Exercise(
        question: 'Gramática · Complete com a forma correta do verbo to be: "She ___ studying for the exam right now."',
        options: const [
          'is',
          'are',
          'am',
          'be',
        ],
        correctIndex: 0,
        explanation: 'Para a terceira pessoa do singular (she), a forma correta no presente contínuo é "is": "She is studying".',
        difficulty: 0,
        categoryId: 'languages',
        subcategory: subcategory,
        createdAt: now,
      ),
      Exercise(
        question: 'Gramática · Qual frase utiliza corretamente o Simple Past para o verbo "to go"?',
        options: const [
          'They went to the library yesterday.',
          'They goed to the library yesterday.',
          'They have go to the library yesterday.',
          'They was go to the library yesterday.',
        ],
        correctIndex: 0,
        explanation: 'O passado simples de "go" é irregular: "went". Logo: "They went to the library yesterday".',
        difficulty: 0,
        categoryId: 'languages',
        subcategory: subcategory,
        createdAt: now,
      ),
      // Leitura
      Exercise(
        question: 'Leitura · Read the sentence:\n"Although it was raining heavily, the students decided to walk to the museum instead of taking the bus."\nO que os estudantes decidiram fazer?',
        options: const [
          'Caminhar até o museu apesar da chuva forte',
          'Esperar o ônibus chegar na parada',
          'Voltar para casa por causa da tempestade',
          'Cancelar o passeio ao museu',
        ],
        correctIndex: 0,
        explanation: '"Although it was raining heavily" (embora estivesse chovendo muito), "they decided to walk to the museum" (decidiram caminhar até o museu).',
        difficulty: 0,
        categoryId: 'languages',
        subcategory: subcategory,
        createdAt: now,
      ),
    ];

    final flashcards = <Flashcard>[
      Flashcard(
        question: 'Como se diz "ter sucesso" e "alcançar objetivos" em inglês?',
        answer: 'To succeed (ter sucesso) e to achieve goals (alcançar objetivos).',
        difficulty: 0,
        categoryId: 'languages',
        subcategory: subcategory,
        createdAt: now,
      ),
      Flashcard(
        question: 'Qual é a diferença entre "much" e "many"?',
        answer: '"Much" é usado para substantivos incontáveis (water, time, money); "Many" é usado para contáveis no plural (books, days, cars).',
        difficulty: 0,
        categoryId: 'languages',
        subcategory: subcategory,
        createdAt: now,
      ),
    ];

    final summaries = <Summary>[
      Summary(
        title: '${prefix}Vocabulário e Expressões Essenciais',
        content: '# Vocabulário Essencial em Inglês\n\nGuia prático de vocabulário com cumprimentos, conectivos e verbos de ação frequentes no dia a dia profissional e acadêmico.',
        createdAt: now,
      ),
      Summary(
        title: '${prefix}Gramática Fundamental: Tempos Verbais e Estruturas',
        content: '# Gramática Fundamental do Inglês\n\nExplicações passo a passo sobre Simple Present, Present Continuous, Simple Past e uso de modais (can, could, should, must).',
        createdAt: now,
      ),
      Summary(
        title: '${prefix}Textos de Leitura e Diálogos Cotidianos',
        content: '# Textos e Leitura em Inglês\n\nDiálogos práticos em situações reais: viagens, ambiente de trabalho, restaurantes e apresentações pessoais acompanhadas de vocabulário comentado.',
        createdAt: now,
      ),
    ];

    return LanguageStudyPackage(
      exercises: exercises,
      flashcards: flashcards,
      summaries: summaries,
    );
  }

  static LanguageStudyPackage _buildSpanishPackage(
    String subcategory,
    String prefix,
    int difficulty,
    DateTime now,
  ) {
    final exercises = <Exercise>[
      Exercise(
        question: 'Vocabulário · O que significa o falso cognato "embarazada" em espanhol?',
        options: const [
          'Grávida',
          'Envergonhada',
          'Confusa',
          'Apressada',
        ],
        correctIndex: 0,
        explanation: 'Em espanhol, "embarazada" significa "grávida". Para dizer "envergonhado(a)", usa-se "avergonzado(a)".',
        difficulty: 0,
        categoryId: 'languages',
        subcategory: subcategory,
        createdAt: now,
      ),
      Exercise(
        question: 'Gramática · Qual é a conjugação correta do verbo "ser" para o pronome "nosotros" no presente?',
        options: const [
          'somos',
          'estamos',
          'sois',
          'son',
        ],
        correctIndex: 0,
        explanation: 'A conjugação do verbo ser no presente é: yo soy, tú eres, él/ella es, nosotros somos, vosotros sois, ellos son.',
        difficulty: 0,
        categoryId: 'languages',
        subcategory: subcategory,
        createdAt: now,
      ),
      Exercise(
        question: 'Leitura · Leia a frase:\n"El desayuno es la comida más importante del día para tener energía."\nQual refeição é mencionada como a mais importante?',
        options: const [
          'O café da manhã',
          'O almoço',
          'O jantar',
          'O lanche da tarde',
        ],
        correctIndex: 0,
        explanation: '"El desayuno" significa "o café da manhã" em espanhol. "Almuerzo" é almoço e "cena" é jantar.',
        difficulty: 0,
        categoryId: 'languages',
        subcategory: subcategory,
        createdAt: now,
      ),
    ];

    final flashcards = <Flashcard>[
      Flashcard(
        question: 'O que significam "desayuno", "almuerzo" e "cena" em espanhol?',
        answer: 'Desayuno = Café da manhã; Almuerzo = Almoço; Cena = Jantar.',
        difficulty: 0,
        categoryId: 'languages',
        subcategory: subcategory,
        createdAt: now,
      ),
    ];

    final summaries = <Summary>[
      Summary(
        title: '${prefix}Vocabulário e Expressões em Espanhol',
        content: '# Vocabulário em Espanhol\n\nTermos cotidianos, falsos cognatos frequentes (heterosemánticos) e saudações essenciais.',
        createdAt: now,
      ),
      Summary(
        title: '${prefix}Gramática: Verbos Ser e Estar, Pronomes e Artigos',
        content: '# Gramática Fundamental do Espanhol\n\nUso de ser vs estar, artigos el/la/los/las e o artigo neutro "lo".',
        createdAt: now,
      ),
    ];

    return LanguageStudyPackage(
      exercises: exercises,
      flashcards: flashcards,
      summaries: summaries,
    );
  }

  static LanguageStudyPackage _buildFrenchPackage(
    String subcategory,
    String prefix,
    int difficulty,
    DateTime now,
  ) {
    final exercises = <Exercise>[
      Exercise(
        question: 'Vocabulário · Como se diz "muito obrigado" e "por favor" em francês?',
        options: const [
          'Merci beaucoup e s\'il vous plaît',
          'Bonjour e au revoir',
          'Oui e non',
          'Bienvenue e pardon',
        ],
        correctIndex: 0,
        explanation: '"Merci beaucoup" é muito obrigado e "s\'il vous plaît" (ou s\'il te plaît) é por favor.',
        difficulty: 0,
        categoryId: 'languages',
        subcategory: subcategory,
        createdAt: now,
      ),
      Exercise(
        question: 'Gramática · Qual é a forma correta do verbo "être" (ser/estar) para "nous" (nós)?',
        options: const [
          'sommes',
          'suis',
          'es',
          'sont',
        ],
        correctIndex: 0,
        explanation: 'Conjugação de être no presente: je suis, tu es, il/elle est, nous sommes, vous êtes, ils/elles sont.',
        difficulty: 0,
        categoryId: 'languages',
        subcategory: subcategory,
        createdAt: now,
      ),
    ];
    return LanguageStudyPackage(
      exercises: exercises,
      flashcards: [
        Flashcard(
          question: 'Como se conjuga o verbo "avoir" (ter) no presente em francês?',
          answer: 'J\'ai, tu as, il/elle a, nous avons, vous avez, ils/elles ont.',
          difficulty: 0,
          categoryId: 'languages',
          subcategory: subcategory,
          createdAt: now,
        ),
      ],
      summaries: [
        Summary(
          title: '${prefix}Vocabulário e Gramática Essencial em Francês',
          content: '# Língua Francesa para Iniciantes\n\nGuia de pronúncia, verbos auxiliares (être e avoir) e vocabulário cotidiano.',
          createdAt: now,
        ),
      ],
    );
  }

  static LanguageStudyPackage _buildItalianPackage(
    String subcategory,
    String prefix,
    int difficulty,
    DateTime now,
  ) {
    final exercises = <Exercise>[
      Exercise(
        question: 'Vocabulário · O que significa a palavra "prego" no uso cotidiano italiano?',
        options: const [
          'De nada / Por favor / Pois não',
          'Obrigado',
          'Até amanhã',
          'Bom dia',
        ],
        correctIndex: 0,
        explanation: '"Prego" é uma das palavras mais versáteis do italiano: significa "de nada" em resposta a "grazie", "por favor" ao oferecer algo e "pois não".',
        difficulty: 0,
        categoryId: 'languages',
        subcategory: subcategory,
        createdAt: now,
      ),
      Exercise(
        question: 'Gramática · Qual é a conjugação do verbo "essere" (ser/estar) para "noi" (nós)?',
        options: const [
          'siamo',
          'sono',
          'sei',
          'siete',
        ],
        correctIndex: 0,
        explanation: 'Io sono, tu sei, lui/lei è, noi siamo, voi siete, loro sono.',
        difficulty: 0,
        categoryId: 'languages',
        subcategory: subcategory,
        createdAt: now,
      ),
    ];
    return LanguageStudyPackage(
      exercises: exercises,
      flashcards: [
        Flashcard(
          question: 'Como se diz "obrigado" e "muito obrigado" em italiano?',
          answer: 'Grazie / Grazie mille.',
          difficulty: 0,
          categoryId: 'languages',
          subcategory: subcategory,
          createdAt: now,
        ),
      ],
      summaries: [
        Summary(
          title: '${prefix}Vocabulário e Estruturas da Língua Italiana',
          content: '# Italiano Básico\n\nSaudações, números, artigos definidos (il, lo, la, i, gli, le) e diálogos de conversação.',
          createdAt: now,
        ),
      ],
    );
  }

  static LanguageStudyPackage _buildGenericLanguagePackage(
    String language,
    String subcategory,
    String prefix,
    int difficulty,
    DateTime now,
  ) {
    final exercises = <Exercise>[
      Exercise(
        question: 'Vocabulário · Qual é o papel fundamental do vocabulário de alta frequência no aprendizado de $language?',
        options: const [
          'Permitir compreender a maioria das conversas cotidianas com poucas palavras-chave',
          'Eliminar a necessidade de estudar regras gramaticais',
          'Garantir fluência instantânea sem prática de pronúncia',
          'Aprender apenas gírias e expressões regionais',
        ],
        correctIndex: 0,
        explanation: 'Em qualquer idioma, as primeiras 500 a 1000 palavras mais frequentes cobrem a grande maioria das situações reais de comunicação diária.',
        difficulty: 0,
        categoryId: 'languages',
        subcategory: subcategory,
        createdAt: now,
      ),
      Exercise(
        question: 'Gramática · Ao formar frases em $language, qual é a importância da concordância sujeito-verbo?',
        options: const [
          'Garantir clareza e precisão temporal e pessoal na mensagem',
          'Apenas cumprir formalidades poéticas sem impacto no significado',
          'Substituir o uso de substantivos na oração',
          'Mudar o significado das palavras sem alterar o verbo',
        ],
        correctIndex: 0,
        explanation: 'A correta flexão verbal alinhada ao sujeito assegura que quem ouve ou lê identifique claramente quem realiza a ação e em qual tempo (presente, passado, futuro).',
        difficulty: 0,
        categoryId: 'languages',
        subcategory: subcategory,
        createdAt: now,
      ),
      Exercise(
        question: 'Leitura · Ao praticar leitura em $language, qual estratégia é mais eficiente para expandir o vocabulário?',
        options: const [
          'Deduzir significados pelo contexto antes de consultar o dicionário e anotar termos recorrentes',
          'Parar a leitura a cada palavra desconhecida e memorizar listas isoladas',
          'Ler apenas textos traduzidos para o português',
          'Ignorar completamente palavras que não conhece',
        ],
        correctIndex: 0,
        explanation: 'A leitura extensiva com inferência contextual constrói memória semântica duradoura, reforçada pela anotação de termos-chave em flashcards.',
        difficulty: 0,
        categoryId: 'languages',
        subcategory: subcategory,
        createdAt: now,
      ),
    ];

    final flashcards = <Flashcard>[
      Flashcard(
        question: 'Qual é a melhor técnica para reter vocabulário novo em $language?',
        answer: 'Repetição espaçada contextualizada: criar frases reais com a palavra nova em vez de memorizá-la isolada.',
        difficulty: 0,
        categoryId: 'languages',
        subcategory: subcategory,
        createdAt: now,
      ),
    ];

    final summaries = <Summary>[
      Summary(
        title: '${prefix}Vocabulário e Estruturas Essenciais em $language',
        content: '# Guia de Estudo em $language\n\nAborda os fundamentos de vocabulário, estrutura gramatical de orações e prática de leitura para o desenvolvimento da compreensão linguística.',
        createdAt: now,
      ),
    ];

    return LanguageStudyPackage(
      exercises: exercises,
      flashcards: flashcards,
      summaries: summaries,
    );
  }
}
