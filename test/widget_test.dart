import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:plastikkode/app/app.dart';
import 'package:plastikkode/features/home/presentation/home_shell.dart';
import 'package:plastikkode/features/notifications/data/daily_tips_notification_service.dart';
import 'package:plastikkode/features/notifications/data/nearby_recycling_repository.dart';
import 'package:plastikkode/features/notifications/presentation/notification_center_page.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('onboarding enters home without fake AI results', (tester) async {
    await tester.pumpWidget(const PlastikKodeApp());
    expect(find.text('Kenali jenis plastik,\nlebih mudah.'), findsOneWidget);
    await tester.tap(find.text('Mulai jelajahi'));
    await tester.pumpAndSettle();
    expect(find.text('Halo, Pengguna.'), findsOneWidget);
    expect(find.text('PlastikKode'), findsOneWidget);
    expect(find.text('Model deteksi belum tersedia'), findsOneWidget);
    expect(find.text('PET'), findsNWidgets(2));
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
