import '../models/exercise.dart';
import '../models/flashcard.dart';
import '../models/summary.dart';
import '../utils/text_normalization.dart';

class AcademicStudyPackage {
  final List<Exercise> exercises;
  final List<Flashcard> flashcards;
  final List<Summary> summaries;

  const AcademicStudyPackage({
    required this.exercises,
    required this.flashcards,
    required this.summaries,
  });
}

class AcademicStudyGenerator {
  static bool isAcademicOrUnconventionalTopic(String? categoryId, String? subcategory, [String? name]) {
    if (categoryId == 'astrology' ||
        categoryId == 'astrophysics' ||
        categoryId == 'university_stem' ||
        categoryId == 'university_humanities') {
      return true;
    }
    final text = normalizeText('${subcategory ?? ''} ${name ?? ''}');
    const triggers = [
      'matematica', 'calculo', 'algebra', 'geometria', 'trigonometria', 'estatistica',
      'astrologia', 'astral', 'zodiaco', 'hermetismo', 'alquimia', 'taro',
      'astrofisica', 'buraco negro', 'singularidade', 'relatividade geral',
      'cosmologia', 'supernova', 'materia escura', 'onda gravitacional',
      'mecanica quantica', 'fisica quantica', 'teoria dos jogos', 'nash',
      'neurociencia', 'filosofia da mente', 'criptografia', 'redes neurais',
      'compiladores', 'econometria',
    ];
    return triggers.any(text.contains);
  }

  static AcademicStudyPackage generatePackage({
    required String subcategory,
    int difficulty = 1,
    String? categoryId,
    String? labelPrefix,
    String? description,
  }) {
    final norm = normalizeText(subcategory);
    final now = DateTime.now();
    final prefix = labelPrefix ?? '$subcategory — ';

    AcademicStudyPackage pkg;
    if (norm.contains('matemat') || norm.contains('calculo') || norm.contains('algebra') || norm.contains('geometr') || norm.contains('trigono') || norm.contains('estatist')) {
      pkg = _buildMathematicsPackage(subcategory, prefix, difficulty, now, categoryId ?? 'math');
    } else if (norm.contains('astrolog') || norm.contains('zodiac') || norm.contains('astral') || norm.contains('hermet') || norm.contains('alquim')) {
      pkg = _buildAstrologyAndHermeticismPackage(subcategory, prefix, difficulty, now, categoryId ?? 'astrology');
    } else if (norm.contains('buraco') || norm.contains('relativid') || norm.contains('astrofis') || norm.contains('cosmolog') || norm.contains('estelar') || norm.contains('escura') || norm.contains('gravitacion')) {
      pkg = _buildAstrophysicsPackage(subcategory, prefix, difficulty, now, categoryId ?? 'astrophysics');
    } else if (norm.contains('quantica') || norm.contains('schrodinger') || norm.contains('heisenberg')) {
      pkg = _buildQuantumMechanicsPackage(subcategory, prefix, difficulty, now, categoryId ?? 'university_stem');
    } else if (norm.contains('jogo') || norm.contains('nash') || norm.contains('prisioneiro') || norm.contains('estrategia')) {
      pkg = _buildGameTheoryPackage(subcategory, prefix, difficulty, now, categoryId ?? 'university_humanities');
    } else if (norm.contains('neuro') || norm.contains('mente') || norm.contains('consciencia') || norm.contains('cognit')) {
      pkg = _buildNeurosciencePackage(subcategory, prefix, difficulty, now, categoryId ?? 'university_humanities');
    } else if (norm.contains('cripto') || norm.contains('rsa') || norm.contains('ciber') || norm.contains('hash')) {
      pkg = _buildCryptographyPackage(subcategory, prefix, difficulty, now, categoryId ?? 'university_stem');
    } else if (norm.contains('neural') || norm.contains('inteligencia') || norm.contains('ia') || norm.contains('aprendizado')) {
      pkg = _buildAiNeuralNetworksPackage(subcategory, prefix, difficulty, now, categoryId ?? 'university_stem');
    } else {
      pkg = _buildGeneralAdvancedPackage(subcategory, prefix, difficulty, now, categoryId ?? 'university_stem');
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
      return AcademicStudyPackage(
        exercises: pkg.exercises,
        flashcards: pkg.flashcards,
        summaries: enrichedSummaries,
      );
    }
    return pkg;
  }

