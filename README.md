\<p align="center"\> \<img src="assets/icons/learnloop\_icon.png" width="96" height="96" alt="Ícone oficial do LearnLoop"\> \</p\>

\<h1 align="center"\>LearnLoop\</h1\>

\<p align="center"\> \<b\>A plataforma open-source definitiva para estudos inteligentes, prática deliberada e aprendizado autônomo.\</b\>\
 100% offline, privada e equipada com Tutor de IA local via Google Gemma (LiteRT-LM), repetição espaçada, Pomodoro e sincronização P2P. \</p\>

\<p align="center"\> \<img src="https://img.shields.io/badge/Flutter-%3E%3D3.44.0-02569B?logo=flutter\&logoColor=white" alt="Flutter Badge"\> \<img src="https://img.shields.io/badge/Dart-%3E%3D3.12.0-0175C2?logo=dart\&logoColor=white" alt="Dart Badge"\> \<img src="https://img.shields.io/badge/AI-Gemma\_Local\_%E2%80%A2\_LiteRT--LM-6366F1?logo=google\&logoColor=white" alt="AI Badge"\> \<img src="https://img.shields.io/badge/Privacidade-100%25\_Offline-10B981" alt="Privacy Badge"\> \<img src="https://img.shields.io/badge/Plataformas-Windows\_%7C\_Android\_%7C\_Linux\_%7C\_macOS\_%7C\_iOS-38BDF8" alt="Platforms Badge"\> \<img src="https://img.shields.io/badge/Licen%C3%A7a-MIT-F59E0B" alt="License Badge"\> \</p\>

\<p align="center"\> \<a href="#-visão-geral"\>Visão Geral\</a\> • \<a href="#-recursos-principais"\>Recursos Principais\</a\> • \<a href="#-galeria-de-telas"\>Galeria de Telas\</a\> • \<a href="#-tutor-com-ia-local-gemma"\>Tutor com IA Local\</a\> • \<a href="#-sincronização-na-rede-local-p2p"\>Sincronização P2P\</a\> • \<a href="#-como-começar"\>Como Começar\</a\> • \<a href="#-instalação-e-desenvolvimento"\>Desenvolvimento\</a\> • \<a href="#-arquitetura-do-projeto"\>Arquitetura\</a\> \</p\>

---

\<p align="center"\> \<img src="screenshots/home-desktop.png" width="920" alt="Painel Principal do LearnLoop no Desktop"\> \</p\>

---

## 🌟 Visão Geral

O **LearnLoop** foi desenvolvido para transformar a rotina de quem estuda para vestibulares, OAB, concursos públicos, idiomas ou desenvolvimento profissional. Em vez de depender de conexões lentas à nuvem, assinaturas mensais caras ou ferramentas isoladas, o LearnLoop unifica todo o ciclo da aprendizagem em um ambiente **rápido, esteticamente impecável e totalmente autônomo**.

### 🛡️ Os 4 Pilares do LearnLoop

1. **Privacidade Absoluta \& 100% Offline**: Todo o seu histórico, trilhas, anotações, documentos e métricas de desempenho ficam armazenados localmente no seu aparelho. Não há telemetria invasiva ou envio de dados pessoais a servidores externos.
2. **Inteligência Artificial Local no Dispositivo**: Execute o modelo **Google Gemma** (via motor LiteRT-LM / Flutter Edge AI) diretamente na CPU ou GPU do seu computador ou celular, recebendo diagnósticos pedagógicos, explicações guiadas e simulados sem gastar tokens de API ou depender de internet.
3. **Ciclo Completo de Aprendizagem**: Não apenas armazene materiais: transforme-os em ação prática imediata através de exercícios interativos, flashcards com repetição espaçada, resumos didáticos e sessões de foco.
4. **Sincronização Descentralizada (P2P LAN)**: Conecte seu PC, notebook, tablet ou smartphone na mesma rede Wi-Fi e sincronize dados em tempo real com pareamento seguro, sem intermediários na nuvem.

---

## ✨ Recursos Principais

### 🎓 1. Trilhas de Aprendizado Inteligentes (StudyFlows)

