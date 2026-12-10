import 'package:flutter/material.dart';

/// Centralized application color palette matching the sleek, dark cyberpunk/neon
/// biker aesthetic shown in the UI designs.
class AppColors {
  AppColors._();

  // --- Primary / Neon Emerald & Mint Accents ---
  /// Main vibrant neon mint/emerald green used for primary buttons, active indicators, and glowing highlights
  static const Color primary = Color(0xFF1FD694);

  /// Lighter accent green for glowing edges, ticks, and secondary highlights
  static const Color primaryLight = Color(0xFF4EEBB0);

  /// Darker shade of primary green for pressed states or deep accents
  static const Color primaryDark = Color(0xFF0FB87A);

  /// Soft glow / aura color for neon elements
  static const Color primaryGlow = Color(0x4D1FD694);

  /// Very subtle green tint for subtle chip backgrounds and accents
  static const Color primarySubtle = Color(0x1A1FD694);

  // --- High Contrast Button Text ---
  /// Dark pine-black text used on primary green buttons for crisp readability
  static const Color textOnPrimary = Color(0xFF032015);

  // --- Backgrounds ---
  /// Main deep dark pine/emerald black background for scaffolds and full screens
  static const Color background = Color(0xFF071913);

  /// Even deeper black/forest tone for bottom nav bars and contrast zones
  static const Color backgroundDark = Color(0xFF05140F);

  /// Slightly lighter background tone for headers or layered panels
  static const Color backgroundLight = Color(0xFF0A221B);

  // --- Surfaces & Cards ---
  /// Card background color (Feed cards, profile info tiles, story background)
  static const Color surface = Color(0xFF0D2920);

  /// Slightly elevated or lighter surface for hovered/active cards & dialogs
  static const Color surfaceLight = Color(0xFF13382C);

  /// Darker inset surface for media frames, video wrappers, etc.
  static const Color surfaceDark = Color(0xFF081F18);

  // --- Input Fields ---
  /// Background color for text fields and search bars
  static const Color inputBackground = Color(0xFF0A221B);

  // --- Borders & Outlines ---
  /// Standard subtle border color for cards and containers
  static const Color border = Color(0xFF184838);

  /// Subtle divider and edge outline
  static const Color borderSubtle = Color(0xFF12362A);

  /// Bright border for focused input fields or highlighted media boxes
  static const Color borderFocused = Color(0xFF1FD694);

  /// Lighter border for secondary interactive items
  static const Color borderLight = Color(0xFF225E4B);

  // --- Typography / Text Colors ---
  /// Pure white text for headings, titles, active labels, and main inputs
  static const Color textPrimary = Color(0xFFFFFFFF);

  /// Soft sage / teal-gray for secondary text, subtitles, hint text, and labels
  static const Color textSecondary = Color(0xFF7E9F95);

  /// Muted dark sage for inactive hints, timestamps, and subtle notes
  static const Color textMuted = Color(0xFF55776C);

  /// Disabled text color
  static const Color textDisabled = Color(0xFF3B564E);

  // --- Navigation & App Bars ---
  /// Bottom navigation bar background
  static const Color bottomNavBackground = Color(0xFF061611);

  /// Active tab icon and label color
  static const Color navSelected = Color(0xFF1FD694);

  /// Inactive tab icon and label color
  static const Color navUnselected = Color(0xFF587E73);

  /// AppBar background color
  static const Color appBarBackground = Color(0xFF071913);

  // --- System / Status Colors ---
  /// Danger / error notifications and delete buttons
  static const Color error = Color(0xFFEF4444);

  /// Error banner background
  static const Color errorBackground = Color(0x26EF4444);

  /// Success color
  static const Color success = Color(0xFF1FD694);

  /// Warning color
  static const Color warning = Color(0xFFF59E0B);

  /// Info accent color
  static const Color info = Color(0xFF38BDF8);

  // --- Predefined Gradients ---
  /// Full-screen ambient dark green gradient
  static const LinearGradient backgroundGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      Color(0xFF0B2A20),
      Color(0xFF071913),
      Color(0xFF05140F),
    ],
  );

  /// Card surface gradient
  static const LinearGradient cardGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFF0E2F24),
      Color(0xFF092019),
    ],
  );

  /// Primary button gradient
  static const LinearGradient buttonGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFF2AEAA5),
      Color(0xFF1FD694),
    ],
  );
}

