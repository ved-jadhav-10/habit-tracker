import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/app_database.dart';
import '../../core/db/providers.dart';
import '../../core/settings/providers.dart';
import 'data/food_repository.dart';
import 'domain/nutrition.dart';
import 'domain/open_food_facts.dart';

final foodRepositoryProvider =
    Provider<FoodRepository>((ref) => FoodRepository(ref.watch(appDatabaseProvider)));

final openFoodFactsProvider = Provider<OpenFoodFactsClient>((ref) => OpenFoodFactsClient());

final foodsProvider = StreamProvider<List<Food>>(
  (ref) => ref.watch(foodRepositoryProvider).watchFoods(),
);

final foodDayProvider = StreamProvider.family<List<FoodEntry>, String>(
  (ref, day) => ref.watch(foodRepositoryProvider).watchDay(day),
);

final savedMealsProvider = StreamProvider<List<SavedMealWithItems>>(
  (ref) => ref.watch(foodRepositoryProvider).watchSavedMeals(),
);

final foodGoalsProvider = Provider<FoodGoals>(
  (ref) => FoodGoals.fromSettings(ref.watch(settingsProvider).value ?? const {}),
);