  // -------------------------------------------------------------
  // 0. MATEMÁTICA: FÓRMULAS E CONCEITOS PASSO A PASSO
  // -------------------------------------------------------------
  static AcademicStudyPackage _buildMathematicsPackage(
    String subcategory,
    String prefix,
    int difficulty,
    DateTime now,
    String categoryId,
  ) {
    final exercises = <Exercise>[
      Exercise(
        question: "Cálculo Diferencial · Dada a função f(x) = 3x⁴ - 5x² + 7x - 2, qual é a sua derivada f'(x)?",
        options: const [
          '12x³ - 10x + 7',
          '12x³ - 5x + 7',
          '7x³ - 10x + 7',
          '12x⁴ - 10x² + 7',
        ],
        correctIndex: 0,
        explanation: "Aplicando a regra da potência d/dx[xⁿ] = n·xⁿ⁻¹ termo a termo: d/dx[3x⁴] = 12x³, d/dx[-5x²] = -10x, d/dx[7x] = 7 e d/dx[-2] = 0. Somando os termos: f'(x) = 12x³ - 10x + 7.",
        difficulty: difficulty,
        categoryId: categoryId,
        subcategory: subcategory,
        createdAt: now,
      ),
      Exercise(
        question: 'Regra da Cadeia · Qual é a derivada da função composta g(x) = (2x + 3)⁴?',
        options: const [
          '8(2x + 3)³',
          '4(2x + 3)³',
          '8(2x + 3)⁴',
          '2(2x + 3)³',
        ],
        correctIndex: 0,
        explanation: "Pela Regra da Cadeia: d/dx[u⁴] = 4u³ · u'. Aqui u = 2x + 3, logo u' = 2. Assim, g'(x) = 4(2x + 3)³ · 2 = 8(2x + 3)³.",
        difficulty: difficulty,
        categoryId: categoryId,
        subcategory: subcategory,
        createdAt: now,
      ),
      Exercise(
        question: 'Cálculo Integral · Calcule o valor da integral definida ∫₀² (3x² + 2x) dx:',
        options: const [
          '12',
          '8',
          '16',
          '10',
        ],
        correctIndex: 0,
        explanation: 'A primitiva de 3x² + 2x é F(x) = x³ + x². Pelo Teorema Fundamental do Cálculo: F(2) - F(0) = (2³ + 2²) - (0) = 8 + 4 = 12.',
        difficulty: difficulty,
        categoryId: categoryId,
        subcategory: subcategory,
        createdAt: now,
      ),
      Exercise(
        question: 'Limites · Qual é o valor do limite lim_{x → 2} (x² - 4) / (x - 2)?',
        options: const [
          '4',
          '0',
          '2',
          'Indeterminado / Não existe',
        ],
        correctIndex: 0,
        explanation: 'A substituição direta resulta em 0/0 (indeterminação). Fatorando o numerador por diferença de quadrados: x² - 4 = (x - 2)(x + 2). Cancelando (x - 2) para x ≠ 2: lim_{x → 2} (x + 2) = 2 + 2 = 4.',
        difficulty: difficulty,
        categoryId: categoryId,
        subcategory: subcategory,
        createdAt: now,
      ),
    ];

    final flashcards = <Flashcard>[
      Flashcard(
        question: "Qual a interpretação geométrica da derivada f'(a)?",
        answer: 'Representa o coeficiente angular (inclinação) da reta tangente ao gráfico da função f no ponto de abscissa x = a.',
        sourceUrl: '',
        categoryId: categoryId,
        subcategory: subcategory,
        createdAt: now,
      ),
      Flashcard(
        question: 'O que estabelece o Teorema Fundamental do Cálculo?',
        answer: "Conecta derivação e integração: se f é contínua em [a, b] e F' = f, então ∫ₐᵇ f(x) dx = F(b) - F(a).",
        sourceUrl: '',
        categoryId: categoryId,
        subcategory: subcategory,
        createdAt: now,
      ),
      Flashcard(
        question: 'Como funciona a Regra da Cadeia para funções compostas?',
        answer: "d/dx[f(g(x))] = f'(g(x)) · g'(x). Deriva-se a função externa mantendo a interna, e multiplica-se pela derivada da função interna.",
        sourceUrl: '',
        categoryId: categoryId,
        subcategory: subcategory,
        createdAt: now,
      ),
    ];

    final summaries = <Summary>[
      Summary(
        title: '${prefix}Como as Fórmulas e Conceitos Matemáticos Funcionam Passo a Passo',
        content: '## 📐 Como as Fórmulas e Conceitos Matemáticos Funcionam Passo a Passo\n\n'
            '### 1. A Definição de Derivada e a Reta Tangente\n'
            'A fórmula fundamental do Cálculo Diferencial é dada por:\n'
            'lim(h → 0) [f(x + h) - f(x)] / h\n\n'
            '• **O que cada variável significa:**\n'
            '  - x: O ponto no domínio onde a taxa de variação está sendo medida.\n'
            '  - h: O acréscimo infinitesimal na variável independente (x).\n'
            '  - f(x + h) - f(x): A variação correspondente na imagem da função.\n'
            '  - [f(x + h) - f(x)] / h: A inclinação da reta secante que cruza dois pontos.\n\n'
            '• **Por que a fórmula funciona:**\n'
            'Ao fazer h tender a zero, a distância entre os dois pontos da secante encolhe até que a reta secante se converte na reta tangente à curva, medindo a velocidade instantânea exata.\n\n'
            '### 2. A Regra da Cadeia Explicada com Exemplo Numérico\n'
            "Fórmula: d/dx[f(g(x))] = f'(g(x)) · g'(x)\n\n"
            '**Exemplo Resolvido Passo a Passo:**\n'
            'Deseja-se derivar y = (3x² + 1)⁴:\n'
            '• **Passo 1 (Identificação):** Função externa f(u) = u⁴ onde a interna é u = g(x) = 3x² + 1.\n'
            "• **Passo 2 (Derivada externa):** f'(u) = 4u³ = 4(3x² + 1)³.\n"
            "• **Passo 3 (Derivada interna):** g'(x) = d/dx[3x² + 1] = 6x.\n"
            "• **Passo 4 (Multiplicação final):** y' = 4(3x² + 1)³ · (6x) = 24x(3x² + 1)³.\n\n"
            '• **Armadilha comum:** O erro mais frequente é esquecer de multiplicar pela derivada da função interna (6x), resultando erroneamente em 4(3x² + 1)³.',
        createdAt: now,
      ),
    ];

    return AcademicStudyPackage(exercises: exercises, flashcards: flashcards, summaries: summaries);
  }

