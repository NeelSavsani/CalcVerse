enum NumberSystem {
  decimal(
    'Decimal (DEC)',
    'Base 10',
    'Decimal (DEC) - Base 10',
    'Base 10',
  ),
  binary(
    'Binary (BIN)',
    'Base 2',
    'Binary (BIN) - Base 2',
    'Base 2',
  ),
  octal(
    'Octal (OCT)',
    'Base 8',
    'Octal (OCT) - Base 8',
    'Base 8',
  ),
  hex(
    'Hexadecimal (HEX)',
    'Base 16',
    'Hexadecimal (HEX) - Base 16',
    'Base 16',
  ),
  bcd(
    'BCD',
    'Binary Coded Decimal',
    'BCD - Binary Coded Decimal',
    'BCD',
  ),
  excess3(
    'Excess-3 (EX-3)',
    'Excess-3 Code',
    'Excess-3 (EX-3) - Excess-3 Code',
    'EX-3',
  ),
  gray(
    'Gray Code',
    'Gray Binary Code',
    'Gray Code - Gray Binary Code',
    'Gray',
  );

  final String shortTitle;
  final String subtitle;
  final String dropdownLabel;
  final String badgeLabel;

  const NumberSystem(
    this.shortTitle,
    this.subtitle,
    this.dropdownLabel,
    this.badgeLabel,
  );

  static NumberSystem fromName(String? name) {
    return NumberSystem.values.firstWhere(
      (s) => s.name == name,
      orElse: () => NumberSystem.decimal,
    );
  }
}

class BaseConversionResult {
  final BigInt decimalValue;
  final Map<NumberSystem, String> values;
  final String? error;

  const BaseConversionResult({
    required this.decimalValue,
    required this.values,
    this.error,
  });

  bool get isValid => error == null;
}

String _encodeBcd(String decimalStr) {
  return decimalStr
      .split('')
      .map((ch) => int.parse(ch).toRadixString(2).padLeft(4, '0'))
      .join(' ');
}

String _encodeExcess3(String decimalStr) {
  return decimalStr
      .split('')
      .map((ch) => (int.parse(ch) + 3).toRadixString(2).padLeft(4, '0'))
      .join(' ');
}

String _binaryToGray(String bin) {
  if (bin.isEmpty) {
    return '0';
  }
  final StringBuffer out = StringBuffer()..write(bin[0]);
  for (int i = 1; i < bin.length; i++) {
    out.write(bin[i - 1] == bin[i] ? '0' : '1');
  }
  return out.toString();
}

String _grayToBinary(String gray) {
  if (gray.isEmpty) {
    return '0';
  }
  final StringBuffer out = StringBuffer()..write(gray[0]);
  String prev = gray[0];
  for (int i = 1; i < gray.length; i++) {
    final String bit = prev == gray[i] ? '0' : '1';
    out.write(bit);
    prev = bit;
  }
  return out.toString();
}

