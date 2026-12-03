import 'package:drift/drift.dart';

import 'common.dart';

/// Where a food came from: typed in by you, or cached from Open Food Facts.
enum FoodSource { custom, off }

enum MealType { breakfast, lunch, dinner, snack }

/// A food with its nutrition for one serving ([servingLabel], e.g. "100 g").
/// Every food you log is kept here, so recent foods work offline.
class Foods extends Table with SyncColumns {
  TextColumn get name => text()();
  TextColumn get brand => text().withDefault(const Constant(''))();
  TextColumn get barcode => text().nullable()();
  TextColumn get source => textEnum<FoodSource>().withDefault(Constant(FoodSource.custom.name))();
  TextColumn get servingLabel => text().withDefault(const Constant('1 serving'))();
  RealColumn get kcal => real().withDefault(const Constant(0))();
  RealColumn get protein => real().withDefault(const Constant(0))();
  RealColumn get carbs => real().withDefault(const Constant(0))();
  RealColumn get fat => real().withDefault(const Constant(0))();
  IntColumn get useCount => integer().withDefault(const Constant(0))();
  DateTimeColumn get lastUsedAt => dateTime().nullable()();

  @override
  List<Set<Column>> get uniqueKeys => [
        {barcode},
      ];
}

/// One food eaten at one meal on one day. [servings] multiplies the food's serving.
class FoodLogs extends Table with SyncColumns {
  TextColumn get day => text()();
  TextColumn get meal => textEnum<MealType>()();
  TextColumn get foodId => text().references(Foods, #id)();
  RealColumn get servings => real().withDefault(const Constant(1))();
}

/// A named group of foods you eat together, e.g. "My usual breakfast".
class SavedMeals extends Table with SyncColumns {
  TextColumn get name => text()();
}

class SavedMealItems extends Table with SyncColumns {
  TextColumn get mealId => text().references(SavedMeals, #id)();
  TextColumn get foodId => text().references(Foods, #id)();
  RealColumn get servings => real().withDefault(const Constant(1))();
}
