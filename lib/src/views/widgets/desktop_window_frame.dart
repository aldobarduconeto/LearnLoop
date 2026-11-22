import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:window_manager/window_manager.dart';

bool get usesDesktopWindowFrame =>
    !kIsWeb &&
    switch (defaultTargetPlatform) {
      TargetPlatform.windows ||
      TargetPlatform.linux ||
      TargetPlatform.macOS => true,
      _ => false,
    };

class DesktopWindowFrame extends StatelessWidget {
  const DesktopWindowFrame({
    super.key,
    required this.child,
    this.integrated = false,
  });

  final Widget child;
  final bool integrated;

  static Widget wrap(
    BuildContext context,
    Widget? child, {
    bool integrated = false,
  }) {
    if (!usesDesktopWindowFrame) return child!;

    // The window controls sit above the Navigator and need an overlay for tooltips.
    return Overlay.wrap(
      child: DesktopWindowFrame(child: child!, integrated: integrated),
    );
  }

  @override
  Widget build(BuildContext context) {
    return VirtualWindowFrame(
      child: Column(
        children: [
          if (integrated)
            const SizedBox.shrink()
          else
            Material(
              color: Theme.of(context).colorScheme.surfaceContainerLow,
              child: const SizedBox(
                height: 32,
                child: Row(
                  children: [
                    Expanded(child: DragToMoveArea(child: SizedBox.expand())),
                    DesktopWindowControls(),
                    SizedBox(width: 6),
                  ],
                ),
              ),
            ),
          Expanded(child: child),
        ],
      ),
    );
  }
}

class DesktopWindowControls extends StatefulWidget {
  const DesktopWindowControls({super.key});

  @override
  State<DesktopWindowControls> createState() => _DesktopWindowControlsState();
}

class _DesktopWindowControlsState extends State<DesktopWindowControls>
    with WindowListener {
  bool _maximized = false;
  int _windowStateRevision = 0;

  @override
  void initState() {
    super.initState();
    windowManager.addListener(this);
    _syncMaximized();
  }

  @override
  void dispose() {
    windowManager.removeListener(this);
    super.dispose();
  }

  Future<void> _syncMaximized() async {
    final revision = ++_windowStateRevision;
    final maximized = await windowManager.isMaximized();
    if (mounted &&
        revision == _windowStateRevision &&
        maximized != _maximized) {
      setState(() => _maximized = maximized);
    }
  }

  @override
  void onWindowMaximize() => _syncMaximized();

  @override
  void onWindowUnmaximize() => _syncMaximized();

  @override
  void onWindowResized() => _syncMaximized();

  Future<void> _toggleMaximized() async {
    if (await windowManager.isMaximized()) {
      await windowManager.unmaximize();
    } else {
      await windowManager.maximize();
    }
    if (mounted) await _syncMaximized();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _button('Minimizar', Icons.remove_rounded, windowManager.minimize),
        _button(
          _maximized ? 'Restaurar tamanho' : 'Maximizar',
          _maximized ? Icons.filter_none_rounded : Icons.crop_square_rounded,
          _toggleMaximized,
        ),
        _button(
          'Fechar',
          Icons.close_rounded,
          windowManager.close,
          close: true,
        ),
      ],
    );
  }

  Widget _button(
    String label,
    IconData icon,
    VoidCallback action, {
    bool close = false,
  }) {
    final colors = Theme.of(context).colorScheme;
    return SizedBox(
      width: 36,
      height: 28,
      child: IconButton(
        tooltip: label,
        onPressed: action,
        icon: Icon(icon, size: 16),
        style: IconButton.styleFrom(
          padding: EdgeInsets.zero,
          minimumSize: Size.zero,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          foregroundColor: colors.onSurfaceVariant,
          overlayColor: close ? colors.error : colors.primary,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      ),
    );
  }
}
