import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/study_reminder.dart';
import '../../services/study_reminder_service.dart';

class StudyReminderSettings extends ConsumerWidget {
  const StudyReminderSettings({super.key});
  static const _days = ['Seg', 'Ter', 'Qua', 'Qui', 'Sex', 'Sáb', 'Dom'];
  Future<void> _run(
    BuildContext context,
    Future<void> Function() action,
  ) async {
    try {
      await action();
    } catch (e) {
      if (context.mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceFirst('Bad state: ', ''))),
        );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final service = ref.watch(studyReminderProvider);
    final value = service.settings;
    if (!service.ready) return const LinearProgressIndicator();
    final locked = service.busy || !service.supported;
    final followUpMinute = (value.minute + 30) % 60;
    final followUpHour = (value.hour + (value.minute + 30) ~/ 60) % 24;
    final followUpTime = TimeOfDay(hour: followUpHour, minute: followUpMinute);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (service.supported && !service.hasPermission)
          Container(
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Theme.of(context)
                  .colorScheme
                  .primaryContainer
                  .withValues(alpha: .3),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: Theme.of(context)
                    .colorScheme
                    .primary
                    .withValues(alpha: .3),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.notifications_active_outlined,
                  color: Theme.of(context).colorScheme.primary,
                  size: 22,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'As notificações ainda não foram autorizadas no sistema.',
                    style: TextStyle(
                      fontSize: 13,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton.tonal(
                  onPressed: locked
                      ? null
                      : () => _run(
                            context,
                            service.requestNotificationPermission,
                          ),
                  child: const Text('Autorizar'),
                ),
              ],
            ),
          ),
        SwitchListTile.adaptive(
          contentPadding: EdgeInsets.zero,
          title: const Text('Lembrar de estudar'),
          subtitle: const Text(
            'Receba avisos no horário combinado e um segundo lembrete 30 minutos depois.',
          ),
          value: service.supported && value.enabled,
          onChanged: locked
              ? null
              : (enabled) => _run(
                  context,
                  () => service.save(
                    StudyReminder(
                      enabled: enabled,
                      hour: value.hour,
                      minute: value.minute,
                      weekdays: value.weekdays,
                    ),
                  ),
                ),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          icon: const Icon(Icons.schedule),
          label: Text(
            'Horário: ${TimeOfDay(hour: value.hour, minute: value.minute).format(context)} (reforço às ${followUpTime.format(context)})',
          ),
          onPressed: locked
              ? null
              : () async {
                  final time = await showTimePicker(
                    context: context,
                    initialTime: TimeOfDay(
                      hour: value.hour,
                      minute: value.minute,
                    ),
                  );
                  if (time == null || !context.mounted) return;
                  await _run(
                    context,
                    () => service.save(
                      StudyReminder(
                        enabled: value.enabled,
                        hour: time.hour,
                        minute: time.minute,
                        weekdays: value.weekdays,
                      ),
                    ),
                  );
                },
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (var i = 0; i < 7; i++)
              FilterChip(
                label: Text(_days[i]),
                selected: value.weekdays.contains(i + 1),
                onSelected: locked
                    ? null
                    : (selected) {
                        final days = {...value.weekdays};
                        if (selected) {
                          days.add(i + 1);
                        } else {
                          days.remove(i + 1);
                        }
                        if (days.isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Mantenha pelo menos um dia selecionado.',
                              ),
                            ),
                          );
                          return;
                        }
                        _run(
                          context,
                          () => service.save(
                            StudyReminder(
                              enabled: value.enabled,
                              hour: value.hour,
                              minute: value.minute,
                              weekdays: days,
                            ),
                          ),
                        );
                      },
              ),
          ],
        ),
        const SizedBox(height: 16),
        Text(
          service.status,
          style: TextStyle(
            color: service.error == null
                ? Theme.of(context).colorScheme.onSurfaceVariant
                : Theme.of(context).colorScheme.error,
          ),
        ),
        if (service.windows)
          const Padding(
            padding: EdgeInsets.only(top: 8),
            child: Text(
              'No Windows, a agenda cobre os próximos 56 dias e é renovada ao abrir o LearnLoop. O computador precisa estar ligado para exibir o aviso.',
            ),
          ),
        if (service.supported)
          const Padding(
            padding: EdgeInsets.only(top: 8),
            child: Text(
              'As permissões, o modo Não Perturbe e a economia de bateria do sistema podem afetar a entrega. O horário no Android é aproximado para poupar bateria.',
            ),
          ),
        const SizedBox(height: 12),
        TextButton.icon(
          onPressed: locked ? null : () => _run(context, service.test),
          icon: const Icon(Icons.notifications_active_outlined),
          label: const Text('Testar notificação'),
        ),
        if (service.busy) const LinearProgressIndicator(),
      ],
    );
  }
}
