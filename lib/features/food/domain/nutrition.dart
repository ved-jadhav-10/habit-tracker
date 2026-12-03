import '../../../core/db/app_database.dart';
import '../../../core/db/tables/food.dart';

/// A logged food together with the food it refers to.
class FoodEntry {
  const FoodEntry(this.log, this.food);

  final FoodLog log;
  final Food food;

  double get kcal => food.kcal * log.servings;
  double get protein => food.protein * log.servings;
  double get carbs => food.carbs * log.servings;
  double get fat => food.fat * log.servings;
}

class Nutrition {
  const Nutrition({this.kcal = 0, this.protein = 0, this.carbs = 0, this.fat = 0});

  final double kcal;
  final double protein;
  final double carbs;
  final double fat;

  static const zero = Nutrition();

  Nutrition operator +(Nutrition o) => Nutrition(
        kcal: kcal + o.kcal,
        protein: protein + o.protein,
        carbs: carbs + o.carbs,
        fat: fat + o.fat,
      );
}

Nutrition totalOf(Iterable<FoodEntry> entries) => entries.fold(
      Nutrition.zero,
      (sum, e) => sum + Nutrition(kcal: e.kcal, protein: e.protein, carbs: e.carbs, fat: e.fat),
    );

/// Entries grouped by meal, in breakfast to snack order, including empty meals.
Map<MealType, List<FoodEntry>> byMeal(List<FoodEntry> entries) => {
      for (final m in MealType.values) m: entries.where((e) => e.log.meal == m).toList(),
    };

const mealNames = {
  MealType.breakfast: 'Breakfast',
  MealType.lunch: 'Lunch',
  MealType.dinner: 'Dinner',
  MealType.snack: 'Snacks',
};

/// Daily targets. Zero means no target set.
class FoodGoals {
  const FoodGoals({this.kcal = 2000, this.protein = 100, this.carbs = 250, this.fat = 70});

  final double kcal;
  final double protein;
  final double carbs;
  final double fat;

  FoodGoals copyWith({double? kcal, double? protein, double? carbs, double? fat}) => FoodGoals(
        kcal: kcal ?? this.kcal,
        protein: protein ?? this.protein,
        carbs: carbs ?? this.carbs,
        fat: fat ?? this.fat,
      );

  static FoodGoals fromSettings(Map<String, String> s) {
    double v(String k, double d) => double.tryParse(s[k] ?? '') ?? d;
    const d = FoodGoals();
    return FoodGoals(
      kcal: v('goal_kcal', d.kcal),
      protein: v('goal_protein', d.protein),
      carbs: v('goal_carbs', d.carbs),
      fat: v('goal_fat', d.fat),
    );
  }
}

/// "1.5" for 1.5 servings, "2" for 2.
String formatServings(double s) => s == s.roundToDouble() ? s.toInt().toString() : s.toStringAsFixed(1);

/// Rounded whole number, e.g. calories.
String whole(double v) => v.round().toString();

/// Foods ranked for the add screen: most used first, then most recent.
List<Food> rankFoods(List<Food> foods) {
  final list = [...foods];
  list.sort((a, b) {
    final byUse = b.useCount.compareTo(a.useCount);
    if (byUse != 0) return byUse;
    final x = a.lastUsedAt, y = b.lastUsedAt;
    if (x == null && y == null) return a.name.compareTo(b.name);
    if (x == null) return 1;
    if (y == null) return -1;
    return y.compareTo(x);
  });
  return list;
}

/// Foods whose name or brand contains [query], ignoring case. An empty query returns all.
List<Food> searchFoods(List<Food> foods, String query) {
  final q = query.trim().toLowerCase();
  if (q.isEmpty) return foods;
  return foods.where((f) => f.name.toLowerCase().contains(q) || f.brand.toLowerCase().contains(q)).toList();
}
