import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plastikkode/app/app.dart';

void main() {
  testWidgets('onboarding enters home without fake AI results', (tester) async {
    await tester.pumpWidget(const PlastikKodeApp());
    expect(find.text('Kenali jenis plastik,\nlebih mudah.'), findsOneWidget);
    await tester.tap(find.text('Mulai jelajahi'));
    await tester.pumpAndSettle();
    expect(find.text('Halo!'), findsOneWidget);
    expect(find.text('Model deteksi belum tersedia'), findsOneWidget);
    expect(find.text('PET'), findsNWidgets(2));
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
