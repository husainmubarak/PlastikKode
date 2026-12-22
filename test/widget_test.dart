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
    expect(find.text('PET'), findsNWidgets(2));
  });

  testWidgets('navigation opens labelled milestone placeholders', (
    tester,
  ) async {
    await tester.pumpWidget(const PlastikKodeApp());
    await tester.tap(find.text('Lewati dulu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Deteksi'));
    await tester.pumpAndSettle();
    expect(find.text('Pilih sumber gambar'), findsOneWidget);
    await tester.tap(find.text('Riwayat'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Riwayat lokal akan tersedia'), findsOneWidget);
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
