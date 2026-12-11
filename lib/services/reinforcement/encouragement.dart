import 'package:flutter/foundation.dart';

/// Where an [Encouragement] will be shown.
///
/// The surface changes the tense and the length of the copy, never the facts
/// behind it.
enum EncouragementSurface {
  /// Immediately after the user chose to let a purchase go.
  afterLettingGo,

  /// Immediately after the user chose to decide later.
  afterPostponing,

  /// On the home screen, when the user opens the app.
  appOpen,
}

/// One short piece of reinforcing copy.
@immutable
class Encouragement {
  const Encouragement({
    required this.message,
    this.highlight,
    this.fromModel = false,
  });

  /// One or two sentences framing restraint as a capability the user is
  /// building, rather than something they went without.
  final String message;

  /// Optional short figure to show prominently, e.g. "3 this month".
  final String? highlight;

  /// True when a language model chose the wording. The figures inside are
  /// computed on device either way. Exposed for tests and for the demo, and
  /// never shown to the user.
  final bool fromModel;

  Encouragement copyWith({
    String? message,
    String? highlight,
    bool? fromModel,
  }) => Encouragement(
    message: message ?? this.message,
    highlight: highlight ?? this.highlight,
    fromModel: fromModel ?? this.fromModel,
  );

  @override
  bool operator ==(Object other) =>
      other is Encouragement &&
      other.message == message &&
      other.highlight == highlight &&
      other.fromModel == fromModel;

  @override
  int get hashCode => Object.hash(message, highlight, fromModel);
}
