import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'app_settings.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import '../models/study_reminder.dart';

final studyReminderProvider = ChangeNotifierProvider(
  (ref) => StudyReminderService.instance,
);

/// Native OS scheduling keeps reminders alive without a Dart timer or open UI.
class StudyReminderService extends ChangeNotifier with WidgetsBindingObserver {
  StudyReminderService({FlutterLocalNotificationsPlugin? notifications})
    : _notifications = notifications ?? FlutterLocalNotificationsPlugin() {
    WidgetsBinding.instance.addObserver(this);
    loaded = _load();
  }

  static final StudyReminderService instance = StudyReminderService();
  final FlutterLocalNotificationsPlugin _notifications;
  late final Future<void> loaded;
  static const storageKey = 'study_reminder_v1';
  static bool _timezoneReady = false;
  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'study_reminders_v1',
      'Lembretes de estudo',
      channelDescription: 'Lembretes nos dias e horário escolhidos por você.',
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
    ),
    iOS: DarwinNotificationDetails(
      presentAlert: true,
      presentSound: true,
      presentBadge: false,
    ),
    macOS: DarwinNotificationDetails(
      presentAlert: true,
      presentSound: true,
      presentBadge: false,
    ),
    windows: WindowsNotificationDetails(),
  );
  StudyReminder settings = const StudyReminder();
  bool ready = false, busy = false, _initialized = false, _disposed = false;
  bool hasPermission = false;
  String? error;
  String timezone = '';
  int scheduledCount = 0, openStudyRequest = 0;
  bool get supported =>
      true &&
      const {
        TargetPlatform.android,
        TargetPlatform.iOS,
        TargetPlatform.macOS,
        TargetPlatform.windows,
      }.contains(defaultTargetPlatform);
  bool get windows => defaultTargetPlatform == TargetPlatform.windows;
  String get status => !supported
      ? 'Lembretes com o aplicativo fechado não estão disponíveis nesta plataforma.'
      : error ??
            (settings.enabled
                ? 'Lembretes ativos: $scheduledCount avisos agendados (no horário e 30 min depois). Fuso: $timezone.'
                : 'Ative para receber lembretes no horário e 30 minutos depois.');
  void _notify() {
    if (!_disposed) notifyListeners();
  }

  String _messageFor(Object error) =>
      error is StateError || error is ArgumentError
      ? error
            .toString()
            .replaceFirst('Bad state: ', '')
            .replaceFirst('Invalid argument(s): ', '')
      : 'Não foi possível preparar os lembretes. Verifique as permissões do sistema e tente novamente.';

  Future<void> _initialize() async {
    if (_initialized || !supported) return;
    final initialized = await _notifications.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_stat_study'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
        macOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
        windows: WindowsInitializationSettings(
          appName: 'LearnLoop',
          appUserModelId: 'LearnLoop.Desktop.Study',
          guid: 'a8c56d30-bcb2-4d60-940a-60d204352294',
        ),
      ),
      onDidReceiveNotificationResponse: (_) {
        openStudyRequest++;
        _notify();
      },
    );
    if (initialized != true)
      throw StateError(
        'Não foi possível iniciar as notificações neste dispositivo.',
      );
    _initialized = true;
    final launch = await _notifications.getNotificationAppLaunchDetails();
    if (launch?.didNotificationLaunchApp == true) {
      openStudyRequest++;
      _notify();
    }
  }

  Future<bool> _permission({bool request = false}) async {
    final android = _notifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android != null)
      return (request
              ? await android.requestNotificationsPermission()
              : await android.areNotificationsEnabled()) ??
          false;
    final ios = _notifications
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    if (ios != null)
      return request
          ? (await ios.requestPermissions(
                  alert: true,
                  sound: true,
                  badge: false,
                ) ??
                false)
          : (await ios.checkPermissions())?.isEnabled ?? false;
    final mac = _notifications
        .resolvePlatformSpecificImplementation<
          MacOSFlutterLocalNotificationsPlugin
        >();
    if (mac != null)
      return request
          ? (await mac.requestPermissions(
                  alert: true,
                  sound: true,
                  badge: false,
                ) ??
                false)
          : (await mac.checkPermissions())?.isEnabled ?? false;
    return windows;
  }

  Future<bool> requestNotificationPermission() async {
    await _initialize();
    final granted = await _permission(request: true);
    hasPermission = granted;
    _notify();
    return granted;
  }

  Future<bool> checkNotificationPermission() async {
    await _initialize();
    final granted = await _permission(request: false);
    hasPermission = granted;
    _notify();
    return granted;
  }

  Future<void> _load() async {
    busy = true;
    error = null;
    _notify();
    try {
      final prefs = await AppSettings.getInstance();
      final raw = prefs.getString(storageKey);
      if (raw != null)
        settings = StudyReminder.fromJson(
          jsonDecode(raw) as Map<String, dynamic>,
        );
      if (supported) {
        await _initialize();
        hasPermission = await _permission(request: false);
        if (settings.enabled) {
          if (settings.weekdays.isEmpty)
            throw StateError(
              'Escolha pelo menos um dia da semana para seus lembretes.',
            );
          if (!hasPermission)
            throw StateError(
              'As notificações estão bloqueadas nas configurações do sistema.',
            );
          await _schedule(settings);
        }
      }
    } catch (e) {
      error = _messageFor(e);
    } finally {
      busy = false;
      ready = true;
      _notify();
    }
  }

  Future<void> _schedule(StudyReminder value) async {
    if (!_timezoneReady) {
      tzdata.initializeTimeZones();
      _timezoneReady = true;
    }
    timezone = (await FlutterTimezone.getLocalTimezone()).identifier;
    final location = tz.getLocation(timezone);
    final now = tz.TZDateTime.now(location);
    final dates = value.upcoming(now);
    // IDs are deterministic; clearing pending reminders prevents duplicates.
    await _notifications.cancelAll();
    scheduledCount = 0;
    final weekdays = <int>{};
    try {
      for (final date in dates) {
        if (!windows && !weekdays.add(date.weekday)) continue;

        // 1. Notificação no horário combinado
        final mainId = 4000 + scheduledCount;
        await _notifications.zonedSchedule(
          id: mainId,
          title: 'Hora do Estudo! 📚',
          body:
              'Seu horário de estudo começou. Reserve alguns minutos para praticar, responder exercícios e acumular XP!',
          scheduledDate: date,
          notificationDetails: _details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          matchDateTimeComponents: windows
              ? null
              : DateTimeComponents.dayOfWeekAndTime,
          payload: 'study',
        );
        scheduledCount++;

        // 2. Notificação meia hora depois (reforço de 30 minutos)
        final followUpDate = date.add(const Duration(minutes: 30));
        final followUpId = 5000 + scheduledCount;
        await _notifications.zonedSchedule(
          id: followUpId,
          title: 'Lembrete de Estudo: Mantenha o ritmo! ⏳',
          body:
              'Passaram-se 30 minutos do seu horário combinado. Aproveite para fazer uma rápida sessão de estudo agora!',
          scheduledDate: followUpDate,
          notificationDetails: _details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          matchDateTimeComponents: windows
              ? null
              : DateTimeComponents.dayOfWeekAndTime,
          payload: 'study_followup',
        );
        scheduledCount++;
      }
    } catch (_) {
      await _notifications.cancelAll();
      scheduledCount = 0;
      rethrow;
    }
  }

  Future<void> save(StudyReminder value) async {
    if (busy) return;
    if (!supported)
      throw UnsupportedError(
        'Lembretes em segundo plano indisponíveis nesta plataforma.',
      );
    if (value.enabled && value.weekdays.isEmpty)
      throw ArgumentError('Escolha pelo menos um dia da semana.');
    busy = true;
    error = null;
    _notify();
    final previous = settings;
    try {
      await _initialize();
      if (value.enabled) {
        final granted = await _permission(request: true);
        hasPermission = granted;
        if (!granted)
          throw StateError(
            'Permita as notificações nas configurações do sistema para ativar os lembretes.',
          );
        await _schedule(value);
      } else {
        await _notifications.cancelAll();
        scheduledCount = 0;
      }
      final prefs = await AppSettings.getInstance();
      if (!await prefs.setString(storageKey, jsonEncode(value.toJson())))
        throw StateError('Não foi possível salvar os lembretes.');
      settings = value;
    } catch (e) {
      // If persistence fails, restore the previous native schedule as well.
      try {
        if (previous.enabled) {
          await _schedule(previous);
        } else {
          await _notifications.cancelAll();
        }
      } catch (_) {}
      error = _messageFor(e);
      rethrow;
    } finally {
      busy = false;
      _notify();
    }
  }

  Future<void> test() async {
    if (busy || !supported) return;
    busy = true;
    error = null;
    _notify();
    try {
      await _initialize();
      final granted = await _permission(request: true);
      hasPermission = granted;
      if (!granted)
        throw StateError('As notificações não foram permitidas pelo dispositivo.');
      await _notifications.show(
        id: 3999,
        title: 'Hora do Estudo! 📚 (Teste)',
        body:
            'Configuração confirmada! Você receberá alertas no horário combinado e 30 minutos depois.',
        notificationDetails: _details,
        payload: 'study',
      );
    } catch (e) {
      error = _messageFor(e);
      rethrow;
    } finally {
      busy = false;
      _notify();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        ready &&
        !busy &&
        supported &&
        settings.enabled)
      unawaited(_load());
  }

  @override
  void dispose() {
    _disposed = true;
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
}
