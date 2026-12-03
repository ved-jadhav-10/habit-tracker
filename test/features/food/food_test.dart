import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habit_tracker/core/db/app_database.dart';
import 'package:habit_tracker/core/db/tables/food.dart';
import 'package:habit_tracker/core/settings/settings_repository.dart';
import 'package:habit_tracker/features/food/data/food_repository.dart';
import 'package:habit_tracker/features/food/domain/nutrition.dart';
import 'package:habit_tracker/features/food/domain/open_food_facts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  late AppDatabase db;
  late FoodRepository repo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = FoodRepository(db);
  });
  tearDown(() => db.close());

  group('daily log', () {
    test('totals multiply nutrition by servings and group by meal', () async {
      final oats = await repo.createFood(name: 'Oats', servingLabel: '40 g', kcal: 150, protein: 5, carbs: 27, fat: 3);
      final milk = await repo.createFood(name: 'Milk', kcal: 100, protein: 8, carbs: 12, fat: 4);
      await repo.logFood(day: '2026-12-02', meal: MealType.breakfast, food: oats, servings: 2);
      await repo.logFood(day: '2026-12-02', meal: MealType.breakfast, food: milk);
      await repo.logFood(day: '2026-12-02', meal: MealType.lunch, food: milk);
      await repo.logFood(day: '2026-12-03', meal: MealType.lunch, food: milk);

      final entries = await repo.watchDay('2026-12-02').first;
      expect(entries, hasLength(3));
      final total = totalOf(entries);
      expect(total.kcal, 500); // 300 + 100 + 100
      expect(total.protein, 26);

      final meals = byMeal(entries);
      expect(meals[MealType.breakfast], hasLength(2));
      expect(meals[MealType.dinner], isEmpty);
    });

    test('changing servings and removing a log', () async {
      final f = await repo.createFood(name: 'Apple', kcal: 80);
      await repo.logFood(day: '2026-12-02', meal: MealType.snack, food: f);
      final id = (await repo.watchDay('2026-12-02').first).single.log.id;
      await repo.setServings(id, 3);
      expect((await repo.watchDay('2026-12-02').first).single.kcal, 240);
      await repo.deleteLog(id);
      expect(await repo.watchDay('2026-12-02').first, isEmpty);
    });

    test('logging counts uses so frequent foods rank first', () async {
      final a = await repo.createFood(name: 'A');
      final b = await repo.createFood(name: 'B');
      for (var i = 0; i < 3; i++) {
        await repo.logFood(day: '2026-12-02', meal: MealType.snack, food: b);
      }
      await repo.logFood(day: '2026-12-02', meal: MealType.snack, food: a);
      final foods = rankFoods(await repo.watchFoods().first);
      expect(foods.map((f) => f.name), ['B', 'A']);
      expect(foods.first.useCount, 3);
    });

    test('a deleted food is hidden but old logs still show it', () async {
      final f = await repo.createFood(name: 'Pizza', kcal: 300);
      await repo.logFood(day: '2026-12-02', meal: MealType.dinner, food: f);
      await repo.deleteFood(f.id);
      expect(await repo.watchFoods().first, isEmpty);
      expect((await repo.watchDay('2026-12-02').first).single.food.name, 'Pizza');
    });
  });

  test('searching matches name or brand ignoring case', () async {
    await repo.createFood(name: 'Greek yoghurt', brand: 'Fage');
    await repo.createFood(name: 'Bread');
    final foods = await repo.watchFoods().first;
    expect(searchFoods(foods, 'YOGH').single.name, 'Greek yoghurt');
    expect(searchFoods(foods, 'fage').single.name, 'Greek yoghurt');
    expect(searchFoods(foods, ''), hasLength(2));
  });

  test('save a meal then log it in one go', () async {
    final eggs = await repo.createFood(name: 'Eggs', kcal: 70, protein: 6);
    final toast = await repo.createFood(name: 'Toast', kcal: 90);
    await repo.saveMeal('Usual breakfast', [(food: eggs, servings: 2), (food: toast, servings: 1)]);

    final saved = (await repo.watchSavedMeals().first).single;
    expect(saved.meal.name, 'Usual breakfast');
    expect(saved.items, hasLength(2));
    expect(saved.total.kcal, 230);

    await repo.logSavedMeal(day: '2026-12-02', meal: MealType.breakfast, saved: saved);
    final entries = await repo.watchDay('2026-12-02').first;
    expect(entries, hasLength(2));
    expect(totalOf(entries).kcal, 230);

    await repo.deleteSavedMeal(saved.meal.id);
    expect(await repo.watchSavedMeals().first, isEmpty);
  });

  group('Open Food Facts', () {
    const sample = {
      'code': '3017620422003',
      'product_name': 'Hazelnut spread',
      'brands': 'Nutella,Ferrero',
      'nutriments': {
        'energy-kcal_100g': 539,
        'proteins_100g': 6.3,
        'carbohydrates_100g': 57.5,
        'fat_100g': 30.9,
      },
    };

    test('parses a product and keeps the first brand', () {
      final p = OffProduct.fromJson(sample)!;
      expect(p.name, 'Hazelnut spread');
      expect(p.brand, 'Nutella');
      expect(p.kcal, 539);
      expect(p.carbs, 57.5);
    });

    test('falls back to kilojoules and skips unnamed products', () {
      final p = OffProduct.fromJson({
        'code': '1',
        'product_name': 'Juice',
        'nutriments': {'energy_100g': 418.4},
      })!;
      expect(p.kcal, closeTo(100, 0.01));
      expect(OffProduct.fromJson({'code': '2', 'product_name': ' '}), isNull);
    });

    test('search and barcode lookup go through the client', () async {
      final client = OpenFoodFactsClient(MockClient((req) async {
        if (req.url.path == '/cgi/search.pl') {
          expect(req.url.queryParameters['search_terms'], 'nutella');
          return http.Response(
              jsonEncode({
                'products': [sample, {'product_name': ''}]
              }),
              200);
        }
        if (req.url.path.endsWith('/3017620422003.json')) {
          return http.Response(jsonEncode({'status': 1, 'product': sample}), 200);
        }
        return http.Response(jsonEncode({'status': 0}), 200);
      }));

      expect(await client.search('nutella'), hasLength(1));
      expect((await client.byBarcode('3017620422003'))!.name, 'Hazelnut spread');
      expect(await client.byBarcode('0000'), isNull);
    });

    test('a product is cached once per barcode', () async {
      final p = OffProduct.fromJson(sample)!;
      final a = await repo.cacheOffProduct(p);
      final b = await repo.cacheOffProduct(p);
      expect(b.id, a.id);
      expect(a.source, FoodSource.off);
      expect(await repo.watchFoods().first, hasLength(1));
    });
  });

  test('goals read from settings with defaults', () async {
    final settings = SettingsRepository(db);
    await settings.set('goal_kcal', '2400');
    final goals = FoodGoals.fromSettings(await settings.watchAll().first);
    expect(goals.kcal, 2400);
    expect(goals.protein, 100); // default
  });
}
