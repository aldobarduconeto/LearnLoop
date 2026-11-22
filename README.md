<p align="center">
  <img src="assets/icons/learnloop_icon.png" width="88" height="88" alt="Ícone do LearnLoop">
</p>

<h1 align="center">LearnLoop</h1>

<p align="center">
  Organize seus estudos, pratique com exercícios e revise com flashcards.<br>
  Acompanhe seu progresso no dispositivo e use o tutor com IA local.
</p>

<p align="center">
  <a href="#primeiros-passos">Começar a estudar</a> ·
  <a href="#recursos-de-estudo">Recursos</a> ·
  <a href="#tutor-com-ia-local">Configurar o tutor</a> ·
  <a href="#sincronização-na-rede-local">Sincronização</a> ·
  <a href="#desenvolvimento">Desenvolvimento</a>
</p>

<p align="center">
  <img src="screenshots/home-desktop.png" width="880" alt="Tela inicial do LearnLoop no desktop">
</p>

## Primeiros passos

1. Na tela inicial, abra **Novo estudo** e escolha categoria, tema e nível. Defina um foco específico e ajuste o idioma quando necessário.
2. Selecione **Gerar**, revise a prévia dos materiais e salve a trilha. Para consultar fontes atualizadas durante a geração, use a opção **Atualizar fontes na internet**.
3. Abra a trilha para consultar os materiais, responder exercícios e revisar flashcards no contexto do tema escolhido.
4. Use a **Agenda de estudos** para planejar tarefas e acompanhe o resultado em **Estatísticas**.

Em telas largas, a navegação fica na barra lateral. Em telas compactas, as áreas principais ficam na barra inferior. As configurações oferecem temas claro, escuro e preto OLED.

## Recursos de estudo

### Planejar e acompanhar

- **Trilhas de estudo (StudyFlows).** Agrupam exercícios, flashcards, resumos, vídeos e podcasts por tema. A tela inicial oferece visualização em grade ou lista e exibe a quantidade de materiais vinculados.
- **Agenda e lembretes.** Crie tarefas com prazo e prioridade, marque-as como concluídas e acompanhe uma meta semanal de dias de estudo. Configure os lembretes na área de configurações. A entrega depende das permissões de notificação do sistema.
- **Foco Pomodoro.** Inicie sessões de 15, 25 ou 45 minutos, com controles para pausar e retomar o temporizador.
- **Estatísticas e conquistas.** Consulte XP, nível, sequência de dias ativos, desempenho nos exercícios e histórico de revisões. O painel permite filtrar por período e gerar um relatório salvo no dispositivo.

### Praticar e revisar

- **Exercícios e simulados.** Prática com questões de múltipla escolha e dissertativas. O modo **Memória Muscular** organiza as questões que precisam de reforço. O simulado rápido sorteia até 10 questões de múltipla escolha com gabarito dentro do filtro ativo.
- **Revisão de flashcards.** Tente responder antes de revelar o verso. Cartões marcados para repetir voltam ao fim da fila. A sessão rápida seleciona até cinco cartões, priorizando erros recentes, cartões novos e aqueles revisados há mais tempo.

### Consultar materiais

- **Biblioteca e arquivos.** Leia resumos, acesse videoaulas públicas e explore podcasts buscados no catálogo Apple Podcasts e em feeds RSS. A importação extrai texto localmente de arquivos PDF, Markdown ou TXT de até 25 MiB. O texto pode originar resumo, cartões e exercícios vinculados a uma trilha. PDFs digitalizados precisam passar por OCR antes da importação.

## Capturas de tela

<details>
<summary>Ver oito telas simuladas no tema escuro</summary>

As telas abaixo usam dados fictícios de uma rotina de estudos.

