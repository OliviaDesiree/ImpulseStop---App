import 'package:material_ui/material_ui.dart';

/// Responsive layout tokens.
///
/// Layouts never use fixed widths. They are fluid, and readable content is
/// capped with *max* widths only, so every screen holds at ~400px (the
/// expected mobile port) and scales up on desktop/web.
abstract final class Breakpoints {
  /// Below this width we use a bottom navigation bar; above it a side rail.
  static const double medium = 600;

  /// Above this width the navigation rail is extended with labels.
  static const double expanded = 1000;

  /// Max width for reading-oriented content (forms, reflection cards).
  static const double readableMaxWidth = 640;

  /// Max width for dashboard-style content (home, history).
  static const double contentMaxWidth = 960;

  static bool isCompact(BuildContext context) =>
      MediaQuery.sizeOf(context).width < medium;
}

/// Centers [child] and caps its width at [maxWidth], with side padding that
/// adapts to the available space. Use as the root of scrollable page bodies.
class ConstrainedContent extends StatelessWidget {
  const ConstrainedContent({
    required this.child,
    super.key,
    this.maxWidth = Breakpoints.contentMaxWidth,
  });

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final horizontal = Breakpoints.isCompact(context) ? 16.0 : 24.0;
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: horizontal),
          child: child,
        ),
      ),
    );
  }
}
