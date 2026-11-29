import 'package:flutter_test/flutter_test.dart';
import 'package:trazofit/core/ble/okok_ble_scale_parser.dart';

void main() {
  group('OkokBleScaleParser', () {
    test('parses real measuring frame (isStabilized == false)', () {
      const companyId = 0x27C0;
      final data = [
        0x1B, 0x6C, // weight: (27 << 8) | 108 = 7020 -> 70.20 kg
        0x00, 0x00, // impedance: 0
        0x0A, 0x01,
        0x24, // status: 0x24 & 0x01 == 0 -> false
        0x78, 0x66, 0xA5, 0x20, 0xDD, 0x47, // MAC: 78:66:A5:20:DD:47
      ];

      final reading = OkokBleScaleParser.parseManufacturerData({
        companyId: data,
      });

      expect(reading, isNotNull);
      expect(reading!.weightKg, equals(70.20));
      expect(reading.isStabilized, isFalse);
      expect(reading.impedance, equals(0));
      expect(reading.macAddress, equals('78:66:A5:20:DD:47'));
    });

    test('parses real stabilized frame (isStabilized == true)', () {
      const companyId = 0x29C0;
      final data = [
        0x1B, 0x6C, // weight: 70.20 kg
        0x17, 0x70, // impedance: (23 << 8) | 112 = 6000
        0x0A, 0x01,
        0x25, // status: 0x25 & 0x01 == 1 -> true
        0x78, 0x66, 0xA5, 0x20, 0xDD, 0x47, // MAC: 78:66:A5:20:DD:47
      ];

      final reading = OkokBleScaleParser.parseManufacturerData({
        companyId: data,
      });

      expect(reading, isNotNull);
      expect(reading!.weightKg, equals(70.20));
      expect(reading.isStabilized, isTrue);
      expect(reading.impedance, equals(6000));
      expect(reading.macAddress, equals('78:66:A5:20:DD:47'));
    });

    test('ignores companyId where (companyId & 0xFF) != 0xC0', () {
      const companyId = 0x1234;
      final data = [
        0x1B, 0x6C, 0x00, 0x00, 0x0A, 0x01, 0x24,
        0x78, 0x66, 0xA5, 0x20, 0xDD, 0x47,
      ];

      final reading = OkokBleScaleParser.parseManufacturerData({
        companyId: data,
      });

      expect(reading, isNull);
    });

    test('ignores data shorter than 13 bytes', () {
      const companyId = 0x27C0;
      final shortData = [0x1B, 0x6C, 0x00, 0x00, 0x0A];

      final reading = OkokBleScaleParser.parseManufacturerData({
        companyId: shortData,
      });

      expect(reading, isNull);
    });

    test('ignores weight <= 0 kg', () {
      const companyId = 0x27C0;
      final zeroWeightData = [
        0x00, 0x00, 0x00, 0x00, 0x0A, 0x01, 0x25,
        0x78, 0x66, 0xA5, 0x20, 0xDD, 0x47,
      ];

      final reading = OkokBleScaleParser.parseManufacturerData({
        companyId: zeroWeightData,
      });

      expect(reading, isNull);
    });

    test('ignores weight > 250 kg', () {
      const companyId = 0x27C0;
      // 260.00 kg -> 26000 = 0x6590
      final heavyData = [
        0x65, 0x90, 0x00, 0x00, 0x0A, 0x01, 0x25,
        0x78, 0x66, 0xA5, 0x20, 0xDD, 0x47,
      ];

      final reading = OkokBleScaleParser.parseManufacturerData({
        companyId: heavyData,
      });

      expect(reading, isNull);
    });
  });
}