| Início e trilhas de estudo | Prática com exercícios |
| --- | --- |
| ![Tela inicial com três trilhas de estudo](screenshots/simulado-inicio.png) | ![Questão de múltipla escolha com feedback de acerto](screenshots/simulado-exercicios.png) |
| **Revisão de flashcards** | **Biblioteca de resumos** |
| ![Sessão de flashcards com a resposta revelada](screenshots/simulado-flashcards.png) | ![Biblioteca com um resumo sobre laços de repetição aberto](screenshots/simulado-biblioteca.png) |
| **Tutor com IA local** | **Sessão de foco Pomodoro** |
| ![Tutor local apresentando um exemplo guiado](screenshots/simulado-tutor-ia.png) | ![Temporizador Pomodoro durante uma sessão de 25 minutos](screenshots/simulado-pomodoro.png) |
| **Estatísticas de estudo** | **Configurações e sincronização local** |
| ![Painel semanal com XP, precisão nos exercícios e revisões](screenshots/simulado-estatisticas.png) | ![Opções de tema e pareamento na rede local](screenshots/simulado-configuracoes.png) |

</details>

## Tutor com IA local

1. Em **Diagnóstico IA**, abra **Configurações da IA**.
2. Use **Baixar Modelo Agora** para baixar o Gemma 4 E2B da Hugging Face ou vincule um arquivo `.litertlm` compatível que já esteja no dispositivo. Se o repositório do modelo exigir autenticação, informe o token na tela de download.
3. Selecione **Abrir Tutor Chat** e escolha o tema ou o material que deseja estudar. Você pode conversar com o tutor ou iniciar uma das atividades estruturadas.

| Atividade | O que fazer |
| --- | --- |
| **Mapa conceitual** | Explore os conceitos centrais e as relações entre eles em uma estrutura textual. |
| **Simulado interativo** | Responda uma pergunta por vez e receba orientação durante a prática. |
| **Explique com suas palavras** | Formule sua própria explicação e revise os pontos que ficaram incompletos. |
| **Exemplo guiado** | Acompanhe uma resolução passo a passo e tente resolver um exercício semelhante. |
| **Encontre o erro** | Identifique e corrija um erro intencional em um raciocínio. |
| **Compare conceitos** | Diferencie dois conceitos próximos e aplique a distinção em um teste. |
| **Resolva um caso prático** | Use os dados de um cenário para justificar uma decisão. |
| **Plano de revisão** | Organize a revisão em três sessões com atividades e critérios de verificação. |

A integração usa Flutter Edge AI e LiteRT-LM. O aplicativo habilita o motor em Android, iOS e macOS ARM64, Windows x64 e Linux x64 ou ARM64. A aceleração depende do hardware, dos drivers e do suporte do motor. Se o modelo falhar ao abrir pela GPU, o serviço tenta carregar pela CPU. A geração de respostas e de gabaritos pela IA ocorre no dispositivo.

## Sincronização na rede local

1. Conecte os dispositivos à mesma rede Wi-Fi ou Ethernet e mantenha o LearnLoop aberto em ambos.
2. Em **Configurações**, selecione **Dispositivo principal** e ative **Sincronizar na mesma rede**. Anote o IP local e o código de pareamento exibidos.
3. No outro dispositivo, selecione **Conectar a outro dispositivo**, preencha o IP e o código e ative a sincronização.
4. Use **Sincronizar agora** para iniciar a troca manualmente ou aguarde o ciclo automático, que ocorre a cada 10 segundos.

A sincronização troca trilhas, materiais compatíveis e progresso. Os arquivos importados, as preferências e as chaves de API ficam no dispositivo de origem.

> [!IMPORTANT]
> Use uma rede de confiança. A transferência usa HTTP sem criptografia e um código de pareamento.

Se a conexão falhar, verifique o IP, o código e a liberação da porta TCP 45831 no firewall da rede privada.

## Dados e conectividade

- **Armazenamento local.** O repositório de dados usa `SharedPreferences` para persistir os registros, com migração de instalações que usavam o banco SQLite legado. O armazenamento local conserva o conteúdo extraído e os bytes dos arquivos importados.
- **Uso offline.** Trilhas já salvas, resumos locais, exercícios, revisões e sessões de foco podem ser usados offline. O tutor precisa que o modelo já tenha sido baixado ou vinculado.
- **Acesso à internet.** A busca de materiais, a reprodução de mídia remota e o download do modelo acessam serviços externos. A disponibilidade desses conteúdos depende da conexão e dos respectivos serviços.

## Desenvolvimento