  // -------------------------------------------------------------
  // 1. ASTROLOGIA & HERMETISMO
  // -------------------------------------------------------------
  static AcademicStudyPackage _buildAstrologyAndHermeticismPackage(
    String subcategory,
    String prefix,
    int difficulty,
    DateTime now,
    String categoryId,
  ) {
    final exercises = <Exercise>[
      Exercise(
        question: 'Astrologia e Tradição · Em um Mapa Astral, qual é a definição astronômico-astrológica do "Ascendente"?',
        options: const [
          'O signo que estava surgindo no horizonte oriental no momento exato do nascimento',
          'A constelação em que a Lua se encontrava no zênite do meridiano local',
          'O ponto mais alto que o Sol atinge no céu durante o solstício de verão',
          'A posição angular de Júpiter em relação à Linha do Equador celeste',
        ],
        correctIndex: 0,
        explanation: 'O Signo Ascendente é o grau do zodíaco que se eleva na cúspide da Casa 1 (horizonte leste) no instante exato e nas coordenadas geográficas do nascimento.',
        difficulty: difficulty,
        categoryId: categoryId,
        subcategory: subcategory,
        createdAt: now,
      ),
      Exercise(
        question: 'Hermetismo · Segundo o "Caibalion", o Princípio da Correspondência estabelece que:',
        options: const [
          '"O que está em cima é como o que está embaixo, e o que está embaixo é como o que está em cima"',
          '"Tudo se move, nada descansa; tudo vibra no universo manifestado"',
          '"O Todo é Mente; o Universo é Mental e imaterial na sua essência"',
          '"Toda causa tem seu efeito; todo efeito tem sua causa"',
        ],
        correctIndex: 0,
        explanation: 'O Princípio da Correspondência afirma a harmonia e o paralelismo analógico entre os planos físico, mental e espiritual ("Como acima, assim abaixo").',
        difficulty: difficulty,
        categoryId: categoryId,
        subcategory: subcategory,
        createdAt: now,
      ),
      Exercise(
        question: 'Estrutura Astrológica · As 12 Casas Astrológicas dividem a esfera celeste. A Casa 10 (Meio do Céu / Medium Coeli) representa tradicionalmente:',
        options: const [
          'A carreira, vocação pública, reputação e realização social',
          'O lar ancestral, família e raízes psicológicas profundas',
          'As amizades, grupos coletivos e projetos para o futuro',
          'A saúde diária, rotina de trabalho e hábitos práticos',
        ],
        correctIndex: 0,
        explanation: 'A Casa 10 (cúspide do Meio do Céu) governa a projeção pública, carreira, vocação, status social e objetivos maiores de vida.',
        difficulty: difficulty,
        categoryId: categoryId,
        subcategory: subcategory,
        createdAt: now,
      ),
      Exercise(
        question: 'História e Astronomia · O "Tetrabiblos", tratado fundamental que sistematizou a astrologia geocêntrica no século II d.C., foi escrito por:',
        options: [
          'Cláudio Ptolomeu de Alexandria',
          'Hermes Trismegisto em Tebas',
          'Pitágoras de Samos',
          'Johannes Kepler em Praga',
        ],
        correctIndex: 0,
        explanation: 'Cláudio Ptolomeu compilou e estruturou o conhecimento astronômico no Almagesto e o astrológico no Tetrabiblos, servindo de base clássica por séculos.',
        difficulty: difficulty,
        categoryId: categoryId,
        subcategory: subcategory,
        createdAt: now,
      ),
      Exercise(
        question: 'Filosofia Hermética · No Hermetismo, o Princípio do Ritmo descreve que:',
        options: const [
          'Tudo flui, para fora e para dentro; a oscilação do pêndulo se manifesta em tudo',
          'O gênero está em tudo; tudo tem seus princípios masculino e feminino',
          'Tudo é duplo; tudo tem polos opostos que são idênticos em natureza, mas diferentes em grau',
          'A mente pode transformar matéria densa em ouro através do fogo filosófico',
        ],
        correctIndex: 0,
        explanation: 'O Princípio do Ritmo enuncia a compensação cíclica e a oscilação entre polos opostos que rege marés, épocas, emoções e movimentos cósmicos.',
        difficulty: difficulty,
        categoryId: categoryId,
        subcategory: subcategory,
        createdAt: now,
      ),
    ];

    final flashcards = <Flashcard>[
      Flashcard(
        question: 'O que representa o Sol em um Mapa Astral natal?',
        answer: 'Representa a essência da identidade, vitalidade primária, ego consciente e o propósito central de desenvolvimento pessoal do indivíduo.',
        sourceUrl: '',
        categoryId: categoryId,
        subcategory: subcategory,
        createdAt: now,
      ),
      Flashcard(
        question: 'O que representa a Lua no Mapa Astral?',
        answer: 'Governa as reações emocionais instintivas, as necessidades de segurança psíquica, a memória afetiva e a relação com o inconsciente íntimo.',
        sourceUrl: '',
        categoryId: categoryId,
        subcategory: subcategory,
        createdAt: now,
      ),
      Flashcard(
        question: 'Quais são os 7 Princípios Herméticos registrados no Caibalion?',
        answer: '1. Mentalismo, 2. Correspondência, 3. Vibração, 4. Polaridade, 5. Ritmo, 6. Causa e Efeito, 7. Gênero.',
        sourceUrl: '',
        categoryId: categoryId,
        subcategory: subcategory,
        createdAt: now,
      ),
      Flashcard(
        question: 'Qual a diferença entre signos de Fogo, Terra, Ar e Água?',
        answer: 'Fogo: ímpeto criativo e ação; Terra: praticidade e sustentação material; Ar: intelecto, sociabilidade e abstração; Água: intuição, empatia e profundidade emocional.',
        sourceUrl: '',
        categoryId: categoryId,
        subcategory: subcategory,
        createdAt: now,
      ),
    ];

    final summaries = <Summary>[
      Summary(
        title: '${prefix}Fundamentos do Mapa Astral e Mecânica Celeste',
        content: 'O Mapa Astral é uma projeção bidimensional da esfera celeste geocêntrica no momento e local exatos de um evento ou nascimento.\n\n'
            'A mandala astrológica é dividida em 12 Casas Astrológicas que representam áreas concretas e psicológicas da vida. '
            'Os quatro ângulos fundamentais são o Ascendente (horizonte leste), o Descendente (horizonte oeste), o Fundo do Céu (nadir) e o Meio do Céu (zênite meridional).\n\n'
            'Os corpos celestes (Sol, Lua e planetas) atuam como forças arquetípicas ou funções psíquicas, enquanto os Signos do Zodíaco descrevem a forma ou modalidade pela qual essas energias se expressam.',
        createdAt: now,
      ),
      Summary(
        title: '${prefix}As Leis do Hermetismo e a Filosofia Esotérica',
        content: 'O Hermetismo é uma tradição filosófica e espiritual que remonta ao Egito helenístico e aos textos atribuídos a Hermes Trismegisto (o Três Vezes Grande).\n\n'
            'Sua síntese conceitual clássica fundamenta-se nos Sete Princípios:\n'
            '• Mentalismo: "O Todo é Mente; o Universo é Mental."\n'
            '• Correspondência: A interligação fractal entre macrocosmos e microcosmos.\n'
            '• Vibração: Matéria, energia e espírito diferenciam-se pela taxa vibratória.\n'
            '• Polaridade: Os opostos são os dois extremos da mesma escala contínua.\n'
            '• Ritmo: Fluxos e refluxos periódicos que operam na natureza e na consciência.\n'
            '• Causa e Efeito: Inexistência do acaso — toda ação desencadeia causalidade.\n'
            '• Gênero: Interação geradora contínua entre potências ativas e receptivas.',
        createdAt: now,
      ),
    ];

    return AcademicStudyPackage(exercises: exercises, flashcards: flashcards, summaries: summaries);
  }

