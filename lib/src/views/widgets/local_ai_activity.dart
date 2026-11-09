import 'package:flutter/material.dart';
import '../../services/local_ai_service.dart';

class LocalAiActivity extends StatelessWidget {
  const LocalAiActivity({super.key, this.compact = false});
  final bool compact;
  @override
  Widget build(BuildContext context) {
    final ai = LocalAiService.instance;
    return ListenableBuilder(
      listenable: ai,
      builder: (context, _) {
        if (!ai.busy) return const SizedBox.shrink();
        Future<void> stop() async {
          try {
            await ai.stop();
          } catch (_) {
            if (context.mounted)
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                    'Não foi possível interromper a IA neste momento.',
                  ),
                ),
              );
          }
        }

        if (compact)
          return IconButton(
            tooltip: 'Interromper IA e preservar os originais',
            onPressed: stop,
            icon: const Icon(Icons.stop_circle_outlined),
          );
        return Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(ai.status),
              TextButton.icon(
                onPressed: stop,
                icon: const Icon(Icons.stop_rounded),
                label: const Text('Interromper IA e manter o original'),
              ),
            ],
          ),
        );
      },
    );
  }
}
