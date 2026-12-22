import 'package:bloc/bloc.dart';
import 'package:anyhoo_address_search/src/cubit/geocoding_state.dart';
import 'package:anyhoo_address_search/src/geocoding_exception.dart';
import 'package:anyhoo_address_search/src/geocoding_repository.dart';

class GeocodingCubit extends Cubit<GeocodingState> {
  GeocodingCubit({required this._repository}) : super(const GeocodingState());

  final GeocodingRepository _repository;

  Future<void> search(String query) async {
    emit(const GeocodingState(isLoading: true));
    if (query.trim().isEmpty) {
      emit(const GeocodingState(data: []));
      return;
    }

    try {
      final results = await _repository.search(query.trim());
      emit(GeocodingState(data: results));
    } on GeocodingException catch (error) {
      emit(
        GeocodingState(errorMessage: error.toString(), failure: error.failure),
      );
    } catch (error) {
      emit(
        GeocodingState(
          errorMessage: error.toString(),
          failure: GeocodingFailure.failed,
        ),
      );
    }
  }

  void clear() {
    emit(const GeocodingState());
  }
}