  // -------------------------------------------------------------
  // 2. ASTROFÍSICA & COSMOLOGIA
  // -------------------------------------------------------------
  static AcademicStudyPackage _buildAstrophysicsPackage(
    String subcategory,
    String prefix,
    int difficulty,
    DateTime now,
    String categoryId,
  ) {
    final exercises = <Exercise>[
      Exercise(
        question: 'Astrofísica Relativística · O que delimita o "Horizonte de Eventos" de um buraco negro de Schwarzschild?',
        options: const [
          'A fronteira espacial além da qual a velocidade de escape excede a velocidade da luz no vácuo (c)',
          'O disco de acreção brilhante onde gases colidem a temperaturas de milhões de Kelvin',
          'A esfera de fótons onde a luz viaja em órbitas instáveis a 1.5 raio de Schwarzschild',
          'O ponto central de densidade teoricamente infinita onde a relatividade geral clássica falha',
        ],
        correctIndex: 0,
        explanation: 'O horizonte de eventos é a hipersuperfície de não-retorno: nenhum evento causal que ocorra em seu interior pode alcançar observadores externos.',
        difficulty: difficulty,
        categoryId: categoryId,
        subcategory: subcategory,
        createdAt: now,
      ),
      Exercise(
        question: 'Evolução Estelar · Qual é o limite de Chandrasekhar (~1.44 massas solares) na astrofísica estelar?',
        options: const [
          'A massa máxima que uma anã branca suporta através da pressão de degenerescência eletrônica',
          'A massa mínima necessária para que uma protoestrela inicie a fusão de hidrogênio no núcleo',
          'O raio crítico no qual uma estrela supergigante explode como hipernova de colapso de núcleo',
          'A taxa limite na qual um buraco negro supermassivo devora estrelas em galáxias ativas',
        ],
        correctIndex: 0,
        explanation: 'Acima do limite de Chandrasekhar, a pressão de degenerescência dos elétrons não consegue deter a contração gravitacional, levando ao colapso em estrela de nêutrons ou buraco negro.',
        difficulty: difficulty,
        categoryId: categoryId,
        subcategory: subcategory,
        createdAt: now,
      ),
      Exercise(
        question: 'Cosmologia Observacional · A Radiação Cósmica de Fundo em Micro-ondas (CMBR) fornece evidência direta de:',
        options: const [
          'A época da recombinação (~380.000 anos após o Big Bang), quando o universo tornou-se transparente à radiação',
          'A formação imediata das primeiras estrelas de População III logo após a era da inflação',
          'A emissão térmica contínua de buracos negros primordiais evaporando por radiação Hawking',
          'A colisão inicial de duas branas dimensionais que gerou a expansão métrica do espaço',
        ],
        correctIndex: 0,
        explanation: 'A CMBR é o fóton fóssil da recombinação, quando elétrons e prótons formaram átomos neutros de hidrogênio e a luz pôde se propagar livremente pelo cosmo.',
        difficulty: difficulty,
        categoryId: categoryId,
        subcategory: subcategory,
        createdAt: now,
      ),
      Exercise(
        question: 'Astrofísica Gravitacional · Ondas gravitacionais, previstas por Albert Einstein em 1916 e detectadas pelo LIGO em 2015, consistem em:',
        options: const [
          'Flutuações e ondulações periódicas na curvatura do próprio tecido do espaço-tempo que se propagam à velocidade c',
          'Fluxos intensos de partículas subatômicas emitidos por pulsares durante rotação acelerada',
          'Ondas eletromagnéticas de frequência ultra-baixa refletidas pelo meio interestelar magnetizado',
          'Gradientes gravitacionais que alteram a velocidade da luz em campos estelares fracos',
        ],
        correctIndex: 0,
        explanation: 'Ondas gravitacionais são deformações quadripolares métricas no espaço-tempo geradas por sistemas assimétricos de massas relativísticas em aceleração.',
        difficulty: difficulty,
        categoryId: categoryId,
        subcategory: subcategory,
        createdAt: now,
      ),
      Exercise(
        question: 'Cosmologia Moderna · A expansão acelerada do Universo, descoberta em 1998 através de supernovas do Tipo Ia, é atribuída a:',
        options: const [
          'Energia Escura, associada à pressão negativa e à constante cosmológica no modelo Lambda-CDM',
          'Matéria Escura bariônica concentrada em halos galácticos invisíveis',
          'Forças repulsivas causadas pela emissão massiva de neutrinos estéreis primordiais',
          'Anisotropias de rotação métrica originadas na singularidade do Big Crunch',
        ],
        correctIndex: 0,
        explanation: 'A Energia Escura compõe cerca de 68% do balanço energético cósmico atual e possui pressão negativa que atua acelerando a expansão métrica do tecido espacial.',
        difficulty: difficulty,
        categoryId: categoryId,
        subcategory: subcategory,
        createdAt: now,
      ),
    ];

    final flashcards = <Flashcard>[
      Flashcard(
        question: 'O que é o Raio de Schwarzschild?',
        answer: 'É o raio crítico Rs = 2GM/c² ao qual um corpo de massa M deve ser comprimido para que sua gravidade impeça até a luz de escapar.',
        sourceUrl: '',
        categoryId: categoryId,
        subcategory: subcategory,
        createdAt: now,
      ),
      Flashcard(
        question: 'O que é a Radiação Hawking?',
        answer: 'Radiação térmica teorizada por Stephen Hawking emitida por buracos negros devido a efeitos quânticos de criação de pares virtuais próximos ao horizonte de eventos.',
        sourceUrl: '',
        categoryId: categoryId,
        subcategory: subcategory,
        createdAt: now,
      ),
      Flashcard(
        question: 'Qual a evidência das Curvas de Rotação Galáctica para a Matéria Escura?',
        answer: 'Vera Rubin observou que a velocidade orbital das estrelas na borda das galáxias espirais não decai com a distância (permanece constante), exigindo uma massa halo invisível.',
        sourceUrl: '',
        categoryId: categoryId,
        subcategory: subcategory,
        createdAt: now,
      ),
      Flashcard(
        question: 'O que é a Lente Gravitacional?',
        answer: 'Desvio da trajetória da luz proveniente de uma fonte distante ao passar pelo campo gravitacional de um objeto massivo intermediário (galáxia ou aglomerado).',
        sourceUrl: '',
        categoryId: categoryId,
        subcategory: subcategory,
        createdAt: now,
      ),
    ];

    final summaries = <Summary>[
      Summary(
        title: '${prefix}Astrofísica de Objetos Compactos: Buracos Negros e Estrelas de Nêutrons',
        content: 'No final do ciclo de vida estelar, quando o combustível de fusão nuclear no núcleo é esgotado, as estrelas colapsam sob seu próprio campo gravitacional.\n\n'
            '• Anãs Brancas: Sustentadas pela pressão de degenerescência dos elétrons até o limite de 1.4 massas solares.\n'
            '• Estrelas de Nêutrons: Se a massa do núcleo excede o limite de Chandrasekhar, os elétrons fundem-se a prótons formando nêutrons; estabilizadas pela pressão de degenerescência fermiônica.\n'
            '• Buracos Negros: Para massas que excedem o limite de Tolman-Oppenheimer-Volkoff (~2.2 a 3 massas solares), nenhuma força conhecida no modelo padrão impede o colapso catastrófico até uma singularidade de densidade e curvatura extremas.',
        createdAt: now,
      ),
      Summary(
        title: '${prefix}O Modelo Padrão da Cosmologia (Lambda-CDM)',
        content: 'A cosmologia contemporânea baseia-se nas equações de campo de Einstein aplicadas à métrica de Friedmann-Lemaître-Robertson-Walker (FLRW).\n\n'
            'O modelo Lambda-CDM (Cold Dark Matter + Constante Cosmológica) estrutura nosso entendimento do Universo em três componentes fundamentais:\n'
            '1. Matéria Bariônica (~5%): Todos os átomos, estrelas, gás interestelar e planetas visíveis.\n'
            '2. Matéria Escura Fria (~27%): Matéria não luminosa e não relativística detectada apenas por interação gravitacional.\n'
            '3. Energia Escura (~68%): Componente dinâmico que permeia uniformemente o espaço, exercendo pressão negativa e promovendo a aceleração da expansão cósmica.',
        createdAt: now,
      ),
    ];

    return AcademicStudyPackage(exercises: exercises, flashcards: flashcards, summaries: summaries);
  }

