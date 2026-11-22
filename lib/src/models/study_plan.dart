import '../utils/text_normalization.dart';
import 'category.dart';

/// Selection and a small curriculum used to find sources, rather than searching
/// for a flow's arbitrary display name or a difficulty label in an encyclopedia.
class StudyPlan {
  final String? categoryId;
  final String subcategory;
  final String? level;
  final String focus;
  final String description;
  const StudyPlan({
    this.categoryId,
    required this.subcategory,
    this.level,
    this.focus = '',
    this.description = '',
  });

  static const languageLevels = [
    'A1 — Iniciante',
    'A2 — Básico',
    'B1 — Intermediário',
    'B2 — Intermediário avançado',
    'C1 — Avançado',
    'C2 — Proficiente',
  ];
  static const generalLevels = ['Iniciante', 'Intermediário', 'Avançado'];
  static List<String> levelsFor(String? categoryId) => categoryId == 'languages'
      ? languageLevels
      : [
              'math',
              'science',
              'technology',
              'arts',
              'business',
            ].contains(categoryId) ||
            (categoryId?.startsWith('custom_') ?? false) ||
            [
              'engineering',
              'computing',
              'education',
              'design',
              'sports',
              'practical',
              'career',
              'agriculture',
              'astrology',
              'astrophysics',
              'university_stem',
              'university_humanities',
            ].contains(categoryId)
      ? generalLevels
      : [];

  int get difficulty {
    if (level == null) return 0;
    if (level!.startsWith('C') || level == 'Avançado') return 2;
    if (level!.startsWith('B') || level == 'Intermediário') return 1;
    return 0;
  }

  String get label => [
    subcategory,
    if (level != null) level!,
    if (focus.trim().isNotEmpty) focus.trim(),
  ].join(' · ');
  String get videoQuery =>
      '$subcategory ${level ?? ''} ${focus.trim()} aula'.trim();

  /// Specific subtopic phrases that strictly belong to a given subcategory
  /// (normalized without accents). Used both to expand online searches when a
  /// portal organizes pages by subtopic and to verify strict subcategory match.
  static const Map<String, List<String>> subcategorySubtopics = {
    'matematica discreta': [
      'matematica discreta',
      'teoria dos grafos',
      'analise combinatoria',
      'teoria dos conjuntos',
      'logica proposicional',
      'inducao matematica',
      'aritmetica modular',
      'relacao de recorrencia',
      'algebra booleana',
    ],
    'matematica financeira': [
      'matematica financeira',
      'juros simples',
      'juros compostos',
      'porcentagem',
      'desconto simples',
      'amortizacao',
      'taxa de juros',
    ],
    'calculo': [
      'calculo diferencial',
      'calculo integral',
      'derivada',
      'derivadas',
      'integral definida',
      'integral indefinida',
      'limite de uma funcao',
      'teorema fundamental do calculo',
      'equacoes diferenciais',
    ],
    'algebra': [
      'expressao algebrica',
      'equacao do 1 grau',
      'equacao do 2 grau',
      'equacao quadratica',
      'sistema de equacoes',
      'polinomios',
      'matrizes e determinantes',
      'algebra linear',
    ],
    'geometria': [
      'geometria plana',
      'geometria espacial',
      'geometria analitica',
      'teorema de pitagoras',
      'area de figuras planas',
      'poligonos',
      'poliedros',
    ],
    'estatistica': [
      'estatistica descritiva',
      'media moda e mediana',
      'desvio padrao',
      'variancia',
      'probabilidade e estatistica',
      'distribuicao normal',
    ],
    'trigonometria': [
      'trigonometria',
      'seno cosseno e tangente',
      'ciclo trigonometrico',
      'funcoes trigonometricas',
      'lei dos senos',
      'lei dos cossenos',
    ],
    'logica': [
      'logica matematica',
      'logica proposicional',
      'tabela verdade',
      'silogismo',
      'conectivos logicos',
      'raciocinio logico',
    ],
    'astrologia e mapa astral': [
      'astrologia',
      'mapa astral',
      'ascendente',
      'casas astrologicas',
      'signos do zodiaco',
      'planetas na astrologia',
      'horoscopo',
      'aspectos astrologicos',
    ],
    'signos do zodiaco e elementos': [
      'signos do zodiaco',
      'elementos astrologicos',
      'fogo terra ar agua',
      'astrologia',
      'constelacoes zodiacais',
    ],
    'hermetismo e leis universais': [
      'hermetismo',
      'caibalion',
      'principios hermeticos',
      'hermes trismegisto',
      'mentalismo correspondencia',
      'filosofia esoterica',
    ],
    'buracos negros e singularidades': [
      'buracos negros',
      'buraco negro',
      'singularidade gravitacional',
      'horizonte de eventos',
      'radiacao hawking',
      'relatividade geral',
      'massa estelar',
    ],
    'relatividade geral e espaco-tempo': [
      'relatividade geral',
      'espaco-tempo',
      'albert einstein',
      'curvatura do espaco',
      'dilatacao temporal',
      'ondas gravitacionais',
      'geodesicas',
    ],
    'evolucao estelar e supernovas': [
      'evolucao estelar',
      'supernova',
      'supernovas',
      'ana branca',
      'estrela de neutrons',
      'limite de chandrasekhar',
      'fusao nuclear estelar',
    ],
    'cosmologia e o big bang': [
      'cosmologia',
      'big bang',
      'expansao do universo',
      'radiacao cosmica de fundo',
      'lei de hubble',
      'materia escura',
      'energia escura',
    ],
    'mecanica quantica': [
      'mecanica quantica',
      'fisica quantica',
      'dualidade onda particula',
      'principio da incerteza',
      'heisenberg',
      'equacao de schrodinger',
      'funcao de onda',
      'emaranhamento quantico',
      'tunelamento quantico',
    ],
    'teoria dos jogos e estrategia': [
      'teoria dos jogos',
      'equilibrio de nash',
      'dilema do prisioneiro',
      'jogos de soma zero',
      'estrategias dominantes',
      'inducao retroativa',
      'microeconomia',
    ],
    'neurociencia cognitiva e filosofia da mente': [
      'neurociencia',
      'neurociencia cognitiva',
      'sinapses',
      'plasticidade cerebral',
      'filosofia da mente',
      'consciencia',
      'qualia',
      'cortex cerebral',
    ],
    'inteligencia artificial e redes neurais': [
      'inteligencia artificial',
      'redes neurais',
      'aprendizado de maquina',
      'deep learning',
      'backpropagation',
      'gradiente descendente',
      'transformer',
      'perceptrons',
    ],
    'criptografia e teoria da informacao': [
      'criptografia',
      'chave publica',
      'criptografia assimetrica',
      'algoritmo rsa',
      'funcao hash',
      'seguranca da informacao',
      'teoria da informacao',
    ],
  };

