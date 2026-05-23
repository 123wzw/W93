import 'dart:typed_data';

class HeartRateParser {
  static int parse(List<int> value) {
    if (value.isEmpty) return 0;
    final bytes = Uint8List.fromList(value);
    final flag = bytes[0];
    final isUint16 = (flag & 0x01) != 0;
    if (isUint16 && bytes.length >= 3) {
      return bytes[1] | (bytes[2] << 8);
    }
    if (bytes.length >= 2) {
      return bytes[1];
    }
    return 0;
  }
}