  // -------------------------------------------------------------
  // 3. MECÂNICA QUÂNTICA
  // -------------------------------------------------------------
  static AcademicStudyPackage _buildQuantumMechanicsPackage(
    String subcategory,
    String prefix,
    int difficulty,
    DateTime now,
    String categoryId,
  ) {
    final exercises = <Exercise>[
      Exercise(
        question: 'Mecânica Quântica · O Princípio da Incerteza de Heisenberg estabelece uma restrição fundamental entre:',
        options: const [
          'A posição e o momento linear de uma partícula quântica (Δx · Δp ≥ ℏ/2)',
          'A carga elétrica e a massa de repouso do pósitron no vácuo quântico',
          'A velocidade de rotação do spin e a frequência do fóton emitido',
          'O número quântico principal e a temperatura termodinâmica do sistema',
        ],
        correctIndex: 0,
        explanation: 'Devido à natureza ondulatória e aos comutadores não-nulos dos operadores hermitianos ([x, p] = iℏ), é impossível medir simultaneamente posição e momento com precisão infinita.',
        difficulty: difficulty,
        categoryId: categoryId,
        subcategory: subcategory,
        createdAt: now,
      ),
      Exercise(
        question: 'Postulados Quânticos · De acordo com a interpretação de Born, o módulo ao quadrado da função de onda |Ψ(x,t)|² representa:',
        options: const [
          'A densidade de probabilidade de encontrar a partícula na coordenada x no instante t',
          'A densidade exata de massa contínua distribuída no espaço pelo elétron',
          'A energia potencial eletrostática armazenada na nuvem eletrônica',
          'A aceleração escalar do pacote de ondas ao interagir com o potencial de poço',
        ],
        correctIndex: 0,
        explanation: 'Max Born estabeleceu que |Ψ|² dV fornece a probabilidade infinitesimal de detectar a partícula no volume espacial dV.',
        difficulty: difficulty,
        categoryId: categoryId,
        subcategory: subcategory,
        createdAt: now,
      ),
      Exercise(
        question: 'Fenômenos Quânticos · O Emaranhamento Quântico (Quantum Entanglement), violador do realismo local segundo o Teorema de Bell, caracteriza-se por:',
        options: const [
          'Estados quânticos compostos indivisíveis cuja correlação persiste instantaneamente a qualquer distância espacial',
          'Partículas que trocam sinais eletromagnéticos à velocidade superior à luz no vácuo',
          'A aniquilação mútua de férmions que ocupam o mesmo estado com spin paralelo',
          'A dissipação de energia térmica que ocorre durante o tunelamento por barreiras',
        ],
        correctIndex: 0,
        explanation: 'No emaranhamento, o estado do sistema composto não pode ser fatorado em estados individuais. Medir uma partícula determina instantaneamente o estado da outra.',
        difficulty: difficulty,
        categoryId: categoryId,
        subcategory: subcategory,
        createdAt: now,
      ),
      Exercise(
        question: 'Física Ondulatória · A hipótese de Louis de Broglie (1924) propôs que qualquer partícula material possui comprimento de onda dado por:',
        options: const [
          'λ = h / p (constante de Planck dividida pelo momento linear)',
          'λ = c / ν (velocidade da luz dividida pela amplitude angular)',
          'λ = E / mc² (energia total dividida pelo repouso relativístico)',
          'λ = ℏ · ω (constante reduzida multiplicada pela frequência)',
        ],
        correctIndex: 0,
        explanation: 'De Broglie unificou a dualidade onda-partícula estendendo o comportamento ondulatório dos fótons para a matéria: λ = h/p.',
        difficulty: difficulty,
        categoryId: categoryId,
        subcategory: subcategory,
        createdAt: now,
      ),
      Exercise(
        question: 'Estatística Quântica · O Princípio de Exclusão de Pauli dita que dois férmions idênticos:',
        options: const [
          'Não podem ocupar simultaneamente o mesmo estado quântico no mesmo sistema',
          'Não podem possuir momento angular de spin fracionário no vácuo',
          'Devem se atrair mutuamente sob qualquer gradiente de campo magnético',
          'Colapsam obrigatoriamente em um condensado de Bose-Einstein em baixas temperaturas',
        ],
        correctIndex: 0,
        explanation: 'Férmions (partículas de spin semi-inteiro como elétrons) possuem funções de onda antissimétricas sob permuta, impedindo que compartilhem o mesmo conjunto de números quânticos.',
        difficulty: difficulty,
        categoryId: categoryId,
        subcategory: subcategory,
        createdAt: now,
      ),
    ];

    final flashcards = <Flashcard>[
      Flashcard(
        question: 'O que é Tunelamento Quântico?',
        answer: 'Fenômeno no qual uma partícula com energia E atravessa uma barreira de potencial de altura V > E, devido à cauda exponencial não-nula de sua função de onda.',
        sourceUrl: '',
        categoryId: categoryId,
        subcategory: subcategory,
        createdAt: now,
      ),
      Flashcard(
        question: 'O que é a Equação de Schrödinger dependente do tempo?',
        answer: 'iℏ ∂Ψ/∂t = ĤΨ, onde Ĥ é o operador Hamiltoniano que representa a energia total do sistema quântico.',
        sourceUrl: '',
        categoryId: categoryId,
        subcategory: subcategory,
        createdAt: now,
      ),
      Flashcard(
        question: 'Qual a diferença entre Férmions e Bósons?',
        answer: 'Férmions têm spin semi-inteiro (1/2, 3/2) e obedecem à exclusão de Pauli; Bósons têm spin inteiro (0, 1, 2) e podem ocupar em massa o mesmo estado fundamental.',
        sourceUrl: '',
        categoryId: categoryId,
        subcategory: subcategory,
        createdAt: now,
      ),
    ];

    final summaries = <Summary>[
      Summary(
        title: '${prefix}Postulados Fundamentais da Mecânica Quântica',
        content: 'A Mecânica Quântica descreve a física na escala atômica e subatômica através de operadores lineares atuando em um Espaço de Hilbert complexo.\n\n'
            '1. Estado Quântico: O estado físico de um sistema isolado é representado por um vetor ket |Ψ⟩ normalizado.\n'
            '2. Observáveis e Operadores: Toda grandeza física mensurável é representada por um operador hermitiano cujos autovalores são os únicos resultados experimentais possíveis.\n'
            '3. Postulado de Medição e Colapso: Ao efetuar uma medida de um observável Â, o estado |Ψ⟩ colapsa em um dos autovetores |a_n⟩ com probabilidade proporcional ao quadrado do produto interno |⟨a_n|Ψ⟩|².\n'
            '4. Evolução Temporal: A evolução temporal unitária e determinística entre medições é governada pela Equação de Schrödinger.',
        createdAt: now,
      ),
    ];

    return AcademicStudyPackage(exercises: exercises, flashcards: flashcards, summaries: summaries);
  }

