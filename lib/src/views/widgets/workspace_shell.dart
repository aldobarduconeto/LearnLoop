import 'package:flutter/material.dart';
import 'package:window_manager/window_manager.dart';

import 'desktop_window_frame.dart';

class WorkspaceDestination {
  const WorkspaceDestination(this.label, this.description, this.icon);
  final String label, description;
  final IconData icon;
}

const workspaceDestinations = [
  WorkspaceDestination(
    'Início',
    'Seus temas e sua próxima conquista.',
    Icons.home_rounded,
  ),
  WorkspaceDestination(
    'Estudar',
    'Pratique, revise e assista às aulas no seu ritmo.',
    Icons.auto_stories_rounded,
  ),
  WorkspaceDestination(
    'Biblioteca',
    'Textos e podcasts salvos em um só lugar.',
    Icons.collections_bookmark_rounded,
  ),
  WorkspaceDestination(
    'Estatísticas',
    'Métricas de estudo, tempo e evolução.',
    Icons.insights_rounded,
  ),
  WorkspaceDestination(
    'Tutor IA',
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
          alpha: dark ? 0.20 : 0.40,
        );

        return Scaffold(
          drawer: rail ? null : _buildDrawer(context, dark, colors, dividerColor),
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
                                  ? RepaintBoundary(
                                      child: TickerMode(
                                        enabled: i == index,
                                        child: pages[i],
                                      ),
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
              : _buildBottomNav(context, dark, colors, dividerColor),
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
    final sidebarWidth = wide ? 248.0 : 76.0;

    return Container(
      width: sidebarWidth,
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(right: BorderSide(color: dividerColor, width: 1)),
      ),
      child: Column(
        children: [
          // Branding Header
          Padding(
            padding: EdgeInsets.fromLTRB(wide ? 18 : 12, 16, wide ? 18 : 12, 14),
            child: Row(
              mainAxisAlignment:
                  wide ? MainAxisAlignment.start : MainAxisAlignment.center,
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        colors.primary,
                        colors.primary.withValues(alpha: 0.82),
                      ],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: colors.primary.withValues(alpha: 0.28),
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
                  const SizedBox(width: 12),
                  Expanded(
                    child: Row(
                      children: [
                        Flexible(
                          child: Text(
                            'LearnLoop',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -0.4,
                                ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: colors.primary.withValues(
                              alpha: dark ? 0.22 : 0.12,
                            ),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            'AI',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: colors.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          Divider(color: dividerColor, height: 1),
          const SizedBox(height: 10),

          // Section Label (Wide only)
          if (wide)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'NAVEGAÇÃO',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                    color: colors.onSurfaceVariant.withValues(alpha: 0.7),
                  ),
                ),
              ),
            ),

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
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Tooltip(
                      message: dest.label,
                      child: InkWell(
                        onTap: () => onSelect(i),
                        borderRadius: BorderRadius.circular(12),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          width: 44,
                          height: 44,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: isSelected
                                ? colors.primary.withValues(
                                    alpha: dark ? 0.20 : 0.12,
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
                        duration: const Duration(milliseconds: 180),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 9.5,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? colors.primary.withValues(
                                  alpha: dark ? 0.16 : 0.10,
                                )
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(12),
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
                                      ? FontWeight.w600
                                      : FontWeight.w500,
                                  color: isSelected
                                      ? (dark
                                          ? const Color(0xFFF1F5F9)
                                          : colors.primary)
                                      : colors.onSurfaceVariant,
                                ),
                              ),
                            ),
                            if (isSelected)
                              Container(
                                width: 5,
                                height: 5,
                                decoration: BoxDecoration(
                                  color: colors.primary,
                                  shape: BoxShape.circle,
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

          // Bottom Shortcuts & Privacy indicator
          Divider(color: dividerColor, height: 1),
          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: wide ? 10 : 8,
              vertical: 8,
            ),
            child: Column(
              children: [
                if (wide)
                  _buildSidebarActionTile(
                    context: context,
                    icon: Icons.timer_outlined,
                    label: 'Foco Pomodoro',
                    colors: colors,
                    onTap: onFocus,
                  )
                else
                  IconButton(
                    tooltip: 'Sessão de foco Pomodoro',
                    icon: const Icon(Icons.timer_outlined, size: 20),
                    onPressed: onFocus,
                  ),
                const SizedBox(height: 2),
                if (wide)
                  _buildSidebarActionTile(
                    context: context,
                    icon: Icons.workspace_premium_outlined,
                    label: 'Níveis e conquistas',
                    colors: colors,
                    iconColor: const Color(0xFFF59E0B),
                    onTap: onLevels,
                  )
                else
                  IconButton(
                    tooltip: 'Níveis e conquistas',
                    icon: const Icon(
                      Icons.workspace_premium_outlined,
                      size: 20,
                      color: Color(0xFFF59E0B),
                    ),
                    onPressed: onLevels,
                  ),
                const SizedBox(height: 2),
                if (wide)
                  _buildSidebarActionTile(
                    context: context,
                    icon: Icons.tune_rounded,
                    label: 'Configurações',
                    colors: colors,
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
          if (wide)
            Container(
              margin: const EdgeInsets.fromLTRB(10, 0, 10, 10),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: colors.surfaceContainerLow,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: dividerColor),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.shield_outlined,
                    size: 14,
                    color: colors.primary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '100% Offline • IA Local',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: colors.onSurfaceVariant,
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

  Widget _buildSidebarActionTile({
    required BuildContext context,
    required IconData icon,
    required String label,
    required ColorScheme colors,
    required VoidCallback onTap,
    Color? iconColor,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          child: Row(
            children: [
              Container(
                width: 28,
                height: 28,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: colors.surfaceContainerHighest.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  icon,
                  size: 16,
                  color: iconColor ?? colors.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: colors.onSurface,
                  ),
                ),
              ),
            ],
          ),
        ),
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
    final desktop = usesDesktopWindowFrame;
    final showShortcuts = !desktop || maxWidth >= 480;

    final heading = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              destination.label,
              style: (desktop
                      ? Theme.of(context).textTheme.titleMedium
                      : Theme.of(context).textTheme.titleLarge)
                  ?.copyWith(
                fontWeight: FontWeight.w700,
                letterSpacing: -0.3,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            if (desktop && maxWidth >= 600) ...[
              const SizedBox(width: 10),
              Text(
                '•  ${destination.description}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: colors.onSurfaceVariant.withValues(alpha: 0.75),
                  fontSize: 12.5,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ],
          ],
        ),
        if (!desktop && maxHeight >= 520 && maxWidth >= 460)
          Text(
            destination.description,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: colors.onSurfaceVariant.withValues(alpha: 0.75),
              fontSize: 12,
            ),
          ),
      ],
    );

    return Container(
      padding: desktop
          ? EdgeInsets.fromLTRB(wide ? 20 : 12, 0, 6, 0)
          : EdgeInsets.symmetric(
              horizontal: wide ? 24 : 14,
              vertical: maxHeight < 500 ? 6 : 10,
            ),
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(bottom: BorderSide(color: dividerColor, width: 1)),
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
            if (!desktop) ...[
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  gradient: LinearGradient(
                    colors: [
                      colors.primary,
                      colors.primary.withValues(alpha: 0.8),
                    ],
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: Image.asset(
                  'assets/icons/learnloop_icon.png',
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(width: 10),
            ],
          ],
          Expanded(
            child: desktop
                ? DragToMoveArea(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 46),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: heading,
                      ),
                    ),
                  )
                : heading,
          ),
          if (showShortcuts) ...[
            Tooltip(
              message: 'Sessão de foco Pomodoro',
              child: IconButton.filledTonal(
                icon: const Icon(Icons.timer_outlined, size: 18),
                onPressed: onFocus,
                style: IconButton.styleFrom(
                  backgroundColor: colors.surfaceContainerHighest.withValues(
                    alpha: 0.6,
                  ),
                  foregroundColor: colors.onSurface,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 6),
            Tooltip(
              message: 'Conquistas e níveis',
              child: IconButton.filledTonal(
                icon: const Icon(Icons.workspace_premium_outlined, size: 18),
                onPressed: onLevels,
                style: IconButton.styleFrom(
                  backgroundColor: colors.surfaceContainerHighest.withValues(
                    alpha: 0.6,
                  ),
                  foregroundColor: const Color(0xFFF59E0B),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 6),
          ],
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
          if (desktop) ...[
            const SizedBox(width: 4),
            Container(width: 1, height: 18, color: dividerColor),
            const SizedBox(width: 4),
            const DesktopWindowControls(),
          ],
        ],
      ),
    );
  }

  Widget _buildBottomNav(
    BuildContext context,
    bool dark,
    ColorScheme colors,
    Color dividerColor,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(top: BorderSide(color: dividerColor, width: 1)),
        boxShadow: dark
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 8,
                  offset: const Offset(0, -2),
                ),
              ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 60,
          child: Row(
            children: [
              for (var i = 0; i < workspaceDestinations.length; i++)
                Expanded(
                  child: _buildBottomNavItem(
                    context,
                    i,
                    i == index,
                    workspaceDestinations[i],
                    colors,
                    dark,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBottomNavItem(
    BuildContext context,
    int destIndex,
    bool isSelected,
    WorkspaceDestination dest,
    ColorScheme colors,
    bool dark,
  ) {
    return InkWell(
      onTap: () => onSelect(destIndex),
      borderRadius: BorderRadius.circular(12),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 3.5),
            decoration: BoxDecoration(
              color: isSelected
                  ? colors.primary.withValues(alpha: dark ? 0.20 : 0.12)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              dest.icon,
              size: 21,
              color: isSelected ? colors.primary : colors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            dest.label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              color: isSelected ? colors.primary : colors.onSurfaceVariant,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildDrawer(
    BuildContext context,
    bool dark,
    ColorScheme colors,
    Color dividerColor,
  ) {
    return Drawer(
      backgroundColor: colors.surface,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(20, 48, 20, 20),
            decoration: BoxDecoration(
              color: colors.surfaceContainerLow,
              border: Border(bottom: BorderSide(color: dividerColor)),
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    gradient: LinearGradient(
                      colors: [
                        colors.primary,
                        colors.primary.withValues(alpha: 0.8),
                      ],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: colors.primary.withValues(alpha: 0.28),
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
                      Row(
                        children: [
                          Text(
                            'LearnLoop',
                            style: TextStyle(
                              color: colors.onSurface,
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.4,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: colors.primary.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              'AI',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: colors.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Aprendizado Inteligente Offline',
                        style: TextStyle(
                          color: colors.onSurfaceVariant,
                          fontSize: 11.5,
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
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                      color: colors.onSurfaceVariant.withValues(alpha: 0.7),
                    ),
                  ),
                ),
                for (var i = 0; i < workspaceDestinations.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 2.5),
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        color: i == index
                            ? colors.primary.withValues(
                                alpha: dark ? 0.18 : 0.10,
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
                          size: 21,
                        ),
                        title: Text(
                          workspaceDestinations[i].label,
                          style: TextStyle(
                            fontWeight:
                                i == index ? FontWeight.w600 : FontWeight.w500,
                            color: i == index ? colors.primary : null,
                            fontSize: 13.5,
                          ),
                        ),
                        subtitle: Text(
                          workspaceDestinations[i].description,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11.5,
                            color: colors.onSurfaceVariant.withValues(alpha: 0.75),
                          ),
                        ),
                        onTap: () {
                          Navigator.pop(context);
                          onSelect(i);
                        },
                      ),
                    ),
                  ),
                Divider(color: dividerColor, height: 20),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  child: Text(
                    'RECURSOS & FERRAMENTAS',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                      color: colors.onSurfaceVariant.withValues(alpha: 0.7),
                    ),
                  ),
                ),
                ListTile(
                  dense: true,
                  leading: const Icon(Icons.timer_outlined, size: 21),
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
                    size: 21,
                    color: Color(0xFFF59E0B),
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
                  leading: const Icon(Icons.refresh_rounded, size: 21),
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
                  leading: const Icon(Icons.tune_rounded, size: 21),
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
              border: Border.all(color: dividerColor),
            ),
            child: Row(
              children: [
                Icon(Icons.shield_outlined, size: 18, color: colors.primary),
                const SizedBox(width: 10),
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
