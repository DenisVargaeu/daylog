import 'package:flutter/material.dart';

/// Tonal color triplet for a distinct journal category, tuned for clean
/// Material 3 Expressive contrast in both light and dark themes.
@immutable
class CategoryTone {
  const CategoryTone({
    required this.accent,
    required this.container,
    required this.onContainer,
  });

  final Color accent;
  final Color container;
  final Color onContainer;
}

/// Semantic color identities for every Daylog journal category so users can
/// recognize water (blue), activity/sport (green), food (warm orange),
/// sleep (indigo), habits (teal), mood (amber), body (slate), and notes (rose)
/// at a single glance.
abstract final class SectionColors {
  static CategoryTone mood(Brightness brightness) =>
      brightness == Brightness.dark
          ? const CategoryTone(
              accent: Color(0xFFF5BF5B),
              container: Color(0xFF423112),
              onContainer: Color(0xFFFFDEA6),
            )
          : const CategoryTone(
              accent: Color(0xFFB77610),
              container: Color(0xFFFFEBC7),
              onContainer: Color(0xFF4E3000),
            );

  static CategoryTone sleep(Brightness brightness) =>
      brightness == Brightness.dark
          ? const CategoryTone(
              accent: Color(0xFFA8B3FF),
              container: Color(0xFF252B5C),
              onContainer: Color(0xFFDFE3FF),
            )
          : const CategoryTone(
              accent: Color(0xFF4B55B5),
              container: Color(0xFFE1E5FF),
              onContainer: Color(0xFF1A2269),
            );

  static CategoryTone hydration(Brightness brightness) =>
      brightness == Brightness.dark
          ? const CategoryTone(
              accent: Color(0xFF6BC7FF),
              container: Color(0xFF103752),
              onContainer: Color(0xFFCDEAFF),
            )
          : const CategoryTone(
              accent: Color(0xFF0E74B8),
              container: Color(0xFFD6EEFF),
              onContainer: Color(0xFF003254),
            );

  static CategoryTone food(Brightness brightness) =>
      brightness == Brightness.dark
          ? const CategoryTone(
              accent: Color(0xFFFFA072),
              container: Color(0xFF4F2613),
              onContainer: Color(0xFFFFDCCB),
            )
          : const CategoryTone(
              accent: Color(0xFFC85722),
              container: Color(0xFFFFE1D2),
              onContainer: Color(0xFF531E05),
            );

  static CategoryTone activity(Brightness brightness) =>
      brightness == Brightness.dark
          ? const CategoryTone(
              accent: Color(0xFF6CE0A3),
              container: Color(0xFF123F2A),
              onContainer: Color(0xFFC7F7DB),
            )
          : const CategoryTone(
              accent: Color(0xFF1B8653),
              container: Color(0xFFD2F5E1),
              onContainer: Color(0xFF034124),
            );

  static CategoryTone habits(Brightness brightness) =>
      brightness == Brightness.dark
          ? const CategoryTone(
              accent: Color(0xFF67D9D5),
              container: Color(0xFF103E3D),
              onContainer: Color(0xFFC7F6F4),
            )
          : const CategoryTone(
              accent: Color(0xFF0C7C79),
              container: Color(0xFFD0F2F1),
              onContainer: Color(0xFF003B39),
            );

  static CategoryTone body(Brightness brightness) =>
      brightness == Brightness.dark
          ? const CategoryTone(
              accent: Color(0xFFA9C0D4),
              container: Color(0xFF243340),
              onContainer: Color(0xFFDAE7F2),
            )
          : const CategoryTone(
              accent: Color(0xFF4F667A),
              container: Color(0xFFE0EAF2),
              onContainer: Color(0xFF1D3040),
            );

  static CategoryTone notes(Brightness brightness) =>
      brightness == Brightness.dark
          ? const CategoryTone(
              accent: Color(0xFFF2A1C1),
              container: Color(0xFF4A2134),
              onContainer: Color(0xFFFFD8E6),
            )
          : const CategoryTone(
              accent: Color(0xFFA3456B),
              container: Color(0xFFFFDCE8),
              onContainer: Color(0xFF4D152C),
            );

  static CategoryTone energy(Brightness brightness) =>
      brightness == Brightness.dark
          ? const CategoryTone(
              accent: Color(0xFFD4A8FF),
              container: Color(0xFF392352),
              onContainer: Color(0xFFEFDEFF),
            )
          : const CategoryTone(
              accent: Color(0xFF7B49A8),
              container: Color(0xFFF0E2FF),
              onContainer: Color(0xFF341454),
            );

  static CategoryTone reading(Brightness brightness) =>
      brightness == Brightness.dark
          ? const CategoryTone(
              accent: Color(0xFFE6B580),
              container: Color(0xFF473018),
              onContainer: Color(0xFFFFE2C2),
            )
          : const CategoryTone(
              accent: Color(0xFF8C5319),
              container: Color(0xFFFCE6CE),
              onContainer: Color(0xFF452404),
            );

  static CategoryTone medications(Brightness brightness) =>
      brightness == Brightness.dark
          ? const CategoryTone(
              accent: Color(0xFF7BE0CE),
              container: Color(0xFF103F38),
              onContainer: Color(0xFFC5F7EE),
            )
          : const CategoryTone(
              accent: Color(0xFF0E7A69),
              container: Color(0xFFCFF4ED),
              onContainer: Color(0xFF003B31),
            );
}
