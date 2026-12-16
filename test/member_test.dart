import 'package:flutter_test/flutter_test.dart';
import 'package:kas_banjar/models/member.dart';

void main() {
  group('Member', () {
    const member = Member(
      id: 1,
      name: 'I Made Wirawan',
      address: 'Banjar Tengah',
      phone: '081234567890',
    );

    test('toMap menyimpan isActive sebagai 1', () {
      expect(member.toMap()['is_active'], 1);
    });

    test('anggota nonaktif disimpan sebagai 0', () {
      final inactive = member.copyWith(isActive: false);
      expect(inactive.toMap()['is_active'], 0);
    });

    test('fromMap(toMap()) mengembalikan data yang sama', () {
      final result = Member.fromMap(member.toMap());
      expect(result.id, 1);
      expect(result.name, 'I Made Wirawan');
      expect(result.address, 'Banjar Tengah');
      expect(result.phone, '081234567890');
      expect(result.isActive, true);
    });
  });
}