  // -------------------------------------------------------------
  // 4. TEORIA DOS JOGOS & ESTRATÉGIA
  // -------------------------------------------------------------
  static AcademicStudyPackage _buildGameTheoryPackage(
    String subcategory,
    String prefix,
    int difficulty,
    DateTime now,
    String categoryId,
  ) {
    final exercises = <Exercise>[
      Exercise(
        question: 'Teoria dos Jogos · Em um jogo estratégico na forma normal, o "Equilíbrio de Nash" define-se como uma situação onde:',
        options: const [
          'Nenhum jogador possui incentivo unilateral para mudar sua estratégia, mantidas fixas as escolhas dos demais',
          'Todos os jogadores recebem exatamente o mesmo payoff financeiro ao final da rodada',
          'A estratégia escolhida maximiza a soma de bem-estar social (ótimo de Pareto coletivo)',
          'Um jogador elimina compulsoriamente os competidores com lances aleatórios contínuos',
        ],
        correctIndex: 0,
        explanation: 'No Equilíbrio de Nash, a estratégia de cada jogador é uma melhor resposta (best response) às estratégias escolhidas pelos oponentes.',
        difficulty: difficulty,
        categoryId: categoryId,
        subcategory: subcategory,
        createdAt: now,
      ),
      Exercise(
        question: 'Microeconomia Aplicada · No clássico "Dilema do Prisioneiro", o equilíbrio de Nash é paradoxal porque:',
        options: const [
          'A estratégia estritamente dominante de ambos (confessar) conduz a um resultado estritamente pior do que a cooperação mútua',
          'Não existe nenhum equilíbrio em estratégias puras nem mistas no jogo',
          'O juiz pune com pena perpétua apenas o jogador que optar por cooperar',
          'Ambos os prisioneiros conseguem escapar da prisão sem cumprir pena alguma',
        ],
        correctIndex: 0,
        explanation: 'O Dilema do Prisioneiro ilustra como a racionalidade individual estrita pode gerar um resultado subótimo de Pareto para o coletivo.',
        difficulty: difficulty,
        categoryId: categoryId,
        subcategory: subcategory,
        createdAt: now,
      ),
      Exercise(
        question: 'Jogos de Soma Zero · De acordo com o Teorema Minimax de John von Neumann:',
        options: const [
          'Em qualquer jogo finito de dois jogadores de soma zero, existe um valor de equilíbrio ótimo em estratégias mistas onde max-min = min-max',
          'Os dois participantes obtêm payoff estritamente nulo independentemente das jogadas',
          'A melhor estratégia sempre consiste em escolher a opção de menor risco absoluto',
          'Jogos dinâmicos sequenciais não podem ser resolvidos por indução retroativa',
        ],
        correctIndex: 0,
        explanation: 'Von Neumann provou que em jogos de soma zero a minimização do prejuízo máximo coincide com a maximização do ganho mínimo.',
        difficulty: difficulty,
        categoryId: categoryId,
        subcategory: subcategory,
        createdAt: now,
      ),
    ];

    final flashcards = <Flashcard>[
      Flashcard(
        question: 'O que é uma Estratégia Estritamente Dominante?',
        answer: 'É aquela que rende ao jogador um payoff estritamente superior ao de qualquer outra alternativa, independentemente da escolha feita pelos adversários.',
        sourceUrl: '',
        categoryId: categoryId,
        subcategory: subcategory,
        createdAt: now,
      ),
      Flashcard(
        question: 'O que é a Indução Retroativa (Backward Induction)?',
        answer: 'Método para resolver jogos dinâmicos em árvore extensiva, iniciando pelos nós terminais e retrocedendo até a primeira decisão.',
        sourceUrl: '',
        categoryId: categoryId,
        subcategory: subcategory,
        createdAt: now,
      ),
    ];

    final summaries = <Summary>[
      Summary(
        title: '${prefix}Introdução à Teoria dos Jogos e Equilíbrio Estratégico',
        content: 'A Teoria dos Jogos é o ramo da matemática e da economia que estuda interações estratégicas entre agentes racionais interdependentes.\n\n'
            'Componentes essenciais de um jogo:\n'
            '• Jogadores: Agentes decisores.\n'
            '• Ações e Estratégias: Planos de ação contingentes completos.\n'
            '• Payoffs: Recompensas ou utilidades auferidas em função da combinação de escolhas de todos.\n\n'
            'Aplicações modernas estendem-se desde leilões de telecomunicações do 5G, negociações geopolíticas, dinâmica evolutiva na biologia até aprendizado por reforço multiagente em IA.',
        createdAt: now,
      ),
    ];

    return AcademicStudyPackage(exercises: exercises, flashcards: flashcards, summaries: summaries);
  }

