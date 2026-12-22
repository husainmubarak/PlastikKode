import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:plastikkode/app/app.dart';
import 'package:plastikkode/features/home/presentation/home_shell.dart';
import 'package:plastikkode/features/onboarding/presentation/resin_guide_page.dart';
import 'package:plastikkode/features/notifications/data/daily_tips_notification_service.dart';
import 'package:plastikkode/features/notifications/data/nearby_recycling_repository.dart';
import 'package:plastikkode/features/notifications/presentation/notification_center_page.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('onboarding enters home without fake AI results', (tester) async {
    await tester.pumpWidget(const PlastikKodeApp());
    expect(find.text('Jangan Asal Buang Plastikmu.'), findsOneWidget);
    expect(find.byKey(const ValueKey('recycling-drop-hand')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(CircleAvatar),
        matching: find.byIcon(Icons.recycling_rounded),
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Baca Panduan'));
    await tester.pumpAndSettle();
    expect(find.text('Panduan Kode Resin'), findsOneWidget);
    expect(find.text('Kenali jenis plastikmu'), findsOneWidget);
    expect(find.text('PET'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.textContaining('botol detergen'),
      240,
      scrollable: find.descendant(
        of: find.byType(ResinGuidePage),
        matching: find.byType(Scrollable),
      ),
    );
    expect(find.text('HDPE'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.textContaining('gelas plastik'),
      240,
      scrollable: find.descendant(
        of: find.byType(ResinGuidePage),
        matching: find.byType(Scrollable),
      ),
    );
    expect(find.text('PP'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Cara daur ulang yang tepat'),
      240,
      scrollable: find.descendant(
        of: find.byType(ResinGuidePage),
        matching: find.byType(Scrollable),
      ),
    );
    expect(find.text('Cara daur ulang yang tepat'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.textContaining('Setorkan ke bank sampah'),
      240,
      scrollable: find.descendant(
        of: find.byType(ResinGuidePage),
        matching: find.byType(Scrollable),
      ),
    );
    expect(find.textContaining('Setorkan ke bank sampah'), findsOneWidget);
    await tester.tap(find.text('Lanjut ke Beranda'));
    await tester.pumpAndSettle();
    expect(find.text('Halo, Pengguna.'), findsOneWidget);
    expect(find.text('PlastikKode'), findsOneWidget);
    expect(find.text('Model deteksi belum tersedia'), findsNothing);
    expect(find.text('PET'), findsOneWidget);
  });

  testWidgets('skip on onboarding still opens home directly', (tester) async {
    await tester.pumpWidget(const PlastikKodeApp());
    await tester.tap(find.text('Lewati dulu'));
    await tester.pumpAndSettle();

    expect(find.text('Halo, Pengguna.'), findsOneWidget);
    expect(find.text('Panduan Kode Resin'), findsNothing);
  });

  testWidgets('profile edits update the home greeting and are saved', (
    tester,
  ) async {
    await tester.pumpWidget(const PlastikKodeApp());
    await tester.tap(find.text('Lewati dulu'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Profil'));
    await tester.pumpAndSettle();

    expect(find.text('Profil'), findsOneWidget);
    expect(find.text('Belum terhubung ke akun'), findsOneWidget);
    final fields = find.byType(TextField);
    expect(tester.widget<TextField>(fields.at(1)).readOnly, isTrue);
    await tester.enterText(fields.at(0), 'Siti');
    await tester.enterText(fields.at(2), 'Bandung');
    await tester.tap(find.text('Simpan profil'));
    await tester.pumpAndSettle();

    expect(find.text('Halo, Siti.'), findsOneWidget);
    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getString('profile_name'), 'Siti');
    expect(preferences.getString('profile_location'), 'Bandung');
  });

  testWidgets('offline status is shown and local scans are restored', (
    tester,
  ) async {
    final scanTime = DateTime.now().subtract(const Duration(hours: 1));
    SharedPreferences.setMockInitialValues({
      'offline_scan_history_v1': jsonEncode([
        {'material': 'PET', 'scannedAt': scanTime.toIso8601String()},
      ]),
    });

    await tester.pumpWidget(
      MaterialApp(
        home: HomeShell(
          notificationService: _FakeDailyTipsNotificationService(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Mode Offline Aktif'), findsOneWidget);
    expect(find.text('Pemindaian Tersimpan Lokal'), findsOneWidget);

    await tester.tap(find.text('Riwayat'));
    await tester.pumpAndSettle();
    expect(find.text('Total pemindaian: 1'), findsOneWidget);
    expect(find.text('Pemindaian PET'), findsOneWidget);
  });

  testWidgets('home banner animates placing a bottle into a recycle bin', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: HomeShell(
          notificationService: _FakeDailyTipsNotificationService(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 250));
    final movingBottle = find.byKey(const ValueKey('recycling-drop-bottle'));
    final movingHand = find.byKey(const ValueKey('recycling-drop-hand'));
    final initialBottleTop = tester.getTopLeft(movingBottle).dy;
    final initialHandTop = tester.getTopLeft(movingHand).dy;
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.text('Cek jenis plastikmu'), findsOneWidget);
    expect(find.text('Mulai deteksi'), findsOneWidget);
    expect(
      tester.getTopLeft(movingBottle).dy,
      greaterThan(initialBottleTop + 3),
    );
    expect(tester.getTopLeft(movingHand).dy, greaterThan(initialHandTop + 3));
  });

  testWidgets('home scan statistics links to history details', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: HomeShell(
          notificationService: _FakeDailyTipsNotificationService(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Statistik Pemindaian Anda'), findsOneWidget);
    expect(find.byKey(const ValueKey('scan-statistics-donut')), findsOneWidget);
    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey('scan-statistics-total')))
          .data,
      '0',
    );

    await tester.scrollUntilVisible(
      find.text('Lihat detail statistik'),
      240,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(
      find.widgetWithText(OutlinedButton, 'Lihat detail statistik'),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lihat detail statistik'));
    await tester.pumpAndSettle();

    expect(find.text('Riwayat & Statistik'), findsOneWidget);
  });

  testWidgets('home resin guide shows codes, packaging, and examples', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 2600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: HomeShell(
          notificationService: _FakeDailyTipsNotificationService(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Jenis Kode Resin'), findsOneWidget);

    for (final name in ['PET', 'HDPE', 'PP']) {
      expect(find.byKey(ValueKey('resin-name-$name')), findsOneWidget);
    }
    for (final code in ['1', '2', '5']) {
      expect(find.byKey(ValueKey('resin-code-$code')), findsOneWidget);
    }
    expect(find.textContaining('botol air mineral'), findsOneWidget);
    expect(find.textContaining('botol detergen'), findsOneWidget);
    expect(find.textContaining('gelas plastik'), findsOneWidget);
  });

  testWidgets('notification icon opens the list and the switch controls tips', (
    tester,
  ) async {
    final service = _FakeDailyTipsNotificationService();
    await tester.pumpWidget(
      MaterialApp(home: HomeShell(notificationService: service)),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Notifikasi'));
    await tester.pumpAndSettle();
    expect(find.text('Tips daur ulang'), findsOneWidget);
    expect(service.enableCalls, 0);

    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(service.enableCalls, 1);
    expect(
      (await SharedPreferences.getInstance()).getBool('daily_tips_enabled'),
      isTrue,
    );

    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(service.disableCalls, 1);
    expect(
      (await SharedPreferences.getInstance()).getBool('daily_tips_enabled'),
      isFalse,
    );

    await tester.scrollUntilVisible(
      find.text('Bank sampah terdekat'),
      300,
      scrollable: find.descendant(
        of: find.byType(NotificationCenterPage),
        matching: find.byType(Scrollable),
      ),
    );
    expect(find.text('Bank sampah terdekat'), findsOneWidget);
  });

  testWidgets('notification center lists scan milestones by tens', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: NotificationCenterPage(
          scanCount: 20,
          tipsEnabled: false,
          onToggleTips: (_) async => false,
          recyclingRepository: _FakeNearbyRecyclingRepository(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Selamat! 20 pemindaian'),
      300,
      scrollable: find.descendant(
        of: find.byType(NotificationCenterPage),
        matching: find.byType(Scrollable),
      ),
    );
    expect(find.text('Selamat! 20 pemindaian'), findsOneWidget);
    expect(find.text('Selamat! 10 pemindaian'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.textContaining('OpenStreetMap'),
      300,
      scrollable: find.descendant(
        of: find.byType(NotificationCenterPage),
        matching: find.byType(Scrollable),
      ),
    );
    expect(find.textContaining('OpenStreetMap'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Cari di sekitar saya'),
      300,
      scrollable: find.descendant(
        of: find.byType(NotificationCenterPage),
        matching: find.byType(Scrollable),
      ),
    );
    await tester.ensureVisible(
      find.widgetWithText(OutlinedButton, 'Cari di sekitar saya'),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cari di sekitar saya'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Belum ada bank sampah'), findsOneWidget);
  });

  testWidgets('detection remains a placeholder and history is ready', (
    tester,
  ) async {
    await tester.pumpWidget(const PlastikKodeApp());
    await tester.tap(find.text('Lewati dulu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Deteksi'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Alur kamera dan pemilihan gambar hadir'),
      findsOneWidget,
    );
    expect(find.text('Catat PET'), findsNothing);

    await tester.tap(find.text('Riwayat'));
    await tester.pumpAndSettle();
    expect(find.text('Total pemindaian: 0'), findsOneWidget);
    expect(find.text('Belum ada pemindaian'), findsOneWidget);
    expect(find.text('Tren Pemindaian 7 Hari Terakhir'), findsOneWidget);
    expect(find.text('Daftar Pemindaian'), findsOneWidget);
    expect(
      tester.getRect(find.byType(TextField)).top,
      lessThan(tester.getRect(find.widgetWithText(ChoiceChip, 'Semua')).top),
    );
    expect(
      tester.getRect(find.widgetWithText(ChoiceChip, 'Semua')).top,
      lessThan(
        tester.getRect(find.text('Tren Pemindaian 7 Hari Terakhir')).top,
      ),
    );
    expect(
      tester.getRect(find.text('Tren Pemindaian 7 Hari Terakhir')).top,
      lessThan(tester.getRect(find.text('Daftar Pemindaian')).top),
    );
  });
}

class _FakeDailyTipsNotificationService
    implements DailyTipsNotificationService {
  int enableCalls = 0;
  int disableCalls = 0;

  @override
  Future<bool> enableDailyTips() async {
    enableCalls++;
    return true;
  }

  @override
  Future<void> disableDailyTips() async {
    disableCalls++;
  }

  @override
  Future<void> showScanMilestone(int totalScans) async {}
}

class _FakeNearbyRecyclingRepository implements NearbyRecyclingRepository {
  @override
  Future<List<NearbyRecyclingSite>> findNearby() async => const [];
}
