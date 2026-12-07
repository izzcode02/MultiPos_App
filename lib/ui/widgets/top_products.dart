import 'package:material_ui/material_ui.dart';
import 'package:multipos/core/utils/analytics.dart';
import 'package:multipos/core/utils/formatters.dart';

class TopProductsList extends StatelessWidget {
  const TopProductsList({
    super.key,
    required this.items,
    required this.symbol,
    this.emptyMessage = 'Sales will rank your best sellers here.',
  });

  final List<ProductTotal> items;
  final String symbol;
  final String emptyMessage;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (items.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Text(
          emptyMessage,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      );
    }
    return Column(
      children: [
        for (var index = 0; index < items.length; index++) ...[
          if (index > 0) const Divider(height: 18),
          _TopProductRow(
            rank: index + 1,
            item: items[index],
            symbol: symbol,
          ),
        ],
      ],
    );
  }
}

class _TopProductRow extends StatelessWidget {
  const _TopProductRow({
    required this.rank,
    required this.item,
    required this.symbol,
  });

  final int rank;
  final ProductTotal item;
  final String symbol;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final raw = Color(item.colorValue);
    final color = theme.brightness == Brightness.dark
        ? Color.lerp(raw, Colors.white, 0.4)!
        : raw;
    return Row(
      children: [
        SizedBox(
          width: 24,
          child: Text(
            '$rank',
            style: theme.textTheme.labelMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(10),
          ),
          alignment: Alignment.center,
          child: Text(
            firstLetterOf(item.name),
            style: TextStyle(color: color, fontWeight: FontWeight.w800),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium,
              ),
              Text(
                '${item.quantity} sold',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Text(
          formatMoney(item.revenue, symbol),
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}
