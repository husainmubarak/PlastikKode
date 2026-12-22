import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:plastikkode/app/app.dart';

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
