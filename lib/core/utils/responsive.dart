import 'package:material_ui/material_ui.dart';

enum ScreenSize { compact, medium, expanded }

ScreenSize screenSizeFromWidth(double width) {
  if (width < 700) return ScreenSize.compact;
  if (width < 1100) return ScreenSize.medium;
  return ScreenSize.expanded;
}

ScreenSize screenSizeOf(BuildContext context) {
  return screenSizeFromWidth(MediaQuery.sizeOf(context).width);
}

extension ScreenSizeX on ScreenSize {
  bool get isCompact => this == ScreenSize.compact;
  bool get isMedium => this == ScreenSize.medium;
  bool get isExpanded => this == ScreenSize.expanded;
  bool get usesBottomNavigation => this == ScreenSize.compact;
  bool get showsCartPanel => this == ScreenSize.expanded;
}

double pagePadding(ScreenSize size) {
  return switch (size) {
    ScreenSize.compact => 16,
    ScreenSize.medium => 24,
    ScreenSize.expanded => 32,
  };
}
