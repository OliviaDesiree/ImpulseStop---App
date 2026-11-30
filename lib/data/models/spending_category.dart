/// Spending categories the user can rank during onboarding.
///
/// Icons and colours are a presentation concern and live in the UI layer
/// (see `core/widgets/category_visuals.dart`), not here.
enum SpendingCategory {
  fashion('Fashion & clothing'),
  electronics('Electronics & gadgets'),
  foodAndDrink('Food & drinks out'),
  entertainment('Entertainment & games'),
  beauty('Beauty & self-care'),
  home('Home & garden'),
  hobbies('Hobbies & sport'),
  travel('Travel & trips'),
  other('Other');

  const SpendingCategory(this.label);

  /// Human-readable, non-judgemental label.
  final String label;

  static SpendingCategory? tryParse(Object? name) {
    for (final value in values) {
      if (value.name == name) return value;
    }
    return null;
  }
}