  // -------------------------------------------------------------
  // 5. NEUROCIÊNCIA & FILOSOFIA DA MENTE
  // -------------------------------------------------------------
  static AcademicStudyPackage _buildNeurosciencePackage(
    String subcategory,
    String prefix,
    int difficulty,
    DateTime now,
    String categoryId,
  ) {
    final exercises = <Exercise>[
      Exercise(
        question: 'Neurociência Celular · A Potenciação de Longa Duração (LTP - Long-Term Potentiation) é amplamente considerada a base neurobiológica de:',
        options: const [
          'Consolidação da memória e plasticidade sináptica dependente de receptores NMDA',
          'Interrupção imediata de potenciais de ação nas células da glia oligodendrócitos',
          'Degeneração programada das bainhas de mielina durante o sono de ondas lentas',
          'Bloqueio do influxo de íons cálcio nos canais voltagem-dependentes axônicos',
        ],
        correctIndex: 0,
        explanation: 'A LTP fortalece a transmissão sináptica após estimulação repetida de alta frequência através do influxo de Ca²⁺ mediado por receptores NMDA e ancoragem de receptores AMPA.',
        difficulty: difficulty,
        categoryId: categoryId,
        subcategory: subcategory,
        createdAt: now,
      ),
      Exercise(
        question: 'Filosofia da Mente · O "Problema Difícil da Consciência" (Hard Problem of Consciousness), formulado por David Chalmers, indaga:',
        options: const [
          'Por que e como processos neuroquímicos e computacionais no cérebro dão origem a experiências subjetivas qualitativas (qualia)',
          'Como o cérebro processa o reconhecimento visual de padrões em menos de 200 milissegundos',
          'Qual algoritmo neural codifica a linguagem verbal no hemisfério dominante esquerdo',
          'Como restaurar memórias episódicas após lesões no córtex entorrinal bilateral',
        ],
        correctIndex: 0,
        explanation: 'Enquanto os problemas "fáceis" tratam de funções mecânicas e comportamentais do cérebro, o problema difícil busca entender por que existe uma experiência sentida em primeira pessoa.',
        difficulty: difficulty,
        categoryId: categoryId,
        subcategory: subcategory,
        createdAt: now,
      ),
    ];

    final flashcards = <Flashcard>[
      Flashcard(
        question: 'O que são Qualia na filosofia da mente?',
        answer: 'As qualidades subjetivas e fenomenais da experiência consciente (ex: o rubor do vermelho, o sabor amargo do café, a dor de uma picada).',
        sourceUrl: '',
        categoryId: categoryId,
        subcategory: subcategory,
        createdAt: now,
      ),
      Flashcard(
        question: 'Qual a função do Córtex Pré-Frontal Dorsolateral (DLPFC)?',
        answer: 'Regula o controle executivo consciente, memória de trabalho, raciocínio abstrato e inibição de respostas impulsivas.',
        sourceUrl: '',
        categoryId: categoryId,
        subcategory: subcategory,
        createdAt: now,
      ),
    ];

    final summaries = <Summary>[
      Summary(
        title: '${prefix}Neurociência Cognitiva e Arquitetura Cerebral',
        content: 'O cérebro humano contém aproximadamente 86 bilhões de neurônios interconectados por trilhões de sinapses.\n\n'
            'A neurociência contemporânea investiga a emergência de cognição de alta ordem a partir de redes neuronais oscilatórias.\n'
            'Estruturas fundamentais:\n'
            '• Hipocampo: Conversão e consolidação de memória explícita episódica e navegação espacial.\n'
            '• Amígdala basolateral: Processamento de saliência emocional e condicionamento ao medo.\n'
            '• Córtex Cingulado Anterior: Monitoramento de conflito cognitivo e detecção de erros.\n'
            '• Default Mode Network (DMN): Rede ativada em repouso envolvida em autorreflexão, projeção temporal e mentalização.',
        createdAt: now,
      ),
    ];

    return AcademicStudyPackage(exercises: exercises, flashcards: flashcards, summaries: summaries);
  }

  // -------------------------------------------------------------
  // 6. CRIPTOGRAFIA & CIBERSEGURANÇA
  // -------------------------------------------------------------
  static AcademicStudyPackage _buildCryptographyPackage(
    String subcategory,
    String prefix,
    int difficulty,
    DateTime now,
    String categoryId,
  ) {
    final exercises = <Exercise>[
      Exercise(
        question: 'Criptografia Assimétrica · O algoritmo RSA fundamenta sua segurança matemática na dificuldade computacional de:',
        options: const [
          'Fatorar números inteiros gigantescos em produto de dois números primos grandes',
          'Calcular a raiz cúbica exata de números irracionais periódicos',
          'Inverter permutações matriciais ortogonais em tempo polinomial',
          'Encontrar o menor caminho em grafos cíclicos ponderados não-direcionados',
        ],
        correctIndex: 0,
        explanation: 'Enquanto multiplicar dois números primos grandes (p e q) é trivial, fatorar o produto N = p · q é computacionalmente intratável para chaves modernas (2048+ bits) em computadores clássicos.',
        difficulty: difficulty,
        categoryId: categoryId,
        subcategory: subcategory,
        createdAt: now,
      ),
      Exercise(
        question: 'Funções Hash Criptográficas · A propriedade de "Resistência a Colisões" (Collision Resistance) garante que:',
        options: const [
          'Seja computacionalmente inviável encontrar duas entradas distintas x ≠ y tais que Hash(x) = Hash(y)',
          'A saída da função hash tenha comprimento variável e idêntico ao tamanho do texto original',
          'Seja possível descriptografar o hash original executando a operação matemática inversa',
          'A função gere resultados estritamente previsíveis para permitir auditoria rápida',
        ],
        correctIndex: 0,
        explanation: 'Funções como SHA-256 projetam um número infinito de mensagens em saídas de tamanho fixo. Resistência a colisões assegura que colisões não possam ser forjadas intencionalmente.',
        difficulty: difficulty,
        categoryId: categoryId,
        subcategory: subcategory,
        createdAt: now,
      ),
    ];

    final flashcards = <Flashcard>[
      Flashcard(
        question: 'O que é o Princípio de Kerckhoffs?',
        answer: 'A segurança de um sistema criptográfico deve depender exclusivamente do sigilo da chave secreta, e não do segredo do algoritmo.',
        sourceUrl: '',
        categoryId: categoryId,
        subcategory: subcategory,
        createdAt: now,
      ),
      Flashcard(
        question: 'O que é a Troca de Chaves Diffie-Hellman?',
        answer: 'Protocolo que permite a duas partes estabelecerem uma chave secreta compartilhada através de um canal público inseguro, sem transmitirem a chave em si.',
        sourceUrl: '',
        categoryId: categoryId,
        subcategory: subcategory,
        createdAt: now,
      ),
    ];

    final summaries = <Summary>[
      Summary(
        title: '${prefix}Fundamentos da Criptografia Moderna',
        content: 'A criptografia é o pilar da confidencialidade, integridade, autenticidade e não-repúdio na era digital.\n\n'
            'Divide-se fundamentalmente em:\n'
            '1. Criptografia Simétrica (AES, ChaCha20): Mesma chave para cifrar e decifrar; altíssimo desempenho de processamento.\n'
            '2. Criptografia Assimétrica (RSA, ECC - Curvas Elípticas): Par de chaves pública e privada; resolve o problema de distribuição de chaves e possibilita assinaturas digitais.',
        createdAt: now,
      ),
    ];

    return AcademicStudyPackage(exercises: exercises, flashcards: flashcards, summaries: summaries);
  }

