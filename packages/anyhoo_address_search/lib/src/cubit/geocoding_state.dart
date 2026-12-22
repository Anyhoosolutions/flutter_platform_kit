import 'package:anyhoo_address_search_models/anyhoo_address_search_models.dart';
import 'package:anyhoo_address_search/src/geocoding_exception.dart';
import 'package:anyhoo_cubit_helpers/anyhoo_cubit_helpers.dart';

/// `data` is null before the first search, and a (possibly empty) list after it.
class GeocodingState extends LoadableState<List<GeocodingResult>> {
  const GeocodingState({
    super.data,
    super.errorMessage,
    super.isLoading = false,
    this.failure,
  });

  final GeocodingFailure? failure;

  @override
  List<Object?> get props => [...super.props, failure];
}