[Compilação e distribuição](#compilação-e-distribuição) · [Estrutura do projeto](#estrutura-do-projeto) · [Dependências e licenças](#dependências-e-licenças)

Os requisitos declarados no [pubspec.yaml](pubspec.yaml) são Flutter **3.44.0 ou superior** e Dart **3.12.0 até antes da versão 4.0.0**.

| Destino | Ferramentas e requisitos |
| --- | --- |
| Android | Android SDK e JDK 17. O aplicativo exige Android 11 (API 30) ou superior. |
| Windows | Visual Studio com desenvolvimento para desktop em C++. A WebView usa o runtime Microsoft Edge WebView2. |
| Linux | Clang, CMake, Ninja, pkg-config e bibliotecas de desenvolvimento GTK 3. O workflow também instala `liblldb-dev`. |
| macOS e iOS | macOS com Xcode e as ferramentas indicadas pelo `flutter doctor` para o destino. |

```sh
git clone https://github.com/aldobarduconeto/LearnLoop.git
cd LearnLoop
flutter doctor -v
flutter pub get
flutter devices
```

Execute `flutter run -d ID_DO_DISPOSITIVO` com o identificador listado por `flutter devices`. Para executar no Windows, por exemplo, use `flutter run -d windows`.

Use `flutter analyze` para a análise estática. O repositório contém a dependência `flutter_test`, mas ainda não tem uma suíte Dart na pasta `test/`.

## Compilação e distribuição

Execute o comando no ambiente compatível com o destino. Os caminhos abaixo correspondem às saídas usadas pelo projeto e pelo workflow.

| Destino | Comando | Saída |
| --- | --- | --- |
| Android | `flutter build apk --release` | `build/app/outputs/flutter-apk/app-release.apk` |
| Windows x64 | `flutter build windows --release` | `build/windows/x64/runner/Release/` |
| Linux x64 | `flutter build linux --release` | `build/linux/x64/release/bundle/` |
| macOS | `flutter build macos --release` | Aplicativo em `build/macos/Build/Products/Release/` |
| iOS | `flutter build ios --release --no-codesign` | `build/ios/iphoneos/Runner.app`, sem assinatura |

O [workflow de build](.github/workflows/flutter_build.yml) configura o Flutter 3.47.8 e roda manualmente ou ao receber a tag `v1.0.0`. Ele prepara um APK, um pacote Debian, um instalador Windows via Inno Setup, um DMG e um IPA montado a partir do aplicativo iOS sem assinatura. O job final publica os artefatos disponíveis na release `v1.0.0`.

O APK gerado pela configuração atual usa a chave de depuração. Para distribuição de produção, configure uma chave de release no Android e o provisionamento e a assinatura adequados no iOS.

## Estrutura do projeto

| Caminho | Responsabilidade |
| --- | --- |
| [`lib/main.dart`](lib/main.dart) | Inicialização do Flutter, escopo do Riverpod e abertura do armazenamento local. |
| [`lib/src/app.dart`](lib/src/app.dart) e [`app_theme.dart`](lib/src/app_theme.dart) | Configuração global do aplicativo e temas Material 3. |
| [`lib/src/providers.dart`](lib/src/providers.dart) | Estado compartilhado, filtros e acesso a dados pela interface. |
| [`lib/src/models/`](lib/src/models/) | Entidades de domínio, como trilhas, exercícios, cartões e métricas. |
| [`lib/src/views/`](lib/src/views/) | Telas de estudo, edição, agenda, tutor e configurações, além dos componentes compartilhados. |
| [`lib/src/services/app_store.dart`](lib/src/services/app_store.dart) e [`preferences_store.dart`](lib/src/services/preferences_store.dart) | Operações de leitura e gravação e persistência dos registros locais. |
| [`lib/src/services/`](lib/src/services/) | Geração e importação de materiais, progresso, mídia, notificações, sincronização e inferência local. |
| [`third_party/`](third_party/) | Cópias locais de plugins com correções de compatibilidade para os builds. |

## Dependências e licenças

Os plugins de WebView para Android e Windows são selecionados via `dependency_overrides` no `pubspec.yaml`. As cópias preservam as licenças originais. Os detalhes das correções e o procedimento de atualização estão na documentação de terceiros. [Ajustes locais de compatibilidade](third_party/README.md)
