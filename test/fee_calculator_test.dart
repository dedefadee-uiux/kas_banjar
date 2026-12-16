import 'package:flutter_test/flutter_test.dart';
import 'package:kas_banjar/services/fee_calculator.dart';

void main() {
  group('FeeCalculator', () {
    test('bayar tepat waktu: Rp20.000', () {
      expect(FeeCalculator.totalDue(0), 20000);
    });

    test('terlambat 3 bulan: Rp20.000 + 15% = Rp23.000', () {
      expect(FeeCalculator.penaltyPercent(3), 15);
      expect(FeeCalculator.totalDue(3), 23000);
    });

    test('terlambat 14 bulan: denda dibatasi 50%, jadi Rp30.000', () {
      expect(FeeCalculator.penaltyPercent(14), 50);
      expect(FeeCalculator.totalDue(14), 30000);
    });

    test('tepat di batas: 10 bulan = 50%', () {
      expect(FeeCalculator.penaltyPercent(10), 50);
      expect(FeeCalculator.totalDue(10), 30000);
    });

    test('bulan negatif tidak menghasilkan denda', () {
      expect(FeeCalculator.penaltyAmount(-2), 0);
    });
  });
}