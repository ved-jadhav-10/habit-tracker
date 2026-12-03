import 'package:drift/drift.dart';

import '../../../core/db/app_database.dart';
import '../../../core/db/tables/common.dart';
import '../../../core/db/tables/food.dart';
import '../domain/nutrition.dart';
import '../domain/open_food_facts.dart';

/// A saved meal with its foods.
class SavedMealWithItems {
  const SavedMealWithItems(this.meal, this.items);

  final SavedMeal meal;
  final List<({SavedMealItem item, Food food})> items;

  Nutrition get total => items.fold(
        Nutrition.zero,
        (sum, i) =>
            sum +
            Nutrition(
              kcal: i.food.kcal * i.item.servings,
              protein: i.food.protein * i.item.servings,
              carbs: i.food.carbs * i.item.servings,
              fat: i.food.fat * i.item.servings,
            ),
      );
}

class FoodRepository {
  FoodRepository(this._db);

  final AppDatabase _db;

  // ---- foods ----

  Stream<List<Food>> watchFoods() {
    final q = _db.select(_db.foods)..where((f) => f.deletedAt.isNull());
    return q.watch();
  }

  Future<Food> createFood({
    required String name,
    String brand = '',
    String servingLabel = '1 serving',
    double kcal = 0,
    double protein = 0,
    double carbs = 0,
    double fat = 0,
  }) {
    return _db.into(_db.foods).insertReturning(
          FoodsCompanion.insert(
            name: name,
            brand: Value(brand),
            servingLabel: Value(servingLabel),
            kcal: Value(kcal),
            protein: Value(protein),
            carbs: Value(carbs),
            fat: Value(fat),
          ),
        );
  }

  Future<void> updateFood(
    String id, {
    required String name,
    String brand = '',
    required String servingLabel,
    required double kcal,
    required double protein,
    required double carbs,
    required double fat,
  }) {
    return (_db.update(_db.foods)..where((f) => f.id.equals(id))).write(
      FoodsCompanion(
        name: Value(name),
        brand: Value(brand),
        servingLabel: Value(servingLabel),
        kcal: Value(kcal),
        protein: Value(protein),
        carbs: Value(carbs),
        fat: Value(fat),
        updatedAt: Value(utcNow()),
      ),
    );
  }

  /// Hides a food from search. Past logs of it keep working.
  Future<void> deleteFood(String id) {
    return (_db.update(_db.foods)..where((f) => f.id.equals(id)))
        .write(FoodsCompanion(deletedAt: Value(utcNow()), updatedAt: Value(utcNow())));
  }

  /// Stores an Open Food Facts product locally (once per barcode) and returns it.
  Future<Food> cacheOffProduct(OffProduct p) async {
    if (p.barcode.isNotEmpty) {
      final existing =
          await (_db.select(_db.foods)..where((f) => f.barcode.equals(p.barcode))).getSingleOrNull();
      if (existing != null) {
        if (existing.deletedAt != null) {
          await (_db.update(_db.foods)..where((f) => f.id.equals(existing.id)))
              .write(FoodsCompanion(deletedAt: const Value(null), updatedAt: Value(utcNow())));
        }
        return existing;
      }
    }
    return _db.into(_db.foods).insertReturning(
          FoodsCompanion.insert(
            name: p.name,
            brand: Value(p.brand),
            barcode: Value(p.barcode.isEmpty ? null : p.barcode),
            source: const Value(FoodSource.off),
            servingLabel: const Value('100 g'),
            kcal: Value(p.kcal),
            protein: Value(p.protein),
            carbs: Value(p.carbs),
            fat: Value(p.fat),
          ),
        );
  }

  // ---- daily log ----

  Stream<List<FoodEntry>> watchDay(String day) {
    final q = _db.select(_db.foodLogs).join([
      innerJoin(_db.foods, _db.foods.id.equalsExp(_db.foodLogs.foodId)),
    ])
      ..where(_db.foodLogs.day.equals(day) & _db.foodLogs.deletedAt.isNull())
      ..orderBy([OrderingTerm.asc(_db.foodLogs.createdAt)]);
    return q.watch().map(_entries);
  }

  /// Entries for every day from [from] to [to] inclusive, for weekly summaries.
  Stream<List<FoodEntry>> watchRange(String from, String to) {
    final q = _db.select(_db.foodLogs).join([
      innerJoin(_db.foods, _db.foods.id.equalsExp(_db.foodLogs.foodId)),
    ])
      ..where(_db.foodLogs.day.isBiggerOrEqualValue(from) &
          _db.foodLogs.day.isSmallerOrEqualValue(to) &
          _db.foodLogs.deletedAt.isNull());
    return q.watch().map(_entries);
  }

  List<FoodEntry> _entries(List<TypedResult> rows) => [
        for (final r in rows) FoodEntry(r.readTable(_db.foodLogs), r.readTable(_db.foods)),
      ];

  Future<void> logFood({
    required String day,
    required MealType meal,
    required Food food,
    double servings = 1,
  }) async {
    await _db.transaction(() async {
      await _db.into(_db.foodLogs).insert(
            FoodLogsCompanion.insert(day: day, meal: meal, foodId: food.id, servings: Value(servings)),
          );
      // Read the current count so logging several of the same food in a row adds up.
      final current = await (_db.select(_db.foods)..where((f) => f.id.equals(food.id))).getSingle();
      await (_db.update(_db.foods)..where((f) => f.id.equals(food.id))).write(
        FoodsCompanion(useCount: Value(current.useCount + 1), lastUsedAt: Value(utcNow())),
      );
    });
  }

  Future<void> setServings(String logId, double servings) {
    return (_db.update(_db.foodLogs)..where((l) => l.id.equals(logId)))
        .write(FoodLogsCompanion(servings: Value(servings), updatedAt: Value(utcNow())));
  }

  Future<void> deleteLog(String logId) {
    return (_db.update(_db.foodLogs)..where((l) => l.id.equals(logId)))
        .write(FoodLogsCompanion(deletedAt: Value(utcNow()), updatedAt: Value(utcNow())));
  }

  // ---- saved meals ----

  Stream<List<SavedMealWithItems>> watchSavedMeals() {
    final q = _db.select(_db.savedMeals).join([
      leftOuterJoin(
        _db.savedMealItems,
        _db.savedMealItems.mealId.equalsExp(_db.savedMeals.id) & _db.savedMealItems.deletedAt.isNull(),
      ),
      leftOuterJoin(_db.foods, _db.foods.id.equalsExp(_db.savedMealItems.foodId)),
    ])
      ..where(_db.savedMeals.deletedAt.isNull())
      ..orderBy([OrderingTerm.asc(_db.savedMeals.name)]);
    return q.watch().map((rows) {
      final meals = <String, SavedMealWithItems>{};
      for (final r in rows) {
        final meal = r.readTable(_db.savedMeals);
        final entry = meals.putIfAbsent(meal.id, () => SavedMealWithItems(meal, []));
        final item = r.readTableOrNull(_db.savedMealItems);
        final food = r.readTableOrNull(_db.foods);
        if (item != null && food != null) entry.items.add((item: item, food: food));
      }
      return meals.values.toList();
    });
  }

  /// Saves foods as a named meal, e.g. everything you logged at breakfast.
  Future<void> saveMeal(String name, List<({Food food, double servings})> items) {
    return _db.transaction(() async {
      final meal = await _db.into(_db.savedMeals).insertReturning(SavedMealsCompanion.insert(name: name));
      for (final i in items) {
        await _db.into(_db.savedMealItems).insert(
              SavedMealItemsCompanion.insert(mealId: meal.id, foodId: i.food.id, servings: Value(i.servings)),
            );
      }
    });
  }

  Future<void> deleteSavedMeal(String id) {
    return (_db.update(_db.savedMeals)..where((m) => m.id.equals(id)))
        .write(SavedMealsCompanion(deletedAt: Value(utcNow()), updatedAt: Value(utcNow())));
  }

  /// Logs every food in a saved meal at once.
  Future<void> logSavedMeal({
    required String day,
    required MealType meal,
    required SavedMealWithItems saved,
  }) async {
    for (final i in saved.items) {
      await logFood(day: day, meal: meal, food: i.food, servings: i.item.servings);
    }
  }
}
