import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../domain/meal_plan.dart';
import 'meal_plan_json.dart';

/// Stores the user's saved meal plans in the local SQLite database.
///
/// A saved plan never changes and is always read as a whole, so its days are
/// kept as one JSON document; the columns hold what the list of plans needs.
class MealPlanLocalDataSource {
  const MealPlanLocalDataSource(this._database);

  final Future<Database> _database;

  /// Stores [plan] and returns it with its new ID.
  Future<SavedMealPlan> insert(MealPlan plan, DateTime savedAt) async {
    final database = await _database;
    final id = await database.insert('meal_plans', {
      'saved_at': savedAt.millisecondsSinceEpoch,
      'diet': plan.diet.name,
      'days': jsonEncode(mealPlanDaysToJson(plan.days)),
    });
    return SavedMealPlan(id: id, savedAt: savedAt, plan: plan);
  }

  /// The stored plans, newest first.
  ///
  /// Rows that can no longer be decoded are skipped.
  Future<List<SavedMealPlan>> readAll() async {
    final database = await _database;
    final rows = await database.query(
      'meal_plans',
      orderBy: 'saved_at DESC, id DESC',
    );
    final plans = <SavedMealPlan>[];
    for (final row in rows) {
      final plan = _decode(row);
      if (plan != null) {
        plans.add(plan);
      }
    }
    return plans;
  }

  Future<void> delete(int id) async {
    final database = await _database;
    await database.delete('meal_plans', where: 'id = ?', whereArgs: [id]);
  }

  SavedMealPlan? _decode(Map<String, Object?> row) {
    final diet = MealDiet.values
        .where((diet) => diet.name == row['diet'])
        .firstOrNull;
    final days = row['days'];
    if (diet == null || days is! String) {
      return null;
    }
    try {
      return SavedMealPlan(
        id: row['id']! as int,
        savedAt: DateTime.fromMillisecondsSinceEpoch(row['saved_at']! as int),
        plan: MealPlan(
          diet: diet,
          days: mealPlanDaysFromJson(jsonDecode(days)),
        ),
      );
    } on FormatException {
      return null;
    }
  }
}
