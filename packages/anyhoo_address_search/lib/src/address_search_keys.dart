import 'package:flutter/widgets.dart';

/// Widget keys for tests that drive the address search sheet.
abstract final class AddressSearchKeys {
  static const queryField = Key('addressSearchQueryField');
  static const searchButton = Key('addressSearchButton');
  static Key result(int index) => Key('addressSearchResult$index');
}
