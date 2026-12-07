import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:multipos/app/theme.dart';
import 'package:multipos/core/utils/formatters.dart';
import 'package:multipos/ui/widgets/empty_state.dart';

void main() {
  group('formatters', () {
    test('money is rounded to two decimals', () {
      expect(roundMoney(12.345), 12.35);
      expect(roundMoney(0.1 + 0.2), 0.3);
      expect(formatMoney(12.5, 'RM'), 'RM 12.50');
    });

    test('compact money shortens large values', () {
      expect(formatCompactMoney(950, 'RM'), 'RM 950.00');
      expect(formatCompactMoney(12500, 'RM'), 'RM 12.5k');
      expect(formatCompactMoney(2400000, 'RM'), 'RM 2.4m');
    });

    test('names produce initials safely', () {
      expect(firstLetterOf('  espresso '), 'E');
      expect(firstLetterOf(''), '?');
      expect(initialsOf('Aina Rahman'), 'AR');
      expect(initialsOf('Siti'), 'S');
    });

    test('day boundaries are inclusive helpers', () {
      final noon = DateTime(2026, 4, 9, 12);
      final start = startOfDay(noon);
      final end = endOfDay(noon);
      expect(isSameDay(start, noon), isTrue);
      expect(end.isAfter(noon), isTrue);
    });
  });

  testWidgets('empty state shows its message and action', (tester) async {
    var tapped = false;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: EmptyState(
            icon: Icons.inventory_2_outlined,
            title: 'No products yet',
            message: 'Add your first product to begin.',
            action: FilledButton(
              onPressed: () => tapped = true,
              child: const Text('Add product'),
            ),
          ),
        ),
      ),
    );

    expect(find.text('No products yet'), findsOneWidget);
    expect(find.text('Add your first product to begin.'), findsOneWidget);

    await tester.tap(find.text('Add product'));
    expect(tapped, isTrue);
  });
}