- **Estruturação Modular**: Organize matérias por categorias temáticas (*Direito, Tecnologia, Idiomas, Medicina, Concursos, etc.*) com subcategorias e níveis de dificuldade.
- **Geração Guiada**: Crie trilhas personalizadas em segundos com resumos, baterias de exercícios e baralhos de flashcards automáticos.
- **Visualização Flexível**: Alterne com um clique entre os modos **Grade de Cards** (*visualização rica e moderna*) e **Lista Compacta** (*alta densidade de informações*).
- **Filtros e Busca Rápida**: Busque instantaneamente por palavras-chave com destaque, filtre favoritos e consulte o volume total de exercícios e cartões disponíveis.

### 📝 2. Prática Ativa com Exercícios \& Modo Memória Muscular

- **Múltipla Escolha \& Questões Discursivas**: Pratique com assertivas detalhadas, gabarito justificado e referências legais/doutrinárias.
- **Modo Memória Muscular**: Sistema inteligente que rastreia questões erradas recentemente ou com menor índice de acerto, priorizando sua reapresentação até a fixação definitiva.
- **Simulado Rápido**: Sorteie até 10 questões aleatórias dentro do tema selecionado para testes dinâmicos de conhecimento.

### 🗂️ 3. Flashcards com Repetição Espaçada (SRS / Leitner)

- **Retenção de Longo Prazo**: Algoritmo adaptativo baseado no sistema Leitner com curvas de esquecimento.
- **Feedback Gradual**: Avalie cada cartão em *Errei / Difícil*, *Bom*, *Fácil* ou *Dominado*, reprogramando automaticamente o próximo ciclo de revisão.
- **Sessões Rápidas de Revisão**: Faça revisões expressas diárias (5 a 10 cartões) priorizando os itens pendentes da data.

### 🤖 4. Tutor Pedagógico com IA Local Offline

- **Execução 100% Local**: Funciona diretamente no hardware do seu dispositivo com modelos Gemma compatíveis com LiteRT-LM (`.litertlm`).
- **8 Atividades Pedagógicas Estruturadas**:
    - 🗺️ **Mapa Conceitual**: Estruturação hierárquica e relações entre conceitos centrais.
    - ❓ **Simulado Interativo**: Perguntas orientadas passo a passo com correção em tempo real.
    - 🗣️ **Explique com suas Palavras**: Avaliação da sua capacidade de síntese e correção de lacunas conceituais.
    - 💡 **Exemplo Guiado**: Resolução comentada de casos com exercício análogo para você resolver.
    - 🔍 **Encontre o Erro**: Desafie seu raciocínio crítico identificando falhas propositais em raciocínios jurídicos ou técnicos.
    - ⚖️ **Compare Conceitos**: Diferenciação aprofundada de termos e institutos correlatos.
    - 💼 **Resolva um Caso Prático**: Aplicação de teorias e regras em situações-problema verossímeis.
    - 📅 **Plano de Revisão**: Montagem de cronogramas em 3 etapas com metas de verificação.

### ⏱️ 5. Foco Pomodoro \& Gamificação Saudável

- **Temporizador Pomodoro Nativo**: Sessões de foco profundo de 15, 25 ou 45 minutos com intervalos curtos e longos e sinalização visual.
- **Controle de Ofensiva (Streaks)**: Acompanhe seus dias consecutivos de dedicação e atinja suas metas de consistência semanal.
- **Níveis e Insígnias de Conquista**: Ganhe XP a cada exercício respondido, flashcard revisado ou sessão de foco concluída, desbloqueando títulos e conquistas.

### 📚 6. Biblioteca Inteligente \& Extração de Conteúdos

- **Importação Direta**: Extraia textos de arquivos **PDF, Markdown (.md) ou TXT** de até 25 MiB diretamente no aparelho.
- **Conversão Automática**: Transforme documentos e apostilas importados em resumos didáticos, baralhos de flashcards e questões de prova.
- **Podcasts \& Videoaulas**: Acesso integrado a episódios de podcasts educativos (via Apple Podcasts e feeds RSS) e curadoria de videoaulas públicas.

### 📡 7. Sincronização Descentralizada (P2P LAN)

- **Zero Nuvem**: Transfira todo o seu progresso, trilhas salvas e revisões entre seu computador e seu celular na mesma rede local (Wi-Fi ou cabo).
- **Pareamento Simples**: Basta digitar o IP local e o código de pareamento numérico de 6 dígitos gerado pelo dispositivo principal.

### 🎨 8. Design Moderno, Clean e Acessível

