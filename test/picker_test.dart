import 'package:aaj_kya_pakaun/picker.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final wed = DateTime(2026, 12, 16, 9); // Wednesday
  test('weekStart is Monday 00:00', () {
    expect(weekStart(wed), DateTime(2026, 12, 14));
    expect(weekStart(DateTime(2026, 12, 20, 23)), DateTime(2026, 12, 14)); // Sunday
    expect(weekStart(DateTime(2026, 12, 21)), DateTime(2026, 12, 21)); // Monday
  });

  test('cooked this week excluded, last week allowed', () {
    final a = Dish('Biryani', 'chicken', DateTime(2026, 12, 14, 8));
    final b = Dish('Qorma', 'chicken', DateTime(2026, 12, 13, 20)); // last Sunday
    expect(available([a, b], wed).map((d) => d.name), ['Qorma']);
  });

  test('category filter', () {
    final ds = [Dish('Daal Mash', 'daal'), Dish('Aloo Gobi', 'sabzi')];
    expect(available(ds, wed, category: 'daal').map((d) => d.name), ['Daal Mash']);
  });

  test('skipped excluded from repick only', () {
    final ds = [Dish('A', 'x'), Dish('B', 'x')];
    expect(pick(ds, wed, skipped: {'A'})!.name, 'B');
    expect(ds.length, 2); // skip does not remove
  });

  test('empty pool returns null', () {
    expect(pick([Dish('A', 'x', wed)], wed), isNull);
  });
}
