import 'package:flutter/material.dart';

/// How an app plugs its translations into the shell. Part of `AppShellSpec`.
///
/// All three are callbacks because the translations are generated inside each
/// app (for example by slang), so a package cannot import them.
class const LocaleInfo({
  /// Sets up translations before the first frame, for example `LocaleSettings.useDeviceLocale`.
  final Future<void> Function()? init,

  /// Wraps the whole app, for example in the generated `TranslationProvider`.
  final Widget Function(Widget child)? wrapRoot,

  /// The locale the `MaterialApp` should use, for example `TranslationProvider.of(context).flutterLocale`.
  final Locale? Function(BuildContext context)? localeOf,
});
