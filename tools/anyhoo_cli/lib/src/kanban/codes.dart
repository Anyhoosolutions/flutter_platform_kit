import 'dart:convert';

import 'package:crypto/crypto.dart';

const minCodeLength = 3;
const _letters = 'abcdefghijklmnopqrstuvwxyz';

/// The letters [id] hashes to. A card's code is the start of this, so it stays
/// the same as long as the card's file name does.
String fullCode(String id) =>
    sha256.convert(utf8.encode(id)).bytes.map((byte) => _letters[byte % _letters.length]).join();

/// The shortest code, at least [minCodeLength] letters, that is unique for
/// each of [ids].
Map<String, String> shortCodes(Iterable<String> ids) {
  final full = {for (final id in ids) id: fullCode(id)};
  return {
    for (final entry in full.entries)
      entry.key: () {
        var length = minCodeLength;
        while (length < entry.value.length &&
            full.entries.any(
              (other) => other.key != entry.key && other.value.startsWith(entry.value.substring(0, length)),
            )) {
          length++;
        }
        return entry.value.substring(0, length);
      }(),
  };
}
