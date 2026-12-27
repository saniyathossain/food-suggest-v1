import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:pathya/domain/reminders.dart';
import 'package:timezone/timezone.dart' as zones;

/// What the phone rings at a set time, also when the app is closed.
abstract interface class Bell {
  /// Asks the person once; the phone remembers the answer.
  Future<bool> ask();

  Future<bool> mayRing();

  /// Whether this phone holds a ring back for a few minutes until somebody allows it to come on the minute: some Androids do, no iPhone does.
  Future<bool> isLate();

  /// Opens the phone's own page for that, and comes back when the person does.
  Future<void> askToBeExact();

  /// These and no others of their sort.
  Future<void> set(RingKind kind, List<Ring> rings);

  Future<void> openSettings();
}

/// The phone's own notifications. Nothing goes through a server, and nothing is asked before somebody turns a reminder on.
class PhoneBell implements Bell {
  PhoneBell({this.onFailed});

  final void Function(String what)? onFailed;
  final _plugin = FlutterLocalNotificationsPlugin();
  Future<void> _last = Future.value();
  bool _isReady = false;

  static const _settings = InitializationSettings(
    android: AndroidInitializationSettings('@drawable/ic_notification'),
    iOS: DarwinInitializationSettings(requestAlertPermission: false, requestBadgePermission: false, requestSoundPermission: false),
  );

  /// the sign on a locked phone says no more than the message does
  static NotificationDetails _detailsOf(RingKind kind) => NotificationDetails(
    android: AndroidNotificationDetails(
      switch (kind) {
        RingKind.meal => 'meals',
        RingKind.timer => 'timers',
        RingKind.daily => 'daily',
      },
      'Pathya',
      importance: Importance.high,
      priority: Priority.high,
      visibility: NotificationVisibility.private,
    ),
    iOS: DarwinNotificationDetails(presentBadge: false, threadIdentifier: kind.name),
  );

  /// one after another: a set that is overtaken by the next may not leave half of its reminders
  Future<Value> _after<Value>(Value otherwise, Future<Value> Function() act) {
    final done = _last.then((_) async {
      try {
        if (!_isReady) await _plugin.initialize(settings: _settings);
        _isReady = true;
        return await act();
      } on PlatformException catch (error) {
        onFailed?.call('bell: ${error.code}');
        return otherwise;
      }
    });
    _last = done.then((_) {});
    return done;
  }

  IOSFlutterLocalNotificationsPlugin? get _iPhone => _plugin.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();
  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

  @override
  Future<bool> ask() => _after(false, () async {
    final said = await _iPhone?.requestPermissions(alert: true, sound: true) ?? await _android?.requestNotificationsPermission();
    return said ?? false;
  });

  @override
  Future<bool> mayRing() => _after(false, () async {
    final onIPhone = await _iPhone?.checkPermissions();
    return onIPhone?.isEnabled ?? await _android?.areNotificationsEnabled() ?? false;
  });

  Future<bool> get _isLate async => !(await _android?.canScheduleExactNotifications() ?? true);

  @override
  Future<bool> isLate() => _after(false, () => _isLate);

  @override
  Future<void> askToBeExact() => _after<void>(null, () async => _android?.requestExactAlarmsPermission());

  @override
  Future<void> set(RingKind kind, List<Ring> rings) => _after<void>(null, () async {
    for (final laid in await _plugin.pendingNotificationRequests()) {
      if (kind.owns(laid.id)) await _plugin.cancel(id: laid.id);
    }
    if (rings.isEmpty) return;
    final mode = await _isLate ? AndroidScheduleMode.inexactAllowWhileIdle : AndroidScheduleMode.exactAllowWhileIdle;
    for (final ring in rings) {
      await _plugin.zonedSchedule(
        id: kind.first + ring.id,
        title: ring.title,
        body: ring.body,
        // the moment itself, so no list of the world's time zones is needed
        scheduledDate: zones.TZDateTime.from(ring.at, zones.UTC),
        notificationDetails: _detailsOf(kind),
        // a few minutes late at worst for whoever did not allow more
        androidScheduleMode: mode,
        matchDateTimeComponents: ring.isDaily ? DateTimeComponents.time : null,
      );
    }
  });

  @override
  Future<void> openSettings() => _after<void>(null, _plugin.openAppNotificationSettings);
}