  List<String> get searchTopics {
    final normSub = normalizeText(subcategory);
    final isCalculus = normSub == 'calculo';
    if (focus.trim().isNotEmpty) {
      final cleanSub = isCalculus ? 'Cálculo diferencial' : subcategory;
      return [
        '$cleanSub ${focus.trim()}',
        'Exercícios $cleanSub ${focus.trim()}',
      ];
    }
    if (categoryId == 'law' && normSub == normalizeText(Category.oabPreparation)) {
      return const [
        'Exame de Ordem OAB primeira fase provas objetivas e questões comentadas',
        'Exame de Ordem OAB Ética Profissional e Estatuto da Advocacia',
        'Exame de Ordem OAB segunda fase peças prático-profissionais e questões discursivas',
      ];
    }
    if (categoryId == 'languages') {
      final adjective = const {
        'Inglês': 'inglesa',
        'Espanhol': 'espanhola',
        'Francês': 'francesa',
        'Alemão': 'alemã',
        'Italiano': 'italiana',
        'Português': 'portuguesa',
        'Japonês': 'japonesa',
        'Chinês': 'chinesa',
        'Coreano': 'coreana',
        'Russo': 'russa',
        'Árabe': 'árabe',
        'Hindi': 'hindi',
        'Libras': 'brasileira de sinais',
        'Latim': 'latina',
        'Grego': 'grega',
        'Holandês': 'neerlandesa',
        'Sueco': 'sueca',
        'Turco': 'turca',
      }[subcategory];
      if (adjective == null) return [subcategory];
      final base = 'Língua $adjective';
      if (difficulty == 0 || (level?.startsWith('A1') ?? false)) {
        return [
          'Vocabulário básico e expressões $base',
          'Gramática da língua $adjective para iniciantes',
          'Textos e diálogos básicos língua $adjective',
        ];
      }
      if (level?.startsWith('A2') ?? false || difficulty == 1) {
        return [
          'Vocabulário do dia a dia língua $adjective',
          'Gramática da língua $adjective verbos e pronomes',
          'Textos e leitura intermediária língua $adjective',
        ];
      }
      if (level?.startsWith('B2') ?? false || difficulty == 2) {
        return [
          'Vocabulário avançado e expressões língua $adjective',
          'Sintaxe e gramática avançada língua $adjective',
          'Textos e leitura interpretativa língua $adjective',
        ];
      }
      return [
        'Vocabulário língua $adjective',
        'Gramática da língua $adjective',
        'Textos e diálogos língua $adjective',
      ];
    }
    final specific = <String, List<List<String>>>{
      'Álgebra': [
        ['Expressão algébrica', 'Equação de primeiro grau', 'Polinômio'],
        [
          'Equação quadrática',
          'Função polinomial',
          'Sistema de equações lineares',
        ],
        ['Álgebra linear', 'Espaço vetorial', 'Álgebra abstrata'],
      ],
      'Matemática Discreta': [
        [
          'Matemática Discreta',
          'Teoria dos conjuntos matemática discreta',
          'Lógica proposicional tabela verdade',
          'Exercícios resolvidos conjuntos lógica proposicional',
        ],
        [
          'Matemática Discreta',
          'Análise combinatória permutação combinação',
          'Teoria dos grafos matemática discreta',
          'Exercícios resolvidos análise combinatória grafos',
        ],
        [
          'Matemática Discreta',
          'Indução matemática e relações de recorrência',
          'Teoria dos grafos e aritmética modular',
          'Exercícios resolvidos matemática discreta indução grafos',
        ],
      ],
      'Programação': [
        ['Programação de computadores', 'Algoritmo', 'Variável (programação)'],
        [
          'Programação orientada a objetos',
          'Estrutura de dados',
          'Recursividade',
        ],
        [
          'Análise de algoritmos',
          'Programação concorrente',
          'Computação distribuída',
        ],
      ],
      'Cálculo': [
        [
          'Cálculo limites e derivadas',
          'Derivadas cálculo diferencial',
          'Conceito de limite cálculo',
          'Exercícios derivadas cálculo',
        ],
        [
          'Cálculo integral derivadas',
          'Integral definida e indefinida cálculo',
          'Teorema fundamental do cálculo',
          'Exercícios resolvidos integrais cálculo',
        ],
        [
          'Cálculo multivariável derivadas parciais',
          'Integrais múltiplas cálculo',
          'Equações diferenciais cálculo',
          'Exercícios cálculo multivariável resolvidos',
        ],
      ],
      'Buracos Negros e Singularidades': [
        [
          'Buracos negros relatividade geral conceitos',
          'Horizonte de eventos astronomia',
          'Conceitos de buracos negros astrofísica',
        ],
        [
          'Buracos negros de Schwarzschild e Kerr',
          'Radiação Hawking termodinâmica de buracos negros',
          'Exercícios relatividade buracos negros',
        ],
        [
          'Métrica de Schwarzschild buraco negro',
          'Colapso gravitacional e limite de Tolman Oppenheimer Volkoff',
          'Exercícios astrofísica buracos negros universidade',
        ],
      ],
      'Relatividade Geral e Espaço-Tempo': [
        [
          'Teoria da relatividade geral Einstein espaço tempo',
          'Curvatura do espaço tempo relatividade',
          'Princípio da equivalência Einstein gravitação',
        ],
        [
          'Dilatação temporal gravitacional relatividade geral',
          'Desvio da luz em campos gravitacionais',
          'Exercícios relatividade geral física',
        ],
        [
          'Equações de campo de Einstein tensor energia momento',
          'Geodésicas espaço tempo relatividade geral',
          'Exercícios relatividade geral graduação física',
        ],
      ],
      'Mecânica Quântica': [
        [
          'Mecânica quântica dualidade onda partícula',
          'Experimento da dupla fenda mecânica quântica',
          'Princípio da incerteza de Heisenberg física quântica',
        ],
        [
          'Equação de Schrödinger função de onda',
          'Poço de potencial infinito mecânica quântica',
          'Exercícios resolvidos mecânica quântica física',
        ],
        [
          'Emaranhamento quântico teorema de Bell',
          'Oscilador harmônico quântico operadores escada',
          'Exercícios mecânica quântica universidade',
        ],
      ],
      'Teoria dos Jogos e Estratégia': [
        [
          'Teoria dos jogos equilíbrio de Nash',
          'Dilema do prisioneiro teoria dos jogos',
          'Estratégias dominantes microeconomia',
        ],
        [
          'Jogos de soma zero teorema minimax',
          'Jogos repetidos e cooperação teoria dos jogos',
          'Exercícios teoria dos jogos resolvidos economia',
        ],
        [
          'Equilíbrio bayesiano de Nash teoria dos jogos',
          'Jogos sequenciais indução retroativa',
          'Exercícios teoria dos jogos graduação',
        ],
      ],
      'Astrologia e Mapa Astral': [
        [
          'Mapa astral fundamentos astrologia casas signos',
          'Casas astrológicas e signos do zodíaco',
          'Planetas no mapa astral astronomia antiga',
        ],
        [
          'Ascendente e meio do céu mapa astral',
          'Aspectos astrológicos conjunção oposição quadratura',
          'História da astrologia na antiguidade ptolomeu',
        ],
        [
          'Astrologia ptolomaica tetrabiblos',
          'Astrologia psicológica e arquétipos de Carl Jung',
          'Tradição astrológica hermética história',
        ],
      ],
      'Hermetismo e Leis Universais': [
        [
          'Hermetismo o caibalion sete princípios herméticos',
          'Filosofia hermética Hermes Trismegisto mentalismo',
          'Princípio da correspondência e vibração hermetismo',
        ],
        [
          'Leis herméticas polaridade ritmo causa e efeito',
          'Corpus Hermeticum história da filosofia esotérica',
          'Conceitos do hermetismo clássico e alquimia',
        ],
        [
          'Filosofia hermética no Renascimento Giordano Bruno',
          'Alquimia e simbolismo hermético tradicional',
          'Tratados herméticos antigos e filosofia oculta',
        ],
      ],
      'Neurociência Cognitiva e Filosofia da Mente': [
        [
          'Neurociência cognitiva sinapses e neurônios',
          'Plasticidade cerebral potenciação de longa duração LTP',
          'Córtex cerebral funções executivas cognição',
        ],
        [
          'Filosofia da mente problema mente corpo',
          'David Chalmers hard problem da consciência qualia',
          'Exercícios e conceitos neurociência cognitiva',
        ],
        [
          'Bases neurais da consciência neurociência',
          'Tomada de decisão córtex pré frontal marcadores somáticos',
          'Neurobiologia da memória e cognição',
        ],
      ],
      'Inteligência Artificial e Redes Neurais': [
        [
          'Redes neurais artificiais neurônio artificial perceptron',
          'Funções de ativação ReLU sigmoid redes neurais',
          'Aprendizado de máquina conceitos essenciais',
        ],
        [
          'Algoritmo backpropagation gradiente descendente',
          'Overfitting e regularização dropout redes neurais',
          'Exercícios redes neurais artificiais e aprendizado',
        ],
        [
          'Arquitetura transformer mecanismo de autoatenção self attention',
          'Deep learning otimização Adam tensores',
          'Exercícios aprendizado profundo redes neurais avançadas',
        ],
      ],
      'Criptografia e Teoria da Informação': [
        [
          'Criptografia simétrica e assimétrica fundamentos',
          'Chave pública e chave privada criptografia moderna',
          'Funções hash criptográficas integridade de dados',
        ],
        [
          'Algoritmo RSA fatoração de primos criptografia',
          'Curvas elípticas criptografia e Diffie Hellman',
          'Exercícios criptografia segurança da informação',
        ],
        [
          'Teoria da informação de Shannon entropia',
          'Criptoanálise e segurança pós quântica',
          'Exercícios criptografia computação universidade',
        ],
      ],
    }[subcategory];
    if (specific != null) return specific[difficulty];
    if (categoryId?.startsWith('custom_') ?? false) {
      if (isCalculus) {
        return [
          'Cálculo limites derivadas integrais',
          'Cálculo diferencial matemática',
          'Exercícios cálculo derivadas integrais',
        ];
      }
      return [subcategory, 'Exercícios resolvidos $subcategory'];
    }
    final desc = description.trim();
    if (desc.isNotEmpty) {
      final normDesc = normalizeText(desc);
      if (normDesc.contains('concurso') || normDesc.contains('oab') || normDesc.contains('enem') || normDesc.contains('vestibular') || normDesc.contains('prova')) {
        return [
          subcategory,
          'Exercícios de provas e concursos $subcategory',
          'Questões comentadas $subcategory',
        ];
      }
      if (normDesc.contains('viagem') || normDesc.contains('conversacao') || normDesc.contains('pratica')) {
        return [
          subcategory,
          'Diálogos práticos e conversação $subcategory',
          'Expressões do dia a dia $subcategory',
        ];
      }
      if (normDesc.contains('faculdade') || normDesc.contains('universidade') || normDesc.contains('graduacao')) {
        return [
          subcategory,
          'Fundamentos teóricos e conceitos avançados $subcategory',
          'Exercícios resolvidos $subcategory universidade',
        ];
      }
    }
    return [
      subcategory,
      'Conceitos de $subcategory',
      'Exercícios resolvidos $subcategory',
    ];
  }

  String get _normSubcategory => normalizeText(subcategory.trim());

  bool containsMaterial({
    required String question,
    String? materialCategory,
    String? materialSubcategory,
  }) {
    if (materialSubcategory != null) {
      return normalizeText(materialSubcategory.trim()) == _normSubcategory &&
          (categoryId == null || materialCategory == categoryId);
    }
    if (materialCategory != null) return false;
    // Legacy generated items carry a structured plan label before the article.
    // Unscoped/manual items are never guessed into the selected subcategory.
    final separator = question.indexOf(' / ');
    if (separator < 0) return false;
    final label = question.substring(0, separator).split(' · ').first.trim();
    return normalizeText(label) == _normSubcategory;
  }

  bool get isValid =>
      subcategory.trim().isNotEmpty &&
      (categoryId == null ||
          categoryId!.startsWith('custom_') ||
          Category.getById(categoryId!) != null);
}