- **3 Temas Nativos**:
    - ☀ **Modo Claro**: Fundo *Slate 50* (`#F8FAFC`) limpo e descansado, com cards em branco puro e alto contraste.
    - 🌙 **Modo Escuro**: Fundo *Midnight Slate* (`#090D16`) profundo e superfícies escuras relaxantes para estudos noturnos.
    - ⬛ **Preto OLED**: Contraste absoluto para telas OLED/AMOLED com consumo mínimo de bateria.
- **Ergonomia \& Acessibilidade**: Suporte a redimensionamento de texto em tempo real, redução de movimento e navegação completa por teclado.

---

## 📸 Galeria de Telas

Confira as principais áreas do LearnLoop em funcionamento:

| Início \& Trilhas de Estudo | Prática com Exercícios |
| :---: | :---: |
| Início e Trilhas de Estudo<br>\<sub\>Painel de boas-vindas com métricas da semana e cards de trilhas ativas.\</sub\> | Prática com Exercícios<br>\<sub\>Questão com alternativas arredondadas, feedback detalhado e modo memória muscular.\</sub\> |
| **Revisão com Flashcards** | **Biblioteca \& Resumos** |
| Revisão de Flashcards<br>\<sub\>Flashcard interativo frente/verso com botões de autoavaliação Leitner.\</sub\> | Biblioteca e Resumos<br>\<sub\>Leitor integrado de resumos e documentos com conversão instantânea.\</sub\> |
| **Tutor com IA Local Offline** | **Sessão de Foco Pomodoro** |
| Tutor IA Local Gemma<br>\<sub\>Chat com o modelo Gemma 4 E2B executando localmente sem conexão.\</sub\> | Temporizador Pomodoro<br>\<sub\>Temporizador de concentração com anel de progresso e contagem de ciclos.\</sub\> |
| **Estatísticas \& Evolução** | **Configurações \& P2P LAN** |
| Estatísticas de Estudo<br>\<sub\>Gráficos semanais de dedicação, taxa de acerto, histórico de retenção e conquistas.\</sub\> | Configurações e Rede Local<br>\<sub\>Seleção de temas visuais, diagnóstico da IA e pareamento de rede local.\</sub\> |

---

## 🤖 Tutor com IA Local (Gemma)

O LearnLoop utiliza o motor **Flutter Edge AI** integrado com o runtime **LiteRT-LM** (Google LiteRT), permitindo que modelos como o **Gemma 4 E2B** rodem com aceleração de hardware nativa:

```
[Seu Computador / Celular]
   │
   ├─► Flutter UI (LearnLoop)
   │     │
   │     ▼
   ├─► Flutter Edge AI Plugin
   │     │
   │     ▼
   └─► LiteRT-LM Engine ──► Gemma 4 E2B (.litertlm) ──► GPU (DirectML / Metal / Vulkan) ou CPU
```

> \[!NOTE\] **Compatibilidade do Motor Local**: O motor local está homologado para **Windows x64**, **Android (arm64-v8a / x86\_64)**, **macOS (Apple Silicon M1/M2/M3/M4)** e **Linux (x64 / arm64)**. Caso a GPU não possua memória de vídeo suficiente, o motor realiza *fallback* suave para a CPU do sistema.

### Como Ativar o Tutor no seu Dispositivo:

1. No menu lateral, acesse **Tutor IA** ou abra as **Configurações**.
2. Na seção de Inteligência Artificial, clique em **Baixar Modelo Agora** para realizar o download direto do Gemma 4 E2B ou selecione **Vincular Arquivo** caso você já possua um arquivo `.litertlm` compatível.
3. Pronto! Abra qualquer trilha de estudos e inicie o chat ou uma das 8 atividades guiadas.

---

## 📡 Sincronização na Rede Local (P2P)

Mantenha seus estudos atualizados no notebook e no celular sem subir seus dados para servidores de terceiros:

1. Conecte ambos os dispositivos na mesma rede Wi-Fi ou cabo Ethernet.
2. No primeiro dispositivo (ex: seu PC), abra **Configurações** ➔ **Dispositivo Principal** ➔ ative **Sincronizar na mesma rede**. O LearnLoop exibirá seu IP local (ex: `192.168.1.105:45831`) e um código de pareamento.
3. No segundo dispositivo (ex: seu celular ou tablet), escolha **Conectar a outro dispositivo**, preencha o IP e o código numérico e ative.
4. O LearnLoop sincroniza trilhas, histórico de exercícios e flashcards automaticamente a cada 10 segundos ou sob demanda ao clicar em **Sincronizar Agora**.

