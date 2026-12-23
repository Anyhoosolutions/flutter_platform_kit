import 'package:flutter/material.dart';

/// The texts the gate shows. The app passes its own (translated) ones.
class UpdateRequiredStrings {
  const UpdateRequiredStrings({
    this.title = 'Update required',
    this.body = 'This version of the app is no longer supported. Please update to keep using it.',
    this.button = 'Update',
    this.bannerText = 'A new version is available.',
    this.later = 'Later',
    this.storeError =
        'Could not open the store. Please search for the app there.',
  });

  final String title;
  final String body;

  /// The button that opens the store, on the page and in the banner.
  final String button;
  final String bannerText;

  /// Closes the banner.
  final String later;

  /// Shown when no store link could be opened.
  final String storeError;
}

/// Takes the place of the whole app when the version is below the minimum. It offers no way past it, and the back
/// button does nothing.
class UpdateRequiredPage extends StatelessWidget {
  const UpdateRequiredPage({
    super.key,
    required this.strings,
    required this.onOpenStore,
    this.logo,
    this.showStoreError = false,
  });

  final UpdateRequiredStrings strings;

  /// Opens the store.
  final VoidCallback onOpenStore;

  /// The app's logo or an illustration.
  final Widget? logo;

  /// Show [UpdateRequiredStrings.storeError] under the button.
  final bool showStoreError;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return PopScope(
      canPop: false,
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(32),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (logo != null) ...[logo!, const SizedBox(height: 32)],
                    Text(
                      strings.title,
                      style: theme.textTheme.headlineSmall,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      strings.body,
                      style: theme.textTheme.bodyLarge,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 32),
                    FilledButton(
                      onPressed: onOpenStore,
                      child: Text(strings.button),
                    ),
                    if (showStoreError) ...[
                      const SizedBox(height: 16),
                      Text(
                        strings.storeError,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.error,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
