// ignore: unused_import
import 'local_ai_page.dart';
import 'local_ai_settings_page.dart';
import '../services/app_data_paths.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/app_preferences.dart';
import '../services/learning_progress.dart';
import 'widgets/lan_sync_settings.dart';
import 'widgets/study_reminder_settings.dart';
import 'statistics_page.dart';

class Settings extends ConsumerStatefulWidget {
  const Settings({super.key});
  @override
  ConsumerState<Settings> createState() => _SettingsState();
}

class _SettingsState extends ConsumerState<Settings> {
  bool _busy = false;
  static const _languages = [
    'Português',
    'Inglês',
    'Espanhol',
    'Francês',
    'Alemão',
    'Italiano',
    'Japonês',
    'Chinês',
    'Coreano',
    'Russo',
  ];

  void _message(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _run(Future<void> Function() action, [String? success]) async {
    setState(() => _busy = true);
    try {
      await action();
      if (success != null) _message(success);
    } catch (_) {
      _message('Não foi possível concluir. Tente novamente.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<bool> _confirm(String title, String description) async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(title),
          content: Text(description),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Confirmar'),
            ),
          ],
        ),
      ) ??
      false;

  Widget _section(
    IconData icon,
    String title,
    String subtitle,
    List<Widget> children,
  ) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: colors.primaryContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: colors.onPrimaryContainer),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        style: TextStyle(color: colors.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            ...children,
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final prefs = ref.watch(appPreferencesProvider);
    final colors = Theme.of(context).colorScheme;
    if (!prefs.ready) {
      return Scaffold(
        appBar: AppBar(title: const Text('Configurações')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Configurações')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1040),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Align(
                    alignment: Alignment.centerRight,
                    child: Chip(
                      avatar: Icon(
                        Icons.check_circle_outline,
                        size: 18,
                        color: colors.primary,
                      ),
                      label: const Text('Preferências salvas automaticamente'),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.auto_awesome_outlined),
                      title: const Text('IA local · Gemma 4 E2B'),
                      subtitle: const Text(
                        'Download do modelo, indicação de arquivo local e aceleração (GPU / CPU / NPU).',
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const LocalAiSettingsPage(),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (prefs.error != null) ...[
                    Text(prefs.error!, style: TextStyle(color: colors.error)),
                    TextButton(
                      onPressed: prefs.load,
                      child: const Text('Tentar novamente'),
                    ),
                  ],
                  _section(
                    Icons.palette_outlined,
                    'Aparência',
                    'Escolha o visual que combina com você.',
                    [
                      LayoutBuilder(
                        builder: (context, constraints) => Wrap(
                          spacing: 12,
                          runSpacing: 12,
                          children: [
                            for (final mode in AppThemeMode.values)
                              SizedBox(
                                width: constraints.maxWidth < 600
                                    ? (constraints.maxWidth - 12) / 2
                                    : (constraints.maxWidth - 36) / 4,
                                child: _themeOption(mode, prefs),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'O modo Sistema acompanha a aparência do seu dispositivo.',
                        style: TextStyle(color: colors.onSurfaceVariant),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  _section(
                    Icons.accessibility_new_rounded,
                    'Acessibilidade',
                    'Mais conforto para ler e navegar.',
                    [
                      Row(
                        children: [
                          const Expanded(child: Text('Tamanho do texto')),
                          Text('${(prefs.textScale * 100).round()}%'),
                        ],
                      ),
                      Slider(
                        value: prefs.textScale,
                        min: .85,
                        max: 1.4,
                        divisions: 11,
                        label: '${(prefs.textScale * 100).round()}%',
                        onChanged: _busy
                            ? null
                            : (v) => _run(() => prefs.update(scale: v)),
                      ),
                      const Divider(height: 32),
                      SwitchListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Reduzir animações'),
                        subtitle: const Text(
                          'Diminui as transições de aparência do aplicativo.',
                        ),
                        value: prefs.reduceMotion,
                        onChanged: _busy
                            ? null
                            : (v) => _run(() => prefs.update(motion: v)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  _section(
                    Icons.school_outlined,
                    'Conteúdo e aprendizado',
                    'Defina suas preferências de estudo.',
                    [
                      DropdownButtonFormField<String>(
                        initialValue: _languages.contains(prefs.language)
                            ? prefs.language
                            : 'Português',
                        key: ValueKey(prefs.language),
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Idioma padrão dos materiais',
                          prefixIcon: Icon(Icons.translate),
                        ),
                        items: _languages
                            .map(
                              (v) => DropdownMenuItem(value: v, child: Text(v)),
                            )
                            .toList(),
                        onChanged: _busy
                            ? null
                            : (v) {
                                if (v != null)
                                  _run(() => prefs.update(contentLanguage: v));
                              },
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Usado como seleção inicial na criação de materiais. A interface permanece em português.',
                        style: TextStyle(color: colors.onSurfaceVariant),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  _section(
                    Icons.psychology_rounded,
                    'Memória Muscular & Estatísticas',
                    'Controle a persistência das respostas e visualize métricas pedagógicas.',
                    [
                      SwitchListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        secondary: Icon(
                          Icons.fitness_center_rounded,
                          color: prefs.muscleMemory
                              ? colors.primary
                              : colors.onSurfaceVariant,
                        ),
                        title: const Text('Memória Muscular de Exercícios'),
                        subtitle: Text(
                          prefs.muscleMemory
                              ? 'Ativada: mantém o histórico de acertos e erros, destaca os dominados e reseta automaticamente as questões erradas para você praticar de novo.'
                              : 'Desativada: ao fechar o aplicativo, todas as opções selecionadas são desmarcadas para que você recomece livremente.',
                          style: TextStyle(
                            color: colors.onSurfaceVariant,
                            fontSize: 12.5,
                          ),
                        ),
                        value: prefs.muscleMemory,
                        onChanged: _busy
                            ? null
                            : (val) async {
                                await _run(
                                  () => prefs.update(muscleMemory: val),
                                  val
                                      ? 'Memória Muscular ativada: acertos salvos e erros resetados para treino.'
                                      : 'Memória Muscular desativada: seleções serão limpas ao fechar.',
                                );
                                await ref
                                    .read(learningProgressProvider)
                                    .cleanOrResetExerciseSelections(
                                      muscleMemory: val,
                                    );
                              },
                      ),
                      const Divider(height: 24),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.insights_rounded),
                        title: const Text(
                          'Estatísticas de Desempenho (1 semana a 1 ano)',
                        ),
                        subtitle: const Text(
                          'Visualize gráficos de retenção e gere relatórios processados 100% localmente pela IA instalada.',
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const StatisticsPage(),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  _section(
                    Icons.notifications_active_outlined,
                    'Lembretes de estudo',
                    'Reserve um momento para continuar aprendendo.',
                    [const StudyReminderSettings()],
                  ),
                  const SizedBox(height: 20),
                  _section(
                    Icons.sync,
                    'Sincronização entre dispositivos',
                    'Continue seus estudos em outro dispositivo da mesma rede.',
                    [const LanSyncSettings()],
                  ),
                  const SizedBox(height: 20),
                  _section(
                    Icons.shield_outlined,
                    'Dados e privacidade',
                    'Transparência sobre suas informações.',
                    [
                      const ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(Icons.devices_outlined),
                        title: Text('Armazenamento local'),
                        subtitle: Text(
                          'Materiais, apostilas, preferências e progresso usam SharedPreferencesAsync no armazenamento privado da plataforma. Após confirmar a migração, os arquivos do banco anterior são excluídos.',
                        ),
                      ),
                      FutureBuilder(
                        future: AppDataPaths.directory,
                        builder: (context, snapshot) => ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.folder_outlined),
                          title: const Text('Pasta auxiliar da WebView'),
                          subtitle: SelectableText(
                            snapshot.data?.path ??
                                (snapshot.hasError
                                    ? 'Não foi possível localizar a pasta.'
                                    : 'Carregando…'),
                          ),
                        ),
                      ),
                      const ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(Icons.public_outlined),
                        title: Text('Serviços de conteúdo'),
                        subtitle: Text(
                          'As buscas consultam Toda Matéria, Estuda.com, Unesp Aberta, Kultivi, MIT OpenCourseWare, Brasil Escola, Mundo Educação, Só Matemática, InfoEscola, YouTube e o catálogo de podcasts da Apple. Os áudios vêm dos feeds dos produtores. É necessária uma conexão com a internet.',
                        ),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: _busy
                            ? null
                            : () async {
                                if (!await _confirm(
                                  'Restaurar preferências?',
                                  'O tema, o tamanho do texto, as animações e o idioma voltarão ao padrão. Seus materiais e a chave de API serão preservados.',
                                ))
                                  return;
                                if (!mounted) return;
                                await _run(
                                  prefs.reset,
                                  'Preferências restauradas.',
                                );
                              },
                        icon: const Icon(Icons.settings_backup_restore),
                        label: const Text('Restaurar preferências'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  _section(
                    Icons.info_outline,
                    'Sobre o LearnLoop',
                    'Um pouco, todos os dias.',
                    [
                      const Text(
                        'LearnLoop · versão 1.0.0',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Organize seus estudos com fluxos, vídeos, resumos, exercícios e flashcards.',
                      ),
                      const SizedBox(height: 12),
                      TextButton.icon(
                        onPressed: () => showLicensePage(
                          context: context,
                          applicationName: 'LearnLoop',
                          applicationVersion: '1.0.0',
                        ),
                        icon: const Icon(Icons.description_outlined),
                        label: const Text('Licenças de código aberto'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _themeOption(AppThemeMode mode, AppPreferences prefs) {
    final selected = prefs.appTheme == mode;
    final colors = Theme.of(context).colorScheme;
    final label = mode.label;
    final icon = mode.icon;
    return Semantics(
      selected: selected,
      child: OutlinedButton(
        onPressed: _busy ? null : () => _run(() => prefs.update(theme: mode)),
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.all(16),
          backgroundColor: selected ? colors.primaryContainer : null,
          foregroundColor: selected
              ? colors.onPrimaryContainer
              : colors.onSurface,
          side: BorderSide(
            color: selected ? colors.primary : colors.outlineVariant,
            width: selected ? 2 : 1,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child: Column(
          children: [
            Icon(icon, size: 28),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  label,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                if (selected) ...[
                  const SizedBox(width: 6),
                  Icon(
                    Icons.check_circle_rounded,
                    size: 16,
                    color: colors.primary,
                  ),
                ],
              ],
            ),
            const SizedBox(height: 4),
            Text(
              mode.description,
              textAlign: TextAlign.center,
              maxLines: 2,
              style: TextStyle(fontSize: 11, color: colors.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}
