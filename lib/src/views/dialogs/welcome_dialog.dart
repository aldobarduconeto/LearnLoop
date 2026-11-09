import 'package:flutter/material.dart';
import '../../models/study_reminder.dart';
import '../../services/app_settings.dart';
import '../../services/study_reminder_service.dart';
import '../local_ai_page.dart';

/// Diálogo de boas-vindas exibido no primeiro acesso ao aplicativo.
/// Apresenta os recursos centrais, solicita permissão para lembretes de estudo
/// e esclarece o funcionamento e download do modelo de IA local (Gemma 4 E2B),
/// eliminando popups aleatórios e inoportunos durante o uso.
class WelcomeDialog extends StatefulWidget {
  const WelcomeDialog({super.key});

  /// Exibe o diálogo de boas-vindas se ainda não foi visualizado.
  static Future<void> showIfNeeded(BuildContext context) async {
    final settings = await AppSettings.getInstance();
    if (settings.getBool('welcome_seen') == true) return;
    if (!context.mounted) return;
    await show(context, force: true);
  }

  /// Exibe o diálogo de boas-vindas manualmente (ex: via Configurações).
  static Future<void> show(BuildContext context, {bool force = false}) async {
    await showDialog<void>(
      context: context,
      barrierDismissible: !force,
      builder: (_) => const WelcomeDialog(),
    );
  }

  @override
  State<WelcomeDialog> createState() => _WelcomeDialogState();
}

