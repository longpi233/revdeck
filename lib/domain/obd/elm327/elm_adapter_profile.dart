enum ObdProtocolSelection {
  auto(0, null),
  saeJ1850Pwm(1, 'SAE J1850 PWM'),
  saeJ1850Vpw(2, 'SAE J1850 VPW'),
  iso9141(3, 'ISO 9141-2'),
  iso14230Kwp5Baud(4, 'ISO 14230-4 KWP (5 baud)'),
  iso14230KwpFast(5, 'ISO 14230-4 KWP (fast init)'),
  iso15765Can11Bit500k(6, 'ISO 15765-4 (CAN 11/500)'),
  iso15765Can29Bit500k(7, 'ISO 15765-4 (CAN 29/500)'),
  iso15765Can11Bit250k(8, 'ISO 15765-4 (CAN 11/250)'),
  iso15765Can29Bit250k(9, 'ISO 15765-4 (CAN 29/250)');

  const ObdProtocolSelection(this.number, this.displayName);

  final int number;
  final String? displayName;
  String get command => 'ATSP$number';
}

enum ElmAdapterProfile {
  auto,
  elm327Standard,
  elm327CloneSafe,
  obdGateVgate,
  stnObdLink;

  static final _banner = RegExp(
    r'^(?:ELM ELECTRONICS )?(ELM327|OBD[ -]?(?:II|2)|VGATE|OBDGATE|STN(?:11|21)\d*|OBDLINK|ICAR\d*)\b',
    caseSensitive: false,
  );

  static bool recognizesBanner(String line) => _banner.hasMatch(line);

  ElmAdapterProfile resolve(String banner) {
    if (this != auto) return this;
    final identity = _banner.firstMatch(banner)?[1]?.toUpperCase() ?? '';
    if (identity.startsWith('STN') || identity == 'OBDLINK') {
      return stnObdLink;
    }
    if (identity == 'OBDGATE' ||
        identity == 'VGATE' ||
        identity.startsWith('ICAR')) {
      return obdGateVgate;
    }
    return elm327CloneSafe;
  }

  bool isOptional(String command) => switch (command) {
    'ATAT1' || 'ATAL' => true,
    'ATD' || 'ATS0' => this != elm327Standard,
    _ => false,
  };
}

class ElmAdapterInfo {
  const ElmAdapterInfo({
    required this.adapterBanner,
    required this.profileId,
    required this.supportsSpacesOff,
    this.detectedProtocol,
    this.protocolNumber,
  });

  final String adapterBanner;
  final String profileId;
  final bool supportsSpacesOff;
  final String? detectedProtocol;
  final int? protocolNumber;

  /// Null when the adapter has not identified the vehicle protocol.
  bool? get usesCan {
    final number = protocolNumber;
    if (number != null) return number >= 6;
    final description = detectedProtocol;
    if (description == null) return null;
    if (description.contains('CAN') || description.contains('15765')) {
      return true;
    }
    if (description.contains('J1850') ||
        description.contains('9141') ||
        description.contains('14230') ||
        description.contains('KWP')) {
      return false;
    }
    return null;
  }
}
