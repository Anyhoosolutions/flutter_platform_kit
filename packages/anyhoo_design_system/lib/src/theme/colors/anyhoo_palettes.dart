import 'package:anyhoo_design_system/src/theme/colors/app_colors.dart';
import 'package:anyhoo_design_system/src/theme/colors/default_app_colors.dart';
import 'package:anyhoo_design_system/src/theme/colors/palette_spec.dart';
import 'package:flutter/material.dart';

/// The light and dark colours shared by Anyhoo apps: navy, forest, sunset and plum.
///
/// An app lists the ones it offers in its own theme enum, next to any palette only it uses, and passes the pair to
/// `AnyhooTheme.light(colors: ...)` and `AnyhooTheme.dark(colors: ...)`.
abstract final class AnyhooPalettes {
  // ---------------------------------------------------------------------------
  // Navy: the design system's own navy palette.
  // ---------------------------------------------------------------------------
  static AppColors get navyLight => lightNavyAppColors;
  static AppColors get navyDark => darkNavyAppColors;

  // ---------------------------------------------------------------------------
  // Forest: calm greens on warm off-white / deep green-black.
  // ---------------------------------------------------------------------------
  static final AppColors forestLight = const PaletteSpec(
    brightness: Brightness.light,
    background: Color(0xFFF7F8F3),
    backgroundLow: Color(0xFFEFF2E8),
    containerLowest: Color(0xFFFFFFFF),
    containerLow: Color(0xFFF1F4EC),
    containerHigh: Color(0xFFE3E9DA),
    containerHighest: Color(0xFFD3DCC7),
    text: Color(0xFF1A2416),
    textMuted: Color(0xFF55624E),
    outline: Color(0xFFC3CDB7),
    primary: Color(0xFF2F6B3A),
    onPrimary: Color(0xFFFFFFFF),
    primaryContainer: Color(0xFFCDEBCB),
    onPrimaryContainer: Color(0xFF0D3815),
    inversePrimary: Color(0xFF8FD18F),
    secondaryContainer: Color(0xFFE6E2CF),
    onSecondaryContainer: Color(0xFF4A4630),
    barBackground: Color(0xFFF1F4EC),
  ).toAppColors();

  static final AppColors forestDark = const PaletteSpec(
    brightness: Brightness.dark,
    background: Color(0xFF0F140E),
    backgroundLow: Color(0xFF151C14),
    containerLowest: Color(0xFF121811),
    containerLow: Color(0xFF1A2219),
    containerHigh: Color(0xFF242E22),
    containerHighest: Color(0xFF2F3A2C),
    text: Color(0xFFE3EADC),
    textMuted: Color(0xFFA3B09A),
    outline: Color(0xFF3A4836),
    primary: Color(0xFF7CC47F),
    onPrimary: Color(0xFF0B2A10),
    primaryContainer: Color(0xFF1F4D26),
    onPrimaryContainer: Color(0xFFCDEBCB),
    inversePrimary: Color(0xFF2F6B3A),
    secondaryContainer: Color(0xFF34321F),
    onSecondaryContainer: Color(0xFFE6E2CF),
    barBackground: Color(0xFF151C14),
    error: Color(0xFFF87171),
    warning: Color(0xFFFBBF24),
    success: Color(0xFF34D399),
  ).toAppColors();

  // ---------------------------------------------------------------------------
  // Sunset: warm coral accent on cream / dark warm brown.
  // ---------------------------------------------------------------------------
  static final AppColors sunsetLight = const PaletteSpec(
    brightness: Brightness.light,
    background: Color(0xFFFFF8F3),
    backgroundLow: Color(0xFFFBEFE6),
    containerLowest: Color(0xFFFFFFFF),
    containerLow: Color(0xFFFCF1E9),
    containerHigh: Color(0xFFF5E1D3),
    containerHighest: Color(0xFFEDD0BD),
    text: Color(0xFF2A1A14),
    textMuted: Color(0xFF6E5348),
    outline: Color(0xFFE2C6B6),
    primary: Color(0xFFD9480F),
    onPrimary: Color(0xFFFFFFFF),
    primaryContainer: Color(0xFFFFDCCB),
    onPrimaryContainer: Color(0xFF5C1A00),
    inversePrimary: Color(0xFFFFA77F),
    secondaryContainer: Color(0xFFFCE7B8),
    onSecondaryContainer: Color(0xFF5A4100),
    barBackground: Color(0xFFFCF1E9),
  ).toAppColors();

