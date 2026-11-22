import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';

class FocusSession extends StatefulWidget {
  const FocusSession({super.key})
      : title = 'Sessão de foco',
        presets = const [15, 25, 45],
        initialMinutes = 25;

  const FocusSession.oab({super.key})
      : title = 'Cronômetro de simulado',
        presets = const [30, 90, 300],
        initialMinutes = 90;

  final String title;
  final List<int> presets;
  final int initialMinutes;

  @override
  State<FocusSession> createState() => _FocusSessionState();
}

class _FocusSessionState extends State<FocusSession> {
  final _elapsed = Stopwatch();
  Timer? _ticker;
  late int _minutes = widget.initialMinutes;

  int get _secondsLeft =>
      (_minutes * 60 - _elapsed.elapsed.inSeconds).clamp(0, _minutes * 60);

  double get _progress {
    final total = _minutes * 60;
    if (total == 0) return 1.0;
    return (1.0 - (_secondsLeft / total)).clamp(0.0, 1.0);
  }

  void _toggle() {
    setState(() {
      if (_elapsed.isRunning) {
        _elapsed.stop();
        _ticker?.cancel();
        return;
      }
      if (_secondsLeft == 0) _elapsed.reset();
      _elapsed.start();
      _ticker = Timer.periodic(const Duration(milliseconds: 250), (timer) {
        setState(() {
          if (_secondsLeft == 0) {
            _elapsed.stop();
            timer.cancel();
          }
        });
      });
    });
  }

  void _reset(int minutes) {
    setState(() {
      _ticker?.cancel();
      _elapsed
        ..stop()
        ..reset();
      _minutes = minutes;
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final remaining = _secondsLeft;
    final minutes = (remaining ~/ 60).toString().padLeft(2, '0');
    final seconds = (remaining % 60).toString().padLeft(2, '0');
    final isRunning = _elapsed.isRunning;
    final isCompleted = remaining == 0;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        centerTitle: false,
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Card(
              elevation: dark ? 0 : 1,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
                side: BorderSide(
                  color: colors.outlineVariant.withValues(alpha: dark ? 0.35 : 0.6),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Presets
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: colors.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (final preset in widget.presets) ...[
                            ChoiceChip(
                              label: Text('$preset min'),
                              selected: preset == _minutes,
                              showCheckmark: false,
                              selectedColor: colors.primary,
                              labelStyle: TextStyle(
                                fontWeight: preset == _minutes
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: preset == _minutes
                                    ? colors.onPrimary
                                    : colors.onSurfaceVariant,
                              ),
                              onSelected: _elapsed.elapsed > Duration.zero || isRunning
                                  ? null
                                  : (_) => _reset(preset),
                            ),
                            if (preset != widget.presets.last)
                              const SizedBox(width: 4),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 36),

                    // Circular / Glowing Timer Display
                    SizedBox(
                      width: 220,
                      height: 220,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          SizedBox(
                            width: 220,
                            height: 220,
                            child: CircularProgressIndicator(
                              value: _progress,
                              strokeWidth: 8,
                              strokeCap: StrokeCap.round,
                              backgroundColor: colors.surfaceContainerHighest
                                  .withValues(alpha: dark ? 0.35 : 0.6),
                              valueColor: AlwaysStoppedAnimation<Color>(
                                isCompleted
                                    ? colors.secondary
                                    : isRunning
                                        ? colors.primary
                                        : colors.primary.withValues(alpha: 0.6),
                              ),
                            ),
                          ),
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                '$minutes:$seconds',
                                semanticsLabel:
                                    '${remaining ~/ 60} minutos e ${remaining % 60} segundos',
                                style: const TextStyle(
                                  fontSize: 48,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -1.5,
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                isCompleted
                                    ? '🎉 Concluído!'
                                    : isRunning
                                        ? 'Foco total'
                                        : 'Em pausa',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: isCompleted
                                      ? colors.secondary
                                      : colors.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 36),

                    // Controls
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        FilledButton.icon(
                          onPressed: _toggle,
                          icon: Icon(
                            isRunning
                                ? Icons.pause_rounded
                                : isCompleted
                                    ? Icons.replay_rounded
                                    : Icons.play_arrow_rounded,
                            size: 20,
                          ),
                          label: Text(
                            isRunning
                                ? 'Pausar'
                                : isCompleted
                                    ? 'Nova sessão'
                                    : remaining == _minutes * 60
                                        ? 'Iniciar'
                                        : 'Retomar',
                          ),
                          style: FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 24,
                              vertical: 14,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        OutlinedButton.icon(
                          onPressed: () => _reset(_minutes),
                          icon: const Icon(Icons.refresh_rounded, size: 18),
                          label: const Text('Zerar'),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 14,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