class _WelcomeDialogState extends State<WelcomeDialog> {
  bool _notificationsGranted = false;
  bool _requestingPermission = false;
  bool _openAiSetup = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _checkInitialPermission();
  }

  Future<void> _checkInitialPermission() async {
    try {
      final granted = await StudyReminderService.instance
          .checkNotificationPermission();
      if (mounted) {
        setState(() => _notificationsGranted = granted);
      }
    } catch (_) {}
  }

  Future<void> _requestNotificationPermission() async {
    if (_requestingPermission) return;
    setState(() => _requestingPermission = true);
    try {
      final granted = await StudyReminderService.instance
          .requestNotificationPermission();
      if (mounted) {
        setState(() {
          _notificationsGranted = granted;
          _requestingPermission = false;
        });
        if (granted) {
          final service = StudyReminderService.instance;
          await service.save(
            StudyReminder(
              enabled: true,
              hour: service.settings.hour,
              minute: service.settings.minute,
              weekdays: service.settings.weekdays.isEmpty
                  ? const {1, 2, 3, 4, 5, 6, 7}
                  : service.settings.weekdays,
            ),
          );
        }
      }
    } catch (_) {
      if (mounted) {
        setState(() => _requestingPermission = false);
      }
    }
  }

  Future<void> _complete() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      final settings = await AppSettings.getInstance();

      await settings.setBool('welcome_seen', true);
      // Marca a oferta da IA como vista para evitar qualquer popup aleatório durante o estudo
      await settings.setBool('local_ai_offer_seen', true);
    } finally {
      if (mounted) {
        Navigator.of(context).pop();
        if (_openAiSetup) {
          Navigator.of(
            context,
          ).push(MaterialPageRoute(builder: (_) => const LocalAiPage()));
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final size = MediaQuery.sizeOf(context);

    return Dialog(
      backgroundColor: colors.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      clipBehavior: Clip.antiAlias,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 600,
          maxHeight: size.height * 0.9,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Cabeçalho com ícone e boas-vindas
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
              decoration: BoxDecoration(
                color: colors.primary.withValues(alpha: .08),
                border: Border(
                  bottom: BorderSide(
                    color: colors.outlineVariant.withValues(alpha: .3),
                  ),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [colors.primary, colors.tertiary],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: colors.primary.withValues(alpha: .3),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.auto_stories_rounded,
                      color: Colors.white,
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Bem-vindo ao LearnLoop',
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Estudos autônomos, inteligentes e 100% offline.',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Corpo com rolagem contendo os destaques, permissões e aviso de IA
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 1. Apresentação do aplicativo
                    Text(
                      'O que você encontra aqui:',
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: colors.primary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _FeatureTile(
                      icon: Icons.alt_route_rounded,
                      title: 'Trilhas de Estudo (StudyFlows)',
                      subtitle:
                          'Mais de 25 áreas e 220 temas organizados por níveis com metas claras para seu aprendizado.',
                      color: colors.primary,
                    ),
                    const SizedBox(height: 10),
                    _FeatureTile(
                      icon: Icons.fact_check_outlined,
                      title: 'Exercícios com Gabarito Inteligente',
                      subtitle:
                          'Pratique com resolução comentada, gabarito oficial e ganhe XP para subir até o Nível 50.',
                      color: colors.secondary,
                    ),
                    const SizedBox(height: 10),
                    _FeatureTile(
                      icon: Icons.psychology_alt_outlined,
                      title: 'Flashcards e Resumos Didáticos',
                      subtitle:
                          'Memorização ativa por repetição espaçada e biblioteca de leitura de fontes confiáveis.',
                      color: colors.tertiary,
                    ),
                    const SizedBox(height: 10),
                    _FeatureTile(
                      icon: Icons.play_lesson_outlined,
                      title: 'Aulas: playlist e arquivos',
                      subtitle:
                          'Na aba Estudar, a playlist de vídeos do YouTube fica separada dos seus arquivos de aula.',
                      color: colors.secondary,
                    ),
                    const SizedBox(height: 10),
                    _FeatureTile(
                      icon: Icons.lock_outline_rounded,
                      title: '100% Privado e Offline',
                      subtitle:
                          'Sem cadastros, sem rastreadores. Todos os seus dados ficam salvos apenas neste dispositivo.',
                      color: colors.primary,
                    ),

                    const SizedBox(height: 24),
                    const Divider(height: 1),
                    const SizedBox(height: 20),

                    // 2. Permissão de Lembretes e Notificações
                    Text(
                      'Notificações e Lembretes',
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: colors.primary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: colors.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: colors.outlineVariant.withValues(alpha: .35),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.notifications_active_outlined,
                                color: colors.primary,
                                size: 22,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'Lembretes diários de estudo',
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Ative as notificações para receber alertas no horário planejado e um reforço 30 minutos depois, mantendo sua ofensiva diária de estudos sempre ativa.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                              height: 1.45,
                            ),
                          ),
                          const SizedBox(height: 12),
                          if (_notificationsGranted)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: colors.secondary.withValues(alpha: .12),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.check_circle_rounded,
                                    size: 18,
                                    color: colors.secondary,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Lembretes ativos (no horário e 30 min depois)',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: colors.secondary,
                                    ),
                                  ),
                                ],
                              ),
                            )
                          else
                            FilledButton.tonalIcon(
                              onPressed: _requestingPermission
                                  ? null
                                  : _requestNotificationPermission,
                              icon: _requestingPermission
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Icon(
                                      Icons.notification_add_outlined,
                                      size: 18,
                                    ),
                              label: Text(
                                _requestingPermission
                                    ? 'Solicitando…'
                                    : 'Ativar lembretes e notificações',
                              ),
                            ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),
                    const Divider(height: 1),
                    const SizedBox(height: 20),

                    // 4. IA Local (Gemma 4 E2B) e Aviso de Download
                    Text(
                      'Inteligência Artificial Local',
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: colors.primary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: colors.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: colors.outlineVariant.withValues(alpha: .35),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.psychology_outlined,
                                color: colors.secondary,
                                size: 22,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'Gemma 4 E2B Integrado',
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: colors.secondary.withValues(
                                    alpha: .15,
                                  ),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  'Opcional',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: colors.secondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'O LearnLoop pode utilizar o modelo Gemma 4 E2B executando diretamente no seu aparelho para remodelar apostilas, gerar resumos aprofundados e responder dúvidas sem depender de servidores externos.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                              height: 1.45,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: colors.tertiary.withValues(alpha: .08),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: colors.tertiary.withValues(alpha: .25),
                              ),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  Icons.info_outline_rounded,
                                  size: 18,
                                  color: colors.tertiary,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    'Aviso de download: O modelo tem entre 1,5 GB e 2,5 GB. Nenhum download acontece sem o seu consentimento explícito. Você pode estudar normalmente sem ele e baixá-lo quando desejar em Configurações.',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      height: 1.4,
                                      color: colors.onSurface,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          Material(
                            color: Colors.transparent,
                            child: CheckboxListTile(
                              contentPadding: EdgeInsets.zero,
                              dense: true,
                              controlAffinity: ListTileControlAffinity.leading,
                              value: _openAiSetup,
                              onChanged: (val) =>
                                  setState(() => _openAiSetup = val ?? false),
                              title: const Text(
                                'Desejo ir para a instalação da IA local ao concluir',
                                style: TextStyle(fontSize: 13.5),
                              ),
                            ),
                          ),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: TextButton.icon(
                              onPressed: () {
                                Navigator.of(context).pop();
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => const LocalAiPage(),
                                  ),
                                );
                              },
                              icon: const Icon(
                                Icons.file_open_outlined,
                                size: 16,
                              ),
                              label: const Text(
                                'Já possui o modelo baixado? Indicar arquivo local',
                                style: TextStyle(fontSize: 12.5),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Rodapé com botão principal para começar
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              decoration: BoxDecoration(
                color: colors.surface,
                border: Border(
                  top: BorderSide(
                    color: colors.outlineVariant.withValues(alpha: .3),
                  ),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Tudo pronto para sua rotina de estudos!',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  FilledButton.icon(
                    onPressed: _saving ? null : _complete,
                    icon: _saving
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.arrow_forward_rounded, size: 18),
                    label: const Text('Começar a Estudar'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FeatureTile extends StatelessWidget {
  const _FeatureTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.outlineVariant.withValues(alpha: .3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: color.withValues(alpha: .12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 20, color: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