  // -------------------------------------------------------------
  // 7. INTELIGÊNCIA ARTIFICIAL & REDES NEURAIS
  // -------------------------------------------------------------
  static AcademicStudyPackage _buildAiNeuralNetworksPackage(
    String subcategory,
    String prefix,
    int difficulty,
    DateTime now,
    String categoryId,
  ) {
    final exercises = <Exercise>[
      Exercise(
        question: 'Redes Neurais Profundas · O algoritmo de Backpropagation aplica fundamentalmente qual conceito do Cálculo Diferencial?',
        options: const [
          'A Regra da Cadeia para calcular recursivamente o gradiente da função de perda em relação a cada peso',
          'A Integral de Linha para calcular o fluxo vetorial das ativações nos tensores',
          'O Teorema de Green para transformar derivadas parciais em séries de Fourier',
          'O Método de Newton-Raphson para aproximar raízes de equações polinomiais de grau superior',
        ],
        correctIndex: 0,
        explanation: 'O Backpropagation propaga o erro da camada de saída de volta para as camadas anteriores aplicando a Regra da Cadeia às derivadas parciais da perda em relação aos pesos sinápticos.',
        difficulty: difficulty,
        categoryId: categoryId,
        subcategory: subcategory,
        createdAt: now,
      ),
      Exercise(
        question: 'Modelos de Linguagem e Transformers · O mecanismo de "Self-Attention" (Autoatenção) em Transformers permite:',
        options: const [
          'Pesar a relevância relativa de cada token na sequência em relação a todos os outros tokens simultaneamente',
          'Processar textos estritamente palavra por palavra de maneira sequencial como em RNNs antigas',
          'Eliminar permanentemente a necessidade de tensores de pesos nas camadas intermediárias',
          'Compactar o vocabulário em uma única matriz escalar estática',
        ],
        correctIndex: 0,
        explanation: 'A autoatenção calcula pontuações de compatibilidade entre vetores Query, Key e Value: Attention(Q, K, V) = softmax(QK^T / √d_k) · V, capturando dependências de longo alcance em paralelo.',
        difficulty: difficulty,
        categoryId: categoryId,
        subcategory: subcategory,
        createdAt: now,
      ),
    ];

    final flashcards = <Flashcard>[
      Flashcard(
        question: 'O que é Overfitting em Machine Learning?',
        answer: 'Quando o modelo decora o ruído e particularidades dos dados de treino, perdendo a capacidade de generalizar bem para novos dados de teste.',
        sourceUrl: '',
        categoryId: categoryId,
        subcategory: subcategory,
        createdAt: now,
      ),
      Flashcard(
        question: 'Qual a finalidade da função Softmax na camada final?',
        answer: 'Transforma um vetor de números reais não-normalizados (logits) em uma distribuição de probabilidades com valores entre 0 e 1 cuja soma é exatamente 1.',
        sourceUrl: '',
        categoryId: categoryId,
        subcategory: subcategory,
        createdAt: now,
      ),
    ];

    final summaries = <Summary>[
      Summary(
        title: '${prefix}Arquitetura de Redes Neurais e Aprendizado Profundo',
        content: 'O Deep Learning revolucionou o processamento de visão computacional, áudio e linguagem natural.\n\n'
            'Estrutura essencial:\n'
            '• Neurônio Artificial (Perceptron): Realiza combinação linear (w · x + b) seguida de uma função de ativação não-linear (ReLU, GeLU, Sigmoid).\n'
            '• Função de Perda (Loss Function): Quantifica a discrepância entre a previsão do modelo e o rótulo verdadeiro (ex: Cross-Entropy, MSE).\n'
            '• Otimizadores: Algoritmos baseados em Gradiente Descendente (AdamW, SGD com Momentum) que atualizam os parâmetros para minimizar a perda.',
        createdAt: now,
      ),
    ];

    return AcademicStudyPackage(exercises: exercises, flashcards: flashcards, summaries: summaries);
  }

  // -------------------------------------------------------------
  // 8. PACOTE GERAL AVANÇADO
  // -------------------------------------------------------------
  static AcademicStudyPackage _buildGeneralAdvancedPackage(
    String subcategory,
    String prefix,
    int difficulty,
    DateTime now,
    String categoryId,
  ) {
    final exercises = <Exercise>[
      Exercise(
        question: '$subcategory · Ao analisar criticamente os conceitos avançados de $subcategory, qual abordagem metodológica é primordial?',
        options: [
          'Fundamentar hipóteses em evidências empíricas reproduzíveis e consistência lógica formal',
          'Descartar dados analíticos em favor de impressões intuitivas desprovidas de verificação',
          'Aceitar argumentos de autoridade histórica sem testes comparativos ou revisão por pares',
          'Adotar apenas modelos lineares simplificados desconsiderando variáveis dinâmicas',
        ],
        correctIndex: 0,
        explanation: 'A pesquisa e o estudo acadêmico rigoroso de $subcategory exigem fundamentação conceitual sólida, modelagem precisa e validação consistente.',
        difficulty: difficulty,
        categoryId: categoryId,
        subcategory: subcategory,
        createdAt: now,
      ),
    ];

    final flashcards = <Flashcard>[
      Flashcard(
        question: 'Qual o objetivo principal do aprofundamento em $subcategory?',
        answer: 'Compreender os princípios estruturantes, modelos teóricos contemporâneos e aplicações práticas avançadas da disciplina.',
        sourceUrl: '',
        categoryId: categoryId,
        subcategory: subcategory,
        createdAt: now,
      ),
    ];

    final summaries = <Summary>[
      Summary(
        title: '${prefix}Visão Geral e Fundamentos Teóricos',
        content: 'Este plano de estudo aprofunda os principais eixos conceituais de $subcategory.\n\n'
            'O domínio desta área capacita a resolução de problemas complexos, estimula o pensamento crítico analítico e fornece instrumentos teóricos fundamentados para o avanço acadêmico e profissional.',
        createdAt: now,
      ),
    ];

    return AcademicStudyPackage(exercises: exercises, flashcards: flashcards, summaries: summaries);
  }
}
