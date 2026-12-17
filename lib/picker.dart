import 'dart:math';

class Dish {
  final String name;
  final String category;
  DateTime? lastCooked;
  Dish(this.name, this.category, [this.lastCooked]);

  Map<String, dynamic> toJson() =>
      {'name': name, 'category': category, 'lastCooked': lastCooked?.toIso8601String()};
  factory Dish.fromJson(Map<String, dynamic> j) => Dish(j['name'], j['category'],
      j['lastCooked'] == null ? null : DateTime.parse(j['lastCooked']));
}

/// Monday 00:00 of the week containing [d].
DateTime weekStart(DateTime d) =>
    DateTime(d.year, d.month, d.day).subtract(Duration(days: d.weekday - 1));

/// Dishes not cooked this week, matching [category] (null = all), not in [skipped].
List<Dish> available(List<Dish> dishes, DateTime now,
    {String? category, Set<String> skipped = const {}}) {
  final start = weekStart(now);
  return dishes
      .where((d) =>
          (category == null || d.category == category) &&
          !skipped.contains(d.name) &&
          (d.lastCooked == null || d.lastCooked!.isBefore(start)))
      .toList();
}

Dish? pick(List<Dish> dishes, DateTime now,
    {String? category, Set<String> skipped = const {}, Random? rng}) {
  final pool = available(dishes, now, category: category, skipped: skipped);
  if (pool.isEmpty) return null;
  return pool[(rng ?? Random()).nextInt(pool.length)];
}
