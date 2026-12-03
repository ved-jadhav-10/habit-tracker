import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/db/app_database.dart';
import '../../../core/db/tables/food.dart';
import '../../../core/theme/colors.dart';
import '../../../core/theme/typography.dart';
import '../data/food_repository.dart';
import '../domain/nutrition.dart';
import '../domain/open_food_facts.dart';
import '../providers.dart';
import 'barcode_scanner_screen.dart';
import 'food_form_sheet.dart';
import 'serving_sheet.dart';

/// Pick something to log at [meal] on [day]: a remembered food, an online result,
/// a saved meal, or a brand new custom food.
class AddFoodScreen extends ConsumerStatefulWidget {
  const AddFoodScreen({super.key, required this.day, required this.meal});

  final String day;
  final MealType meal;

  @override
  ConsumerState<AddFoodScreen> createState() => _AddFoodScreenState();
}

class _AddFoodScreenState extends ConsumerState<AddFoodScreen> {
  final _query = TextEditingController();
  List<OffProduct>? _online;
  bool _searching = false;
  String? _error;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  Future<void> _logFood(Food food) async {
    final servings = await showServingSheet(context, food: food);
    if (servings == null) return;
    await ref.read(foodRepositoryProvider).logFood(
          day: widget.day,
          meal: widget.meal,
          food: food,
          servings: servings,
        );
    if (mounted) Navigator.pop(context);
  }

  Future<void> _searchOnline() async {
    final q = _query.text.trim();
    if (q.isEmpty) return;
    setState(() {
      _searching = true;
      _error = null;
    });
    try {
      final results = await ref.read(openFoodFactsProvider).search(q);
      if (mounted) setState(() => _online = results);
    } catch (_) {
      if (mounted) setState(() => _error = 'Could not reach the food database. Check your connection.');
    } finally {
      if (mounted) setState(() => _searching = false);
    }
  }

  Future<void> _logOnline(OffProduct p) async {
    final food = await ref.read(foodRepositoryProvider).cacheOffProduct(p);
    if (mounted) await _logFood(food);
  }

  Future<void> _createFood() async {
    final id = await showFoodForm(context, name: _query.text.trim());
    if (id == null || !mounted) return;
    final foods = await ref.read(foodRepositoryProvider).watchFoods().first;
    final food = foods.where((f) => f.id == id).firstOrNull;
    if (food != null && mounted) await _logFood(food);
  }

  Future<void> _scan() async {
    final code = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => const BarcodeScannerScreen()),
    );
    if (code == null || !mounted) return;
    final repo = ref.read(foodRepositoryProvider);

    // A food you've scanned before is already stored locally.
    final foods = await repo.watchFoods().first;
    final known = foods.where((f) => f.barcode == code).firstOrNull;
    if (known != null) {
      if (mounted) await _logFood(known);
      return;
    }

    setState(() {
      _searching = true;
      _error = null;
    });
    try {
      final product = await ref.read(openFoodFactsProvider).byBarcode(code);
      if (!mounted) return;
      if (product == null) {
        setState(() => _error = 'Barcode $code is not in the food database. You can create it as a new food.');
      } else {
        await _logOnline(product);
      }
    } catch (_) {
      if (mounted) setState(() => _error = 'Could not reach the food database. Check your connection.');
    } finally {
      if (mounted) setState(() => _searching = false);
    }
  }

  Future<void> _logMeal(SavedMealWithItems saved) async {
    await ref.read(foodRepositoryProvider).logSavedMeal(day: widget.day, meal: widget.meal, saved: saved);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final foods = ref.watch(foodsProvider).value ?? const <Food>[];
    final meals = ref.watch(savedMealsProvider).value ?? const <SavedMealWithItems>[];
    final query = _query.text.trim();
    final local = searchFoods(rankFoods(foods), query);

    return Scaffold(
      appBar: AppBar(title: Text('Add to ${mealNames[widget.meal]!.toLowerCase()}')),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
            child: TextField(
              controller: _query,
              textInputAction: TextInputAction.search,
              onChanged: (_) => setState(() => _online = null),
              onSubmitted: (_) => _searchOnline(),
              decoration: InputDecoration(
                hintText: 'Search foods',
                prefixIcon: Icon(LucideIcons.search, size: 18, color: c.muted),
                suffixIcon: IconButton(
                  tooltip: 'Scan a barcode',
                  icon: Icon(LucideIcons.scanBarcode, size: 20, color: c.text),
                  onPressed: _scan,
                ),
              ),
            ),
          ),
          _ActionRow(icon: LucideIcons.plus, label: 'Create a new food', onTap: _createFood),
          if (query.isNotEmpty)
            _ActionRow(
              icon: LucideIcons.globe,
              label: 'Search online for "$query"',
              onTap: _searching ? null : _searchOnline,
            ),
          if (_searching)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
            ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
              child: Text(_error!, style: AppText.small.copyWith(color: c.tag(TagColor.red).foreground)),
            ),
          if (_online != null) ...[
            _Heading(_online!.isEmpty ? 'No online results' : 'Online results'),
            for (final p in _online!)
              _FoodRow(
                name: p.name,
                detail: [if (p.brand.isNotEmpty) p.brand, '${whole(p.kcal)} kcal per 100 g'].join(' · '),
                onTap: () => _logOnline(p),
              ),
          ],
          if (query.isEmpty && meals.isNotEmpty) ...[
            const _Heading('Saved meals'),
            for (final m in meals)
              _FoodRow(
                icon: LucideIcons.utensils,
                name: m.meal.name,
                detail: '${m.items.length} items · ${whole(m.total.kcal)} kcal',
                onTap: () => _logMeal(m),
              ),
          ],
          if (local.isNotEmpty) ...[
            _Heading(query.isEmpty ? 'Recent and frequent' : 'Your foods'),
            for (final f in local.take(40))
              _FoodRow(
                name: f.name,
                detail: [
                  if (f.brand.isNotEmpty) f.brand,
                  '${whole(f.kcal)} kcal per ${f.servingLabel}',
                ].join(' · '),
                onTap: () => _logFood(f),
                onLongPress: () => showFoodForm(context, existing: f),
              ),
          ],
          if (foods.isEmpty && meals.isEmpty && query.isEmpty)
            Padding(
              padding: const EdgeInsets.all(32),
              child: Text(
                'Foods you log are remembered here.\nSearch above or create your own.',
                textAlign: TextAlign.center,
                style: AppText.small.copyWith(color: c.muted),
              ),
            ),
        ],
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
      child: Text(text.toUpperCase(), style: AppText.label.copyWith(color: context.colors.muted)),
    );
  }
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        child: Row(children: [
          Icon(icon, size: 18, color: c.text),
          const SizedBox(width: 12),
          Expanded(child: Text(label, style: AppText.bodyMedium.copyWith(color: c.text))),
        ]),
      ),
    );
  }
}

class _FoodRow extends StatelessWidget {
  const _FoodRow({required this.name, required this.detail, required this.onTap, this.onLongPress, this.icon});
  final String name;
  final String detail;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return InkWell(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        child: Row(children: [
          if (icon != null) ...[Icon(icon, size: 18, color: c.muted), const SizedBox(width: 12)],
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.bodyMedium.copyWith(color: c.text)),
              Text(detail, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.small.copyWith(color: c.muted)),
            ]),
          ),
          Icon(LucideIcons.plus, size: 16, color: c.muted),
        ]),
      ),
    );
  }
}
