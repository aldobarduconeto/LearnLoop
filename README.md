# LearnLoop

<p align="center">
  <strong>Aplicativo multiplataforma para organização de estudos, prática com repetição espaçada e tutoria pedagógica offline com IA local.</strong>
</p>

---

## Sumário

- [Visão Geral](#visão-geral)
- [Design & Novo Layout Clean](#design--novo-layout-clean)
- [Principais Funcionalidades](#principais-funcionalidades)
  - [Trilhas de Estudo (StudyFlows)](#trilhas-de-estudo-studyflows)
  - [Prática com Exercícios](#prática-com-exercícios)
  - [Flashcards com Repetição Espaçada](#flashcards-com-repetição-espaçada)
  - [Biblioteca Multimídia & Leitor Local](#biblioteca-multimídia--leitor-local)
  - [Tutor Pedagógico & Diagnóstico com IA Local](#tutor-pedagógico--diagnóstico-com-ia-local)
  - [Foco Pomodoro](#foco-pomodoro)
  - [Sincronização Local (LAN Sync)](#sincronização-local-lan-sync)
  - [Níveis, Conquistas & Estatísticas](#níveis-conquistas--estatísticas)
- [Arquitetura & Estrutura do Código](#arquitetura--estrutura-do-código)
- [Guia de Desenvolvimento](#guia-de-desenvolvimento)
- [Builds & Distribuição](#builds--distribuição)
- [Privacidade & Licenças](#privacidade--licenças)

---

## Visão Geral

O **LearnLoop** é um ambiente de aprendizado inteligente projetado para funcionar com foco total na privacidade do estudante:
- **Tudo no dispositivo:** Trilhas de estudo, cartões, notas, histórico, XP e diagnósticos ficam armazenados localmente.
- **Tutor offline:** Inferência local com modelos compactos (como Gemma 4 E2B via LiteRT-LM / Flutter Edge AI) diretamente na GPU ou CPU do aparelho.
- **Conteúdo remoto sob demanda:** A busca de videoaulas públicas e episódios de podcasts ocorre apenas quando solicitada, sem telemetria ou rastreamento.

---

## Design & Novo Layout Clean

A interface do LearnLoop foi refatorada para proporcionar uma experiência visual moderna, limpa e sem distrações visuais:

- **Workspace Shell Integrado (`WorkspaceShell`):**
  - **Barra Lateral Nativa (Desktop/Tablet):** Substitui as molduras flutuantes por uma barra lateral contínua com divisores sutis, ícones expressivos e indicador de rota em pílula suave.
  - **Cabeçalho Limpo & Desobstruído:** Exibe o título da seção atual, descrição contextual e atalhos rápidos para Sessão de Foco, Conquistas e Configurações, eliminando botões redundantes.
  - **Barra de Navegação Móvel Fluida:** Navegação inferior docada no padrão Material 3, com suporte a áreas seguras e transições suaves.
- **Design System Coeso (`AppTheme`):**
  - **Bordas Sutis & Elegantes:** Redução de bordas pesadas e excesso de caixas, adotando contornos finos de 1.0 px com opacidades equilibradas.
  - **Cartões Harmoniosos:** Raio uniforme de 16 px em cards, formulários e caixas de diálogo.
  - **Modos de Visualização:** Suporte completo aos modos Claro, Escuro e **Preto OLED Absoluto (`#000000`)** para máxima eficiência energética em telas AMOLED.
- **Componentes Otimizados (`library_widgets`):**
  - `AnswerOption`: Opções de múltipla escolha com badges numéricos nítidos, feedback cromático imediato para acertos e erros, e renderização eficiente com `RepaintBoundary`.
  - `LibraryTag`: Badges informativos com contraste acessível e bordas delicadas.
  - `LearningHub`: Alternador de abas ágil (`SegmentedButton` em telas largas e `ContextSelector` em telas móveis).

---

## Principais Funcionalidades

### Trilhas de Estudo (StudyFlows)
- Crie planos de estudo definindo tema, foco específico, dificuldade (Fácil, Médio, Difícil) e idioma.
- Organize os conteúdos da trilha em visualização de **Grade de Cards** ou **Lista Compacta**.
- Acompanhe contadores integrados de exercícios, flashcards, resumos, vídeos e podcasts por trilha.

### Prática com Exercícios
- Resolva questões de múltipla escolha e dissertativas com gabarito técnico comentado.
- **Modo Memória Muscular:** Prioriza questões que precisam de reforço e agrupa as já dominadas.
- **Gabarito com IA Local:** Quando uma fonte externa não inclui gabarito, a IA local do dispositivo analisa a questão e gera a resposta correta e a explicação técnica 100% offline.
- **Simulados Rápidos:** Gere baterias de até 10 questões aleatórias filtradas pela trilha ou tema selecionado.

### Flashcards com Repetição Espaçada
- Fila inteligente de repetição: cartões marcados para repetir retornam ao final da fila da sessão.
- Campo opcional de tentativa digitada para reforço ativo antes de revelar a resposta.
- **Sessão Rápida:** Revise até 5 cartões priorizando os últimos erros, seguidos de cartões novos e dos revisados há mais tempo.
- Estatísticas de retenção informando acertos na primeira tentativa e total de repetições.

### Biblioteca Multimídia & Leitor Local
- **Resumos Didáticos:** Leitor ergonômico com largura de leitura ajustada (`ReadingContent`) e tipografia espaçada.
- **Importação de Arquivos:** Suporte para arquivos PDF, Markdown (`.md`) e texto simples (`.txt`) de até 25 MB com extração local de texto.
- **Podcasts Educativos:** Integração com o catálogo Apple Podcasts e feeds RSS de produtores de conteúdo.
- **Videoaulas Públicas:** Busca de vídeos educacionais via instâncias Invidious, sem necessidade de chaves de API nem login.

### Tutor Pedagógico & Diagnóstico com IA Local
No painel **Diagnóstico IA**, o tutor offline oferece 8 ferramentas estruturadas com base em metodologias pedagógicas comprovadas:

1. **Mapa Conceitual:** Estrutura em árvore textual com conceitos centrais e suas relações.
2. **Simulado Interativo:** Perguntas sequenciais que esperam sua resposta antes de avançar.
3. **Explique com suas Palavras (Teach-Back):** Autoexplicação com identificação de lacunas e solicitação de reformulação.
4. **Exemplo Guiado (Worked Example):** Resolução passo a passo com exercício análogo para treino.
5. **Encontre o Erro:** Raciocínio plausível contendo um erro intencional para você encontrar e corrigir.
6. **Compare Conceitos:** Análise comparativa entre dois tópicos próximos com teste prático.
7. **Resolva um Caso Prático:** Estudo de caso realista com dados para tomada de decisão.
8. **Plano de Revisão:** Estrutura em 3 sessões com tempo estimado, atividades práticas e critérios de validação.

### Foco Pomodoro
- Acessível no cabeçalho ou menu com um toque.
- Sessões configuráveis de 15, 25 ou 45 minutos com pausa, retomada e avisos sonoros/notificações.

### Sincronização Local (LAN Sync)
- Conecte dispositivos na mesma rede Wi-Fi local sem enviar dados para servidores externos.
- Troca direta de trilhas, cartões, notas e progresso de estudos através do pareamento ponto a ponto.

### Níveis, Conquistas & Estatísticas
- Sistema de pontuação com XP por exercícios concluídos e revisões de flashcards.
- Visualização de sequência de dias ativos (streak) e evolução por nível.
- Painel de estatísticas com filtros por período (Semana, Mês, Ano ou Todo o histórico) e geração de relatório analítico salvo no aparelho.

---

## Arquitetura & Estrutura do Código

O projeto segue princípios de código limpo, separação clara de responsabilidades e desacoplamento com **Riverpod**:

```
lib/
├── main.dart                          # Inicialização do app, SQLite/FFI e providers
└── src/
    ├── app.dart                       # Configuração global, MaterialApp, ciclo de vida
    ├── app_theme.dart                 # Design System (Light, Dark, OLED e tokens visuais)
    ├── providers.dart                 # Estado Riverpod (AsyncNotifier, filtros e caches)
    ├── models/                        # Entidades imutáveis
    │   ├── study_flow.dart            # Trilha de estudo e metadados
    │   ├── study_plan.dart            # Plano de aprendizado e escopo de conteúdos
    │   ├── exercise.dart              # Exercício, alternativas e gabarito
    │   ├── flashcard.dart             # Cartão de repetição espaçada
    │   ├── summary.dart               # Resumo didático
    │   ├── period_stats.dart          # Métricas agregadas por período
    │   └── achievement_stats.dart     # Conquistas, XP e nível
    ├── services/                      # Regras de negócio e integrações
    │   ├── app_store.dart             # Repositório central de dados
    │   ├── preferences_store.dart     # Persistência transacional em disco
    │   ├── local_ai_service.dart      # Motor LiteRT-LM para inferência no dispositivo
    │   ├── lan_sync_service.dart      # Sincronização ponto a ponto na rede local
    │   ├── learning_progress.dart     # Cálculo de XP, acertos e níveis
    │   └── study_reminder_service.dart# Agendamento de lembretes e notificações
    ├── utils/                         # Normalização de texto e funções utilitárias
    └── views/                         # Camada de apresentação
        ├── study_flows.dart           # Painel inicial com trilhas em grade/lista
        ├── learning_hub.dart          # Hub com alternador de abas e filtros
        ├── exercises.dart             # Prática de questões e simulados
        ├── flashcards.dart            # Biblioteca de cartões e sessões de revisão
        ├── flashcard_review.dart      # Interface da sessão ativa de flashcards
        ├── summary.dart               # Leitura e gestão de textos didáticos
        ├── statistics_page.dart       # Gráficos, métricas e relatório de desempenho
        ├── local_ai_page.dart         # Chat com o tutor e ferramentas de diagnóstico
        ├── focus_session.dart         # Temporizador de foco Pomodoro
        ├── settings.dart              # Preferências gerais, tema e sincronização
        └── widgets/                   # Componentes reutilizáveis
            ├── workspace_shell.dart   # Shell de navegação responsivo (Sidebar/Header/BottomBar)
            ├── library_widgets.dart   # LibraryCard, LiquidGlassCard, AnswerOption, LibraryTag
            ├── context_selector.dart  # Seletor compacto acessível
            ├── level_status.dart      # Indicador de nível e progresso de XP
            └── Exercise_tile.dart     # Card expansível de questão com gabarito
```

---

## Guia de Desenvolvimento

### Pré-requisitos
- **Flutter:** `>= 3.44.0`
- **Dart:** `>= 3.12.0`
- Ferramentas nativas da plataforma de destino (Visual Studio C++ no Windows, Clang/CMake/Ninja no Linux, Android SDK no Android, Xcode no macOS/iOS).

### Instalação e Execução

```sh
# Clone o repositório
git clone https://github.com/AwesomeApps-Oficial/LearnLoop.git
cd LearnLoop

# Instale os pacotes e dependências
flutter pub get

# Verifique o ambiente
flutter doctor

# Liste os dispositivos disponíveis
flutter devices

# Execute no dispositivo ou plataforma desejada
flutter run -d <device-id>
```

### Qualidade e Testes

```sh
# Análise estática do código
flutter analyze

# Execução dos testes unitários
flutter test
```

---

## Builds & Distribuição

Execute o comando correspondente à sua plataforma de desenvolvimento:

```sh
# Windows (Executável nativo)
flutter build windows --release

# Linux (Binário x64)
flutter build linux --release

# Android (APK release)
flutter build apk --release

# macOS (Bundle release)
flutter build macos --release

# iOS (IPA sem assinatura)
flutter build ios --release --no-codesign
```

---

## Privacidade & Licenças

- O LearnLoop não realiza coleta de telemetria nem envia históricos de estudo para a nuvem.
- As dependências de terceiros mantidas no repositório conservam seus respectivos termos e licenças na pasta [`third_party/`](third_party/).
