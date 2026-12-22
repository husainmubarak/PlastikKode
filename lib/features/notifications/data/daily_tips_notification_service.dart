import 'dart:io';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as timezone_data;
import 'package:timezone/timezone.dart' as timezone;

abstract interface class DailyTipsNotificationService {
  Future<bool> enableDailyTips();
  Future<void> disableDailyTips();
  Future<void> showScanMilestone(int totalScans);
}

class LocalDailyTipsNotificationService
    implements DailyTipsNotificationService {
  LocalDailyTipsNotificationService({FlutterLocalNotificationsPlugin? plugin})
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  static const _firstNotificationId = 7300;
  static const tips = <(String, String)>[
    (
      'Kenali kode resin',
      'Angka pada simbol resin menunjukkan jenis plastik, bukan jaminan bisa didaur ulang di semua tempat.',
    ),
    (
      'Siapkan kemasan',
      'Kosongkan kemasan sebelum dipilah, lalu ikuti aturan fasilitas daur ulang setempat.',
    ),
    (
      'Pisahkan dengan bijak',
      'Jauhkan plastik dari sisa makanan agar bahan yang dikumpulkan tetap bersih.',
    ),
    (
      'Periksa simbolnya',
      'Lihat angka 1–7 di dalam simbol resin untuk mengetahui jenis plastik kemasan.',
    ),
    (
      'Cek aturan lokal',
      'Jenis plastik yang diterima berbeda-beda. Pastikan mengikuti panduan bank sampah atau fasilitas terdekat.',
    ),
    (
      'Pakai ulang dengan aman',
      'Gunakan kembali wadah hanya sesuai petunjuk pemakaian dan kondisi wadahnya.',
    ),
    (
      'Kurangi sampah',
      'Membawa wadah atau tas pakai ulang dapat membantu mengurangi plastik sekali pakai.',
    ),
  ];

  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialized = false;

  Future<void> _initialize() async {
    if (_initialized) return;

    timezone_data.initializeTimeZones();
    final localTimezone = await FlutterTimezone.getLocalTimezone();
    timezone.setLocalLocation(timezone.getLocation(localTimezone.identifier));

    final initialized = await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_notification'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
    );
    if (initialized != true) {
      throw StateError('Local notifications could not be initialized.');
    }
    _initialized = true;
  }

  @override
  Future<bool> enableDailyTips() async {
    await _initialize();

    final bool granted;
    if (Platform.isAndroid) {
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      granted = await android?.requestNotificationsPermission() ?? true;
    } else if (Platform.isIOS) {
      final ios = _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >();
      granted =
          await ios?.requestPermissions(
            alert: true,
            badge: false,
            sound: true,
          ) ??
          false;
    } else {
      return false;
    }

    if (!granted) return false;

    final now = timezone.TZDateTime.now(timezone.local);
    for (var index = 0; index < tips.length; index++) {
      final weekday = index == 6 ? DateTime.sunday : index + 1;
      var scheduledDate = timezone.TZDateTime(
        timezone.local,
        now.year,
        now.month,
        now.day +
            (weekday - now.weekday + DateTime.daysPerWeek) %
                DateTime.daysPerWeek,
        9,
      );
      if (!scheduledDate.isAfter(now)) {
        scheduledDate = timezone.TZDateTime(
          timezone.local,
          scheduledDate.year,
          scheduledDate.month,
          scheduledDate.day + DateTime.daysPerWeek,
          9,
        );
      }

      final tip = tips[index];
      await _plugin.zonedSchedule(
        id: _firstNotificationId + index,
        title: tip.$1,
        body: tip.$2,
        scheduledDate: scheduledDate,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            'daily_recycling_tips',
            'Tips daur ulang harian',
            channelDescription:
                'Pengingat dan tips singkat seputar daur ulang.',
            importance: Importance.defaultImportance,
            priority: Priority.defaultPriority,
          ),
          iOS: DarwinNotificationDetails(),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
      );
    }
    return true;
  }

  @override
  Future<void> disableDailyTips() async {
    await _initialize();
    for (var index = 0; index < tips.length; index++) {
      await _plugin.cancel(id: _firstNotificationId + index);
    }
  }

  @override
  Future<void> showScanMilestone(int totalScans) async {
    await _initialize();
    await _plugin.show(
      id: 8300 + totalScans ~/ 10,
      title: 'Pencapaian pemindaian',
      body: 'Selamat! Kamu sudah melakukan $totalScans pemindaian plastik.',
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'scan_milestones',
          'Pencapaian pemindaian',
          channelDescription:
              'Pemberitahuan saat mencapai jumlah pemindaian tertentu.',
        ),
        iOS: DarwinNotificationDetails(),
      ),
    );
  }
}
