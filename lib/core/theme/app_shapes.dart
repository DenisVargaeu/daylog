import 'package:flutter/painting.dart';

/// Material 3 Expressive flat shape and spacing tokens inspired by Android 16.
abstract final class AppShapes {
  static const double heroRadius = 22.0;
  static const double containerRadius = 16.0;
  static const double itemInnerRadius = 4.0;
  static const double inputRadius = 14.0;
  static const double chipRadius = 12.0;
  static const double fabRadius = 18.0;

  static const BorderRadius heroBorderRadius =
      BorderRadius.all(Radius.circular(heroRadius));
  static const BorderRadius containerBorderRadius =
      BorderRadius.all(Radius.circular(containerRadius));
  static const BorderRadius inputBorderRadius =
      BorderRadius.all(Radius.circular(inputRadius));

  /// Computes Android 16 grouped-list item corner radius based on index & length.
  static BorderRadius groupedItemRadius(int index, int count) {
    if (count <= 1) {
      return containerBorderRadius;
    }
    if (index == 0) {
      return const BorderRadius.only(
        topLeft: Radius.circular(containerRadius),
        topRight: Radius.circular(containerRadius),
        bottomLeft: Radius.circular(itemInnerRadius),
        bottomRight: Radius.circular(itemInnerRadius),
      );
    }
    if (index == count - 1) {
      return const BorderRadius.only(
        topLeft: Radius.circular(itemInnerRadius),
        topRight: Radius.circular(itemInnerRadius),
        bottomLeft: Radius.circular(containerRadius),
        bottomRight: Radius.circular(containerRadius),
      );
    }
    return const BorderRadius.all(Radius.circular(itemInnerRadius));
  }
}

/// Consistent spacing scale for native Android rhythm.
abstract final class AppSpacing {
  static const double xxs = 4.0;
  static const double xs = 8.0;
  static const double sm = 12.0;
  static const double md = 16.0;
  static const double lg = 20.0;
  static const double xl = 24.0;
  static const double xxl = 32.0;

  static const EdgeInsets pagePadding =
      EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0);
  static const EdgeInsets sectionPadding = EdgeInsets.all(20.0);
}
