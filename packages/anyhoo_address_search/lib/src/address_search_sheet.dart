import 'package:anyhoo_design_system/anyhoo_design_system.dart';
import 'package:anyhoo_address_search/src/address_search_keys.dart';
import 'package:anyhoo_address_search/src/address_search_strings.dart';
import 'package:anyhoo_address_search_models/anyhoo_address_search_models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:anyhoo_address_search/src/cubit/geocoding_cubit.dart';
import 'package:anyhoo_address_search/src/cubit/geocoding_state.dart';
import 'package:anyhoo_address_search/src/geocoding_exception.dart';
import 'package:anyhoo_address_search/src/geocoding_repository.dart';

/// Bottom sheet that searches addresses and returns the one the user taps.
///
/// Searches only run when the user taps Search (or submits), since every
/// search counts against the daily `geocoding` quota.
class AddressSearchSheet extends StatefulWidget {
  const AddressSearchSheet({
    super.key,
    this.strings = const AddressSearchStrings(),
  });

  final AddressSearchStrings strings;

  /// Opens the sheet. Needs a [GeocodingRepository] above [context].
  static Future<GeocodingResult?> show(
    BuildContext context, {
    AddressSearchStrings strings = const AddressSearchStrings(),
  }) {
    final repository = context.read<GeocodingRepository>();
    // Use the design-system surface rather than Material's default sheet color,
    // so the sheet background always matches the design-system text colors.
    return showModalBottomSheet<GeocodingResult>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: context.surface.containerLowest,
      builder: (sheetContext) {
        return BlocProvider(
          create: (_) => GeocodingCubit(repository: repository),
          child: Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
            ),
            child: AddressSearchSheet(strings: strings),
          ),
        );
      },
    );
  }

  @override
  State<AddressSearchSheet> createState() => _AddressSearchSheetState();
}

class _AddressSearchSheetState extends State<AddressSearchSheet> {
  final _queryController = TextEditingController();

  @override
  void dispose() {
    _queryController.dispose();
    super.dispose();
  }

  void _search() {
    context.read<GeocodingCubit>().search(_queryController.text);
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.strings;
    final surface = context.surface;
    final accent = context.accent;

    return SafeArea(
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.6,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            DesignTokens.marginMobile,
            DesignTokens.spacingSm,
            DesignTokens.marginMobile,
            DesignTokens.spacingMd,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                t.title,
                style: AnyhooTypography.headline(HeadlineSize.small)
                    .copyWith(color: surface.primaryText),
              ),
              const SizedBox(height: DesignTokens.spacingMd),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      key: AddressSearchKeys.queryField,
                      controller: _queryController,
                      autofocus: true,
                      textInputAction: TextInputAction.search,
                      onSubmitted: (_) => _search(),
                      cursorColor: accent.primaryFixed,
                      style: AnyhooTypography.body(BodySize.large)
                          .copyWith(color: surface.primaryText),
                      decoration: InputDecoration(
                        hintText: t.hint,
                        hintStyle: AnyhooTypography.body(BodySize.large)
                            .copyWith(color: surface.secondaryText),
                        prefixIcon: Icon(
                          Icons.search,
                          color: surface.secondaryText,
                        ),
                        filled: true,
                        fillColor: surface.containerLow,
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(
                            DesignTokens.radiusMd,
                          ),
                          borderSide: BorderSide(color: surface.outline),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(
                            DesignTokens.radiusMd,
                          ),
                          borderSide: BorderSide(
                            color: accent.primaryFixed,
                            width: 2,
                          ),
                        ),
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: DesignTokens.spacingSm),
                  AnyhooTextButton(
                    key: AddressSearchKeys.searchButton,
                    label: t.button,
                    onPressed: _search,
                  ),
                ],
              ),
              const SizedBox(height: DesignTokens.spacingMd),
              Expanded(
                child: BlocBuilder<GeocodingCubit, GeocodingState>(
                  builder: (context, state) => _results(context, t, state),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _results(
    BuildContext context,
    AddressSearchStrings t,
    GeocodingState state,
  ) {
    if (state.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    final failure = state.failure;
    if (failure != null) {
      return _message(context, _failureText(t, failure));
    }
    final results = state.data;
    if (results == null) {
      return _message(context, t.prompt);
    }
    if (results.isEmpty) {
      return _message(context, t.noResults);
    }

    final surface = context.surface;
    return ListView.separated(
      itemCount: results.length,
      separatorBuilder: (_, _) => Divider(height: 1, color: surface.outline),
      itemBuilder: (context, index) {
        final result = results[index];
        return ListTile(
          key: AddressSearchKeys.result(index),
          contentPadding: EdgeInsets.zero,
          leading: Icon(
            Icons.place_outlined,
            color: context.accent.primaryFixed,
          ),
          title: Text(
            result.displayName,
            style: AnyhooTypography.body(BodySize.large)
                .copyWith(color: surface.primaryText),
          ),
          onTap: () => Navigator.of(context).pop(result),
        );
      },
    );
  }

  Widget _message(BuildContext context, String text) {
    return Center(
      child: Text(
        text,
        style: AnyhooTypography.body(BodySize.medium)
            .copyWith(color: context.surface.secondaryText),
        textAlign: TextAlign.center,
      ),
    );
  }

  static String _failureText(AddressSearchStrings t, GeocodingFailure failure) {
    return switch (failure) {
      GeocodingFailure.unauthenticated => t.signInRequired,
      GeocodingFailure.userQuota => t.quotaUser,
      GeocodingFailure.globalQuota => t.quotaGlobal,
      GeocodingFailure.notConfigured => t.notConfigured,
      GeocodingFailure.failed => t.error,
    };
  }
}
