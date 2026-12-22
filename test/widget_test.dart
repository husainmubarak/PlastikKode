import 'package:flutter_test/flutter_test.dart';
import 'package:plastikkode/app/app.dart';
import 'package:plastikkode/features/detection/domain/inference_availability.dart';

void main() {
  testWidgets('onboarding enters home without fake AI results', (tester) async {
    await tester.pumpWidget(const PlastikKodeApp());
    expect(find.text('Kenali jenis plastik,\nlebih mudah.'), findsOneWidget);
    await tester.tap(find.text('Mulai jelajahi'));
    await tester.pumpAndSettle();
    expect(find.text('Halo!'), findsOneWidget);
    expect(find.text('Model deteksi belum tersedia'), findsOneWidget);
    expect(find.text('HDPE'), findsOneWidget);
  });

  testWidgets('navigation opens local history and statistics', (tester) async {
    await tester.pumpWidget(const PlastikKodeApp());
    await tester.tap(find.text('Mulai jelajahi'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Deteksi'));
    await tester.pumpAndSettle();
    expect(find.text('Pilih sumber gambar'), findsOneWidget);
    await tester.tap(find.text('Riwayat'));
    await tester.pumpAndSettle();
    await tester.pumpAndSettle();
    expect(find.text('Belum ada catatan deteksi.'), findsOneWidget);
    await tester.tap(find.text('Statistik'));
    await tester.pumpAndSettle();
    expect(find.text('Statistik lokal'), findsOneWidget);
  });

  test(
    'inference stays unavailable until real local models are configured',
    () {
      expect(
        const UnavailableDetectionEngine().availability,
        InferenceAvailability.modelMissing,
      );
    },
  );
}
