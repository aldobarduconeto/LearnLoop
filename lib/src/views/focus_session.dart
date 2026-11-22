import 'dart:async';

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
    final remaining = _secondsLeft;
    final minutes = (remaining ~/ 60).toString().padLeft(2, '0');
    final seconds = (remaining % 60).toString().padLeft(2, '0');
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 8,
                      children: [
                        for (final preset in widget.presets)
                          ChoiceChip(
                            label: Text('$preset min'),
                            selected: preset == _minutes,
                            onSelected:
                                _elapsed.elapsed > Duration.zero ||
                                    _elapsed.isRunning
                                ? null
                                : (_) => _reset(preset),
                          ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    Text(
                      '$minutes:$seconds',
                      semanticsLabel:
                          '${remaining ~/ 60} minutos e ${remaining % 60} segundos',
                      style: Theme.of(context).textTheme.displayMedium,
                    ),
                    const SizedBox(height: 16),
                    LinearProgressIndicator(
                      value: 1 - remaining / (_minutes * 60),
                      semanticsLabel: 'Progresso da sessão de foco',
                    ),
                    if (remaining == 0)
                      Padding(
                        padding: const EdgeInsets.only(top: 16),
                        child: Semantics(
                          liveRegion: true,
                          child: const Text('Sessão concluída!'),
                        ),
                      ),
                    const SizedBox(height: 24),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 12,
                      runSpacing: 8,
                      children: [
                        FilledButton(
                          onPressed: _toggle,
                          child: Text(
                            _elapsed.isRunning
                                ? 'Pausar'
                                : remaining == 0
                                ? 'Iniciar nova sessão'
                                : remaining == _minutes * 60
                                ? 'Iniciar'
                                : 'Retomar',
                          ),
                        ),
                        OutlinedButton(
                          onPressed: () => _reset(_minutes),
                          child: const Text('Zerar'),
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
