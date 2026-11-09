import 'package:flutter/material.dart';

class WorkspaceDestination {
  const WorkspaceDestination(this.label, this.description, this.icon);
  final String label, description;
  final IconData icon;
}

const workspaceDestinations = [
  WorkspaceDestination(
    'Início',
    'Seus temas e sua próxima conquista.',
    Icons.home_outlined,
  ),
  WorkspaceDestination(
    'Estudar',
    'Pratique, revise e assista às aulas no seu ritmo.',
    Icons.auto_stories_outlined,
  ),
  WorkspaceDestination(
    'Biblioteca',
    'Textos e podcasts salvos em um só lugar.',
    Icons.collections_bookmark_outlined,
  ),
  WorkspaceDestination(
    'Estatísticas',
    'Métricas de estudo, tempo e evolução.',
    Icons.insights_rounded,
  ),
  WorkspaceDestination(
    'Diagnóstico IA',
    'Diagnóstico pedagógico e tutor local offline.',
    Icons.auto_awesome_rounded,
  ),
];

class WorkspaceShell extends StatelessWidget {
  const WorkspaceShell({
    super.key,
    required this.index,
    required this.visited,
    required this.pages,
    required this.onSelect,
    required this.onSettings,
    required this.onLevels,
    required this.onRefresh,
    required this.onFocus,
    this.onStatistics,
    this.onAssistant,
  });

  final int index;
  final Set<int> visited;
  final List<Widget> pages;
  final ValueChanged<int> onSelect;
  final VoidCallback onSettings, onLevels, onRefresh, onFocus;
  final VoidCallback? onStatistics;
  final VoidCallback? onAssistant;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final colors = Theme.of(context).colorScheme;
        final dark = Theme.of(context).brightness == Brightness.dark;
        final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
        final wide = constraints.maxWidth >= 1020 && textScale < 1.6;
        final rail = constraints.maxWidth >= 720 && textScale < 1.6;
        final dividerColor = colors.outlineVariant.withValues(
          alpha: dark ? 0.25 : 0.45,
        );