  static final AppColors sunsetDark = const PaletteSpec(
    brightness: Brightness.dark,
    background: Color(0xFF17100D),
    backgroundLow: Color(0xFF1E1511),
    containerLowest: Color(0xFF1A120F),
    containerLow: Color(0xFF241A15),
    containerHigh: Color(0xFF30231C),
    containerHighest: Color(0xFF3D2D24),
    text: Color(0xFFF5E6DC),
    textMuted: Color(0xFFC0A595),
    outline: Color(0xFF4D3A2F),
    primary: Color(0xFFFF8A57),
    onPrimary: Color(0xFF3A1000),
    primaryContainer: Color(0xFF7A2A06),
    onPrimaryContainer: Color(0xFFFFDCCB),
    inversePrimary: Color(0xFFD9480F),
    secondaryContainer: Color(0xFF4A3608),
    onSecondaryContainer: Color(0xFFFCE7B8),
    barBackground: Color(0xFF1E1511),
    error: Color(0xFFF87171),
    warning: Color(0xFFFBBF24),
    success: Color(0xFF34D399),
  ).toAppColors();

  // ---------------------------------------------------------------------------
  // Plum: violet accent on cool lavender-grey / near-black purple.
  // ---------------------------------------------------------------------------
  static final AppColors plumLight = const PaletteSpec(
    brightness: Brightness.light,
    background: Color(0xFFFAF8FC),
    backgroundLow: Color(0xFFF2EEF7),
    containerLowest: Color(0xFFFFFFFF),
    containerLow: Color(0xFFF4F0F9),
    containerHigh: Color(0xFFE8E1F0),
    containerHighest: Color(0xFFDAD0E6),
    text: Color(0xFF1E1726),
    textMuted: Color(0xFF5E5469),
    outline: Color(0xFFCFC4DB),
    primary: Color(0xFF6D3FC0),
    onPrimary: Color(0xFFFFFFFF),
    primaryContainer: Color(0xFFE9DDFF),
    onPrimaryContainer: Color(0xFF2B0B63),
    inversePrimary: Color(0xFFC6A8FF),
    secondaryContainer: Color(0xFFFCDDEB),
    onSecondaryContainer: Color(0xFF5E1739),
    barBackground: Color(0xFFF4F0F9),
  ).toAppColors();

  static final AppColors plumDark = const PaletteSpec(
    brightness: Brightness.dark,
    background: Color(0xFF110D17),
    backgroundLow: Color(0xFF17121F),
    containerLowest: Color(0xFF140F1B),
    containerLow: Color(0xFF1D1726),
    containerHigh: Color(0xFF282033),
    containerHighest: Color(0xFF342A41),
    text: Color(0xFFECE4F5),
    textMuted: Color(0xFFADA1BC),
    outline: Color(0xFF3F3450),
    primary: Color(0xFFB794FF),
    onPrimary: Color(0xFF2A0B5E),
    primaryContainer: Color(0xFF4A2690),
    onPrimaryContainer: Color(0xFFE9DDFF),
    inversePrimary: Color(0xFF6D3FC0),
    secondaryContainer: Color(0xFF5A1F3D),
    onSecondaryContainer: Color(0xFFFCDDEB),
    barBackground: Color(0xFF17121F),
    error: Color(0xFFF87171),
    warning: Color(0xFFFBBF24),
    success: Color(0xFF34D399),
  ).toAppColors();
}