> \[!IMPORTANT\] A sincronização local trafega dados dentro da sua rede doméstica ou corporativa privada sem criptografia externa. Utilize redes confiáveis e certifique-se de autorizar a porta TCP `45831` no firewall do sistema.

---

## 🚀 Como Começar

### Criando seu Primeiro Estudo:

1. Na tela **Início**, clique no botão **+ Nova trilha**.
2. Digite o nome do assunto (ex: *"Direito Administrativo - Licitações"*, *"Estruturas de Dados em C++"* ou *"Conversação em Francês A2"*).
3. Selecione a categoria e o nível de profundidade desejado.
4. Clique em **Gerar**: o LearnLoop criará automaticamente a estrutura da trilha com resumo, exercícios de fixação e flashcards.

---

## 🏗️ Arquitetura do Projeto

O código-fonte do LearnLoop segue princípios de arquitetura limpa, alta manutenibilidade e separação estrita de responsabilidades:

```
lib/
├── main.dart                          # Ponto de entrada, inicialização assíncrona e Riverpod ProviderScope
├── src/
│   ├── app.dart                       # Configuração global, observadores de rota e MaterialApp
│   ├── app_theme.dart                 # Design System Material 3 (paletas Claro, Escuro e OLED)
│   ├── providers.dart                 # Providers do Riverpod para estado reativo da aplicação
│   │
│   ├── models/                        # Entidades imutáveis do domínio
│   │   ├── study_flow.dart            # Trilhas de estudo (StudyFlows)
│   │   ├── exercise.dart              # Exercícios e questões comentadas
│   │   ├── flashcard.dart             # Cartões de repetição espaçada
│   │   ├── summary.dart               # Resumos textuais e anotações
│   │   ├── category.dart              # Catálogo de matérias e categorias
│   │   ├── achievement_stats.dart     # Conquistas, XP e gamificação
│   │   └── period_stats.dart          # Métricas analíticas de tempo e retenção
│   │
│   ├── services/                      # Camada de serviços e infraestrutura
│   │   ├── app_store.dart             # Repositório de persistência unificado
│   │   ├── app_preferences.dart       # Preferências do usuário (temas, visualizações)
│   │   ├── local_ai_service.dart      # Interface com LiteRT-LM e motor local Gemma
│   │   ├── lan_sync_service.dart      # Servidor e cliente HTTP P2P para sincronização LAN
│   │   ├── learning_progress.dart     # Rastreamento de acertos e repetição espaçada
│   │   ├── content_api_service.dart   # Busca de materiais externos e podcasts RSS
│   │   └── notification_service.dart  # Lembretes de estudo e notificações locais
│   │
│   └── views/                         # Telas e componentes visuais da UI
│       ├── study_flows.dart           # Painel principal e gerenciador de trilhas
│       ├── learning_hub.dart          # Seletor segmentado em cápsula (Exercícios, Cards, Aulas)
│       ├── exercises.dart             # Tela de resolução de exercícios
│       ├── flashcards.dart            # Baralho e sessão de revisão ativa
│       ├── focus_session.dart         # Temporizador de foco Pomodoro
│       ├── local_ai_page.dart         # Chat com Tutor Pedagógico e 8 atividades guiadas
│       ├── statistics_page.dart       # Gráficos de evolução, tempo de foco e ofensiva
│       ├── settings.dart              # Configurações de tema, IA e rede
│       └── widgets/                   # Componentes compartilhados
│           ├── workspace_shell.dart   # Shell responsivo (Sidebar, TopBar e BottomNav)
│           ├── desktop_window_frame.dart # Moldura integrada e controles de janela desktop
│           └── colors.dart            # Constantes de cor da paleta do LearnLoop
```

---

## 🤝 Contribuições \& Licença

Contribuições são calorosamente bem-vindas! Sinta-se à vontade para abrir *Issues* relatando melhorias ou sugerindo novas funcionalidades e enviar *Pull Requests*.

Este projeto está licenciado sob a **Licença MIT** — consulte o arquivo [LICENSE](LICENSE) para mais detalhes.

\<p align="center"\> Desenvolvido com 💜 para transformar a forma como você aprende e domina qualquer assunto. \</p\>