        return Scaffold(
          drawer: rail ? null : _buildDrawer(context, dark, colors),
          body: SafeArea(
            child: Row(
              children: [
                if (rail)
                  _buildSidebar(
                    context: context,
                    wide: wide,
                    dark: dark,
                    colors: colors,
                    dividerColor: dividerColor,
                  ),
                Expanded(
                  child: Column(
                    children: [
                      _buildHeader(
                        context: context,
                        rail: rail,
                        wide: wide,
                        dark: dark,
                        colors: colors,
                        dividerColor: dividerColor,
                        maxHeight: constraints.maxHeight,
                        maxWidth: constraints.maxWidth,
                      ),
                      Expanded(
                        child: IndexedStack(
                          index: index,
                          children: [
                            for (var i = 0; i < pages.length; i++)
                              visited.contains(i)
                                  ? TickerMode(
                                      enabled: i == index,
                                      child: pages[i],
                                    )
                                  : const SizedBox.shrink(),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          bottomNavigationBar: rail
              ? null
              : Container(
                  decoration: BoxDecoration(
                    border: Border(top: BorderSide(color: dividerColor)),
                  ),
                  child: NavigationBar(
                    selectedIndex: index,
                    height: 62,
                    labelBehavior:
                        NavigationDestinationLabelBehavior.alwaysShow,
                    onDestinationSelected: onSelect,
                    destinations: [
                      for (final destination in workspaceDestinations)
                        NavigationDestination(
                          icon: Icon(destination.icon),
                          label: destination.label,
                        ),
                    ],
                  ),
                ),
        );
      },
    );
  }

  Widget _buildSidebar({
    required BuildContext context,
    required bool wide,
    required bool dark,
    required ColorScheme colors,
    required Color dividerColor,
  }) {
    final sidebarWidth = wide ? 230.0 : 76.0;

    return Container(
      width: sidebarWidth,
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(right: BorderSide(color: dividerColor)),
      ),
      child: Column(
        children: [
          // Branding Header
          Padding(
            padding: EdgeInsets.fromLTRB(wide ? 18 : 12, 18, wide ? 18 : 12, 16),
            child: Row(
              mainAxisAlignment:
                  wide ? MainAxisAlignment.start : MainAxisAlignment.center,
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    boxShadow: [
                      BoxShadow(
                        color: colors.primary.withValues(alpha: 0.25),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Image.asset(
                    'assets/icons/learnloop_icon.png',
                    fit: BoxFit.cover,
                  ),
                ),
                if (wide) ...[
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'LearnLoop',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.4,
                          ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          Divider(color: dividerColor, height: 1),
          const SizedBox(height: 10),

          // Navigation Destinations
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              itemCount: workspaceDestinations.length,
              itemBuilder: (context, i) {
                final isSelected = i == index;
                final dest = workspaceDestinations[i];

                if (!wide) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: Tooltip(
                      message: dest.label,
                      child: InkWell(
                        onTap: () => onSelect(i),
                        borderRadius: BorderRadius.circular(12),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 150),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? colors.primary.withValues(
                                    alpha: dark ? 0.18 : 0.12,
                                  )
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            dest.icon,
                            size: 22,
                            color: isSelected
                                ? colors.primary
                                : colors.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                  );
                }

                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2.5),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () => onSelect(i),
                      borderRadius: BorderRadius.circular(12),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? colors.primary.withValues(
                                  alpha: dark ? 0.18 : 0.12,
                                )
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(12),
                          border: isSelected
                              ? Border.all(
                                  color: colors.primary.withValues(
                                    alpha: dark ? 0.35 : 0.25,
                                  ),
                                  width: 1,
                                )
                              : null,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              dest.icon,
                              size: 20,
                              color: isSelected
                                  ? colors.primary
                                  : colors.onSurfaceVariant,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                dest.label,
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: isSelected
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: isSelected
                                      ? (dark
                                          ? const Color(0xFFF1F5F9)
                                          : colors.primary)
                                      : colors.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),

          // Bottom Shortcuts
          Divider(color: dividerColor, height: 1),
          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: wide ? 10 : 6,
              vertical: 8,
            ),
            child: Column(
              children: [
                if (wide)
                  ListTile(
                    dense: true,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    leading: const Icon(Icons.timer_outlined, size: 20),
                    title: const Text(
                      'Foco Pomodoro',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
                    ),
                    onTap: onFocus,
                  )
                else
                  IconButton(
                    tooltip: 'Sessão de foco',
                    icon: const Icon(Icons.timer_outlined, size: 20),
                    onPressed: onFocus,
                  ),
                if (wide)
                  ListTile(
                    dense: true,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    leading: const Icon(Icons.tune_rounded, size: 20),
                    title: const Text(
                      'Configurações',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
                    ),
                    onTap: onSettings,
                  )
                else
                  IconButton(
                    tooltip: 'Configurações',
                    icon: const Icon(Icons.tune_rounded, size: 20),
                    onPressed: onSettings,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader({
    required BuildContext context,
    required bool rail,
    required bool wide,
    required bool dark,
    required ColorScheme colors,
    required Color dividerColor,
    required double maxHeight,
    required double maxWidth,
  }) {
    final destination = workspaceDestinations[index];

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: wide ? 24 : 16,
        vertical: maxHeight < 500 ? 6 : 12,
      ),
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(bottom: BorderSide(color: dividerColor)),
      ),
      child: Row(
        children: [
          if (!rail) ...[
            Builder(
              builder: (drawerCtx) => IconButton(
                tooltip: 'Menu de navegação',
                icon: const Icon(Icons.menu_rounded, size: 22),
                onPressed: () => Scaffold.of(drawerCtx).openDrawer(),
              ),
            ),
            const SizedBox(width: 4),
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
              ),
              clipBehavior: Clip.antiAlias,
              child: Image.asset(
                'assets/icons/learnloop_icon.png',
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  destination.label,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (maxHeight >= 520 && maxWidth >= 460)
                  Text(
                    destination.description,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: colors.onSurfaceVariant,
                      fontSize: 12.5,
                    ),
                  ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Sessão de foco',
            icon: const Icon(Icons.timer_outlined, size: 20),
            onPressed: onFocus,
          ),
          IconButton(
            tooltip: 'Conquistas e níveis',
            icon: const Icon(Icons.workspace_premium_outlined, size: 20),
            onPressed: onLevels,
          ),
          PopupMenuButton<String>(
            tooltip: 'Mais opções',
            icon: const Icon(Icons.more_horiz_rounded, size: 20),
            onSelected: (value) {
              switch (value) {
                case 'refresh':
                  onRefresh();
                case 'settings':
                  onSettings();
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: 'refresh',
                child: ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.refresh_rounded),
                  title: Text('Atualizar biblioteca'),
                ),
              ),
              PopupMenuItem(
                value: 'settings',
                child: ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.tune_rounded),
                  title: Text('Configurações'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDrawer(BuildContext context, bool dark, ColorScheme colors) {
    return Drawer(
      backgroundColor: colors.surface,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(20, 48, 20, 20),
            decoration: BoxDecoration(
              color: colors.surfaceContainerLow,
              border: Border(
                bottom: BorderSide(
                  color: colors.outlineVariant.withValues(
                    alpha: dark ? 0.25 : 0.45,
                  ),
                ),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    boxShadow: [
                      BoxShadow(
                        color: colors.primary.withValues(alpha: 0.25),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Image.asset(
                    'assets/icons/learnloop_icon.png',
                    fit: BoxFit.cover,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'LearnLoop',
                        style: TextStyle(
                          color: colors.onSurface,
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.4,
                        ),
                      ),
                      Text(
                        'Aprendizado Inteligente & Offline',
                        style: TextStyle(
                          color: colors.onSurfaceVariant,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  child: Text(
                    'NAVEGAÇÃO PRINCIPAL',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ),
                for (var i = 0; i < workspaceDestinations.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 3),
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        color: i == index
                            ? colors.primary.withValues(
                                alpha: dark ? 0.18 : 0.12,
                              )
                            : Colors.transparent,
                      ),
                      child: ListTile(
                        dense: true,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        leading: Icon(
                          workspaceDestinations[i].icon,
                          color: i == index
                              ? colors.primary
                              : colors.onSurfaceVariant,
                          size: 22,
                        ),
                        title: Text(
                          workspaceDestinations[i].label,
                          style: TextStyle(
                            fontWeight:
                                i == index ? FontWeight.w700 : FontWeight.w500,
                            color: i == index ? colors.primary : null,
                            fontSize: 14,
                          ),
                        ),
                        subtitle: Text(
                          workspaceDestinations[i].description,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11.5,
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                        onTap: () {
                          Navigator.pop(context);
                          onSelect(i);
                        },
                      ),
                    ),
                  ),
                const Divider(height: 24),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  child: Text(
                    'RECURSOS & OPÇÕES',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ),
                ListTile(
                  dense: true,
                  leading: const Icon(Icons.timer_outlined, size: 22),
                  title: const Text('Sessão de foco Pomodoro'),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    onFocus();
                  },
                ),
                ListTile(
                  dense: true,
                  leading: const Icon(
                    Icons.workspace_premium_outlined,
                    size: 22,
                  ),
                  title: const Text('Conquistas e Níveis'),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    onLevels();
                  },
                ),
                ListTile(
                  dense: true,
                  leading: const Icon(Icons.refresh_rounded, size: 22),
                  title: const Text('Atualizar Biblioteca'),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    onRefresh();
                  },
                ),
                ListTile(
                  dense: true,
                  leading: const Icon(Icons.tune_rounded, size: 22),
                  title: const Text('Configurações'),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    onSettings();
                  },
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.all(12),
            margin: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: colors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: colors.outlineVariant.withValues(
                  alpha: dark ? 0.25 : 0.45,
                ),
              ),
            ),
            child: Row(
              children: [
                Icon(Icons.shield_outlined, size: 18, color: colors.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '100% Offline & Privado\nIA local Gemma 4 no aparelho',
                    style: TextStyle(
                      fontSize: 11,
                      color: colors.onSurfaceVariant,
                      height: 1.3,
                    ),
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