/// Parses an unsigned non-negative integer string in the given [source] system
/// and converts it to all 7 supported representations.
BaseConversionResult convertBase(NumberSystem source, String rawInput) {
  final String cleaned = rawInput.replaceAll(RegExp(r'\s+'), '').toUpperCase();
  if (cleaned.isEmpty) {
    return BaseConversionResult(
      decimalValue: BigInt.zero,
      values: const {},
      error: 'Please enter a value to convert.',
    );
  }
  if (cleaned.startsWith('-')) {
    return BaseConversionResult(
      decimalValue: BigInt.zero,
      values: const {},
      error: 'Negative numbers are not supported. Enter a non-negative integer.',
    );
  }

  BigInt? dec;
  switch (source) {
    case NumberSystem.decimal:
      if (!RegExp(r'^[0-9]+$').hasMatch(cleaned)) {
        return BaseConversionResult(
          decimalValue: BigInt.zero,
          values: const {},
          error: 'Decimal allows only digits 0–9.',
        );
      }
      dec = BigInt.tryParse(cleaned, radix: 10);
      break;

    case NumberSystem.binary:
      if (!RegExp(r'^[01]+$').hasMatch(cleaned)) {
        return BaseConversionResult(
          decimalValue: BigInt.zero,
          values: const {},
          error: 'Binary allows only digits 0 and 1.',
        );
      }
      dec = BigInt.tryParse(cleaned, radix: 2);
      break;

    case NumberSystem.octal:
      if (!RegExp(r'^[0-7]+$').hasMatch(cleaned)) {
        return BaseConversionResult(
          decimalValue: BigInt.zero,
          values: const {},
          error: 'Octal allows only digits 0–7.',
        );
      }
      dec = BigInt.tryParse(cleaned, radix: 8);
      break;

    case NumberSystem.hex:
      if (!RegExp(r'^[0-9A-F]+$').hasMatch(cleaned)) {
        return BaseConversionResult(
          decimalValue: BigInt.zero,
          values: const {},
          error: 'Hexadecimal allows only digits 0–9 and A–F.',
        );
      }
      dec = BigInt.tryParse(cleaned, radix: 16);
      break;

    case NumberSystem.bcd:
      if (!RegExp(r'^[01]+$').hasMatch(cleaned)) {
        return BaseConversionResult(
          decimalValue: BigInt.zero,
          values: const {},
          error: 'BCD allows only 4-bit binary digits (0 and 1).',
        );
      }
      if (cleaned.length % 4 != 0) {
        return BaseConversionResult(
          decimalValue: BigInt.zero,
          values: const {},
          error: 'BCD input length must be a multiple of 4 bits.',
        );
      }
      final StringBuffer digits = StringBuffer();
      for (int i = 0; i < cleaned.length; i += 4) {
        final int nibble = int.parse(cleaned.substring(i, i + 4), radix: 2);
        if (nibble > 9) {
          return BaseConversionResult(
            decimalValue: BigInt.zero,
            values: const {},
            error: 'Invalid BCD nibble "${cleaned.substring(i, i + 4)}" (must be 0000–1001).',
          );
        }
        digits.write(nibble);
      }
      dec = BigInt.tryParse(digits.toString(), radix: 10);
      break;

    case NumberSystem.excess3:
      if (!RegExp(r'^[01]+$').hasMatch(cleaned)) {
        return BaseConversionResult(
          decimalValue: BigInt.zero,
          values: const {},
          error: 'Excess-3 allows only 4-bit binary digits (0 and 1).',
        );
      }
      if (cleaned.length % 4 != 0) {
        return BaseConversionResult(
          decimalValue: BigInt.zero,
          values: const {},
          error: 'Excess-3 input length must be a multiple of 4 bits.',
        );
      }
      final StringBuffer digits = StringBuffer();
      for (int i = 0; i < cleaned.length; i += 4) {
        final int nibble = int.parse(cleaned.substring(i, i + 4), radix: 2);
        if (nibble < 3 || nibble > 12) {
          return BaseConversionResult(
            decimalValue: BigInt.zero,
            values: const {},
            error: 'Invalid Excess-3 nibble "${cleaned.substring(i, i + 4)}" (must be 0011–1100).',
          );
        }
        digits.write(nibble - 3);
      }
      dec = BigInt.tryParse(digits.toString(), radix: 10);
      break;

    case NumberSystem.gray:
      if (!RegExp(r'^[01]+$').hasMatch(cleaned)) {
        return BaseConversionResult(
          decimalValue: BigInt.zero,
          values: const {},
          error: 'Gray Code allows only digits 0 and 1.',
        );
      }
      final String bin = _grayToBinary(cleaned);
      dec = BigInt.tryParse(bin, radix: 2);
      break;
  }

  if (dec == null) {
    return BaseConversionResult(
      decimalValue: BigInt.zero,
      values: const {},
      error: 'Invalid number for ${source.shortTitle}.',
    );
  }

  final String decStr = dec.toString();
  final String binStr = dec.toRadixString(2);
  final String octStr = dec.toRadixString(8);
  final String hexStr = dec.toRadixString(16).toUpperCase();

  return BaseConversionResult(
    decimalValue: dec,
    values: {
      NumberSystem.decimal: decStr,
      NumberSystem.binary: binStr,
      NumberSystem.octal: octStr,
      NumberSystem.hex: hexStr,
      NumberSystem.bcd: _encodeBcd(decStr),
      NumberSystem.excess3: _encodeExcess3(decStr),
      NumberSystem.gray: _binaryToGray(binStr),
    },
  );
}
