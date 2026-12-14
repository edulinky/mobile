import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Clock and battery icons that are readable on the screen behind them. Set
/// explicitly because `SystemUiOverlayStyle.dark`/`.light` also paint Android's
/// navigation bar black.
abstract final class StatusBar {
  /// The app-wide default: nearly every screen is light.
  static const darkIcons = SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark, // Android
    statusBarBrightness: Brightness.light, // iOS: the bar's background
  );

  /// For a dark screen.
  static const lightIcons = SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    statusBarBrightness: Brightness.dark,
  );
}
