class OkokScaleReading {
  const OkokScaleReading({
    required this.weightKg,
    required this.impedance,
    required this.isStabilized,
    required this.macAddress,
    this.rawBytes = const [],
  });

  final double weightKg;
  final int impedance;
  final bool isStabilized;
  final String macAddress;
  final List<int> rawBytes;

  @override
  String toString() {
    return 'OkokScaleReading(weight: ${weightKg.toStringAsFixed(2)} kg, stabilized: $isStabilized, mac: $macAddress, impedance: $impedance)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is OkokScaleReading &&
        other.weightKg == weightKg &&
        other.impedance == impedance &&
        other.isStabilized == isStabilized &&
        other.macAddress == macAddress;
  }

  @override
  int get hashCode => Object.hash(weightKg, impedance, isStabilized, macAddress);
}

class OkokBleScaleParser {
  const OkokBleScaleParser();

  /// Analiza los datos de fabricante emitidos en el paquete de advertisement BLE.
  /// Filtra entradas donde (companyId & 0xFF) == 0xC0 y data.length >= 13.
  static OkokScaleReading? parseManufacturerData(
    Map<int, List<int>> manufacturerData,
  ) {
    for (final entry in manufacturerData.entries) {
      final companyId = entry.key;
      final data = entry.value;

      if ((companyId & 0xFF) == 0xC0 && data.length >= 13) {
        final reading = parsePayload(data);
        if (reading != null) {
          return reading;
        }
      }
    }
    return null;
  }

  /// Parsea la carga útil (payload) de 13+ bytes de la báscula OKOK.
  /// - weightKg: ((data[0] << 8) | data[1]) / 100.0 (ignora <= 0 o > 250 kg)
  /// - impedance: (data[2] << 8) | data[3]
  /// - isStabilized: (data[6] & 0x01) == 1
  /// - macAddress: 6 bytes data[7..12] formateados como XX:XX:XX:XX:XX:XX en mayúsculas
  static OkokScaleReading? parsePayload(List<int> data) {
    if (data.length < 13) return null;

    final rawWeight = (data[0] << 8) | data[1];
    final weightKg = rawWeight / 100.0;
    if (weightKg <= 0 || weightKg > 250) return null;

    final impedance = (data[2] << 8) | data[3];
    final isStabilized = (data[6] & 0x01) == 1;

    final macBytes = data.sublist(7, 13);
    final macAddress = macBytes
        .map((b) => b.toRadixString(16).padLeft(2, '0').toUpperCase())
        .join(':');

    // Redondear a 2 decimales para evitar artefactos de coma flotante
    final roundedWeight = double.parse(weightKg.toStringAsFixed(2));

    return OkokScaleReading(
      weightKg: roundedWeight,
      impedance: impedance,
      isStabilized: isStabilized,
      macAddress: macAddress,
      rawBytes: data,
    );
  }
}
