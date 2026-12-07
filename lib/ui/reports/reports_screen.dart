import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:multipos/app/routes.dart';
import 'package:multipos/core/data/app_store.dart';
import 'package:multipos/core/models/sale.dart';
import 'package:multipos/core/services/receipt_service.dart';
import 'package:multipos/core/utils/analytics.dart';
import 'package:multipos/core/utils/formatters.dart';
import 'package:multipos/ui/widgets/app_page.dart';
import 'package:multipos/ui/widgets/empty_state.dart';
import 'package:multipos/ui/widgets/feedback.dart';
import 'package:multipos/ui/widgets/mini_bar_chart.dart';
import 'package:multipos/ui/widgets/sale_detail_sheet.dart';
import 'package:multipos/ui/widgets/section_header.dart';
import 'package:multipos/ui/widgets/stat_card.dart';
import 'package:multipos/ui/widgets/top_products.dart';
import 'package:provider/provider.dart';

enum _Period {
  today('Today'),
  week('7 days'),
  month('30 days'),
  all('All time');

  const _Period(this.label);

  final String label;

  DateTime? start(DateTime now) {
    return switch (this) {
      today => startOfDay(now),
      week => startOfDay(now).subtract(const Duration(days: 6)),
      month => startOfDay(now).subtract(const Duration(days: 29)),
      all => null,
    };
  }
}

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  _Period _period = _Period.week;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final now = DateTime.now();
    final start = _period.start(now);
    final sales = start == null
        ? store.sales
        : store.salesBetween(start, endOfDay(now));
    final revenue = sales.fold<double>(0, (sum, sale) => sum + sale.total);
    final items = sales.fold<int>(0, (sum, sale) => sum + sale.itemCount);
    final average = sales.isEmpty ? 0.0 : revenue / sales.length;
    final symbol = store.settings.currencySymbol;
    final payments = paymentTotalsOf(sales);
    final top = topProductsOf(store, sales);
    final points = _chartPoints(sales, _period, now);
    final rangeLabel = _rangeLabel(start, now);

    return AppPage(
      title: 'Reports',
      subtitle: rangeLabel,
      actions: [
        IconButton(
          tooltip: 'Export PDF',
          onPressed: sales.isEmpty
              ? null
              : () => _exportPdf(context, store, sales, rangeLabel),
          icon: const Icon(Icons.picture_as_pdf_outlined),
        ),
      ],
      child: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= 920;
          final chartCard = _ChartCard(
            title: 'Revenue trend',
            subtitle: '${formatMoney(revenue, symbol)} across ${sales.length} orders',
            points: points,
          );
          final paymentCard = _PaymentCard(
            payments: payments,
            total: revenue,
            symbol: symbol,
          );
          final topCard = Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SectionHeader(
                    title: 'Top sellers',
                    subtitle: 'Ranked by revenue',
                  ),
                  const SizedBox(height: 16),
                  TopProductsList(
                    items: top,
                    symbol: symbol,
                    emptyMessage: 'No products sold in this period.',
                  ),
                ],
              ),
            ),
          );

          final blocks = <Widget>[
            _PeriodSelector(
              selected: _period,
              onSelected: (period) => setState(() => _period = period),
            ),
            StatGrid(
              children: [
                StatCard(
                  label: 'Revenue',
                  value: formatCompactMoney(revenue, symbol),
                  icon: Icons.payments_outlined,
                  footnote: _period.label,
                ),
                StatCard(
                  label: 'Orders',
                  value: '${sales.length}',
                  icon: Icons.receipt_long_outlined,
                  footnote: '$items items sold',
                  accent: const Color(0xFF1D4ED8),
                ),
                StatCard(
                  label: 'Average order',
                  value: formatMoney(average, symbol),
                  icon: Icons.calculate_outlined,
                  accent: const Color(0xFF7C3AED),
                ),
                StatCard(
                  label: 'Items sold',
                  value: '$items',
                  icon: Icons.shopping_bag_outlined,
                  accent: const Color(0xFFB45309),
                ),
              ],
            ),
            if (sales.isEmpty)
              Card(
                child: EmptyState(
                  compact: true,
                  icon: Icons.query_stats_outlined,
                  title: 'No sales in this period',
                  message:
                      'Ring up a sale and its numbers will appear in the report.',
                  action: FilledButton.icon(
                    onPressed: () => context.go(Routes.register),
                    icon: const Icon(Icons.point_of_sale_outlined),
                    label: const Text('Open register'),
                  ),
                ),
              )
            else ...[
              chartCard,
              if (wide)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: paymentCard),
                    const SizedBox(width: 16),
                    Expanded(child: topCard),
                  ],
                )
              else ...[
                paymentCard,
                topCard,
              ],
              _TransactionsCard(
                sales: sales,
                symbol: symbol,
                onVoid: (sale) => _voidSale(context, store, sale),
              ),
            ],
          ];

          return ListView(
            padding: const EdgeInsets.only(bottom: 32),
            children: [
              for (var index = 0; index < blocks.length; index++) ...[
                if (index > 0) const SizedBox(height: 16),
                blocks[index],
              ],
            ],
          );
        },
      ),
    );
  }

  String _rangeLabel(DateTime? start, DateTime now) {
    if (start == null) return 'All recorded sales';
    if (_period == _Period.today) return formatDay(now);
    return '${formatDay(start)} - ${formatDay(now)}';
  }

  static List<BarPoint> _chartPoints(
    List<Sale> sales,
    _Period period,
    DateTime now,
  ) {
    switch (period) {
      case _Period.today:
        final buckets = List<double>.filled(8, 0);
        for (final sale in sales) {
          final index = (sale.createdAt.hour ~/ 3).clamp(0, 7);
          buckets[index] += sale.total;
        }
        return [
          for (var index = 0; index < 8; index++)
            BarPoint(_hourLabel(index * 3), roundMoney(buckets[index])),
        ];
      case _Period.week:
        final start = startOfDay(now).subtract(const Duration(days: 6));
        return [
          for (var offset = 0; offset < 7; offset++)
            BarPoint(
              formatShortDay(start.add(Duration(days: offset))),
              _totalBetween(
                sales,
                start.add(Duration(days: offset)),
                start.add(Duration(days: offset + 1)),
              ),
            ),
        ];
      case _Period.month:
        final start = startOfDay(now).subtract(const Duration(days: 29));
        return [
          for (var bucket = 0; bucket < 6; bucket++)
            BarPoint(
              '${start.add(Duration(days: bucket * 5)).day}',
              _totalBetween(
                sales,
                start.add(Duration(days: bucket * 5)),
                start.add(Duration(days: bucket * 5 + 5)),
              ),
            ),
        ];
      case _Period.all:
        return [
          for (var offset = 5; offset >= 0; offset--)
            BarPoint(
              formatMonthShort(DateTime(now.year, now.month - offset)),
              roundMoney(
                sales
                    .where(
                      (sale) =>
                          sale.createdAt.year ==
                              DateTime(now.year, now.month - offset).year &&
                          sale.createdAt.month ==
                              DateTime(now.year, now.month - offset).month,
                    )
                    .fold(0, (sum, sale) => sum + sale.total),
              ),
            ),
        ];
    }
  }

  static double _totalBetween(List<Sale> sales, DateTime start, DateTime end) {
    var total = 0.0;
    for (final sale in sales) {
      if (!sale.createdAt.isBefore(start) && sale.createdAt.isBefore(end)) {
        total += sale.total;
      }
    }
    return roundMoney(total);
  }

  static String _hourLabel(int hour) {
    final suffix = hour < 12 ? 'a' : 'p';
    final display = hour % 12 == 0 ? 12 : hour % 12;
    return '$display$suffix';
  }

  Future<void> _exportPdf(
    BuildContext context,
    AppStore store,
    List<Sale> sales,
    String rangeLabel,
  ) async {
    try {
      await ReceiptService.shareReportPdf(
        sales: sales,
        settings: store.settings,
        periodLabel: rangeLabel,
      );
    } on Exception catch (error) {
      if (context.mounted) {
        showAppSnack(context, 'Could not export report: $error', error: true);
      }
    }
  }

  Future<void> _voidSale(
    BuildContext context,
    AppStore store,
    Sale sale,
  ) async {
    final confirmed = await confirmAction(
      context,
      title: 'Void this sale?',
      message:
          'Receipt #${ReceiptService.shortId(sale.id)} for ${formatMoney(sale.total, store.settings.currencySymbol)} will be removed from reports.',
      confirmLabel: 'Void sale',
      destructive: true,
    );
    if (!confirmed) return;
    await store.deleteSale(sale.id);
    if (context.mounted) {
      showAppSnack(context, 'Sale voided');
    }
  }
}

class _PeriodSelector extends StatelessWidget {
  const _PeriodSelector({required this.selected, required this.onSelected});

  final _Period selected;
  final ValueChanged<_Period> onSelected;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final period in _Period.values)
          ChoiceChip(
            label: Text(period.label),
            selected: selected == period,
            onSelected: (_) => onSelected(period),
          ),
      ],
    );
  }
}

class _ChartCard extends StatelessWidget {
  const _ChartCard({
    required this.title,
    required this.subtitle,
    required this.points,
  });

  final String title;
  final String subtitle;
  final List<BarPoint> points;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionHeader(title: title, subtitle: subtitle),
            const SizedBox(height: 20),
            MiniBarChart(points: points),
          ],
        ),
      ),
    );
  }
}

class _PaymentCard extends StatelessWidget {
  const _PaymentCard({
    required this.payments,
    required this.total,
    required this.symbol,
  });

  final List<PaymentTotal> payments;
  final double total;
  final String symbol;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SectionHeader(
              title: 'Payment methods',
              subtitle: 'How customers paid',
            ),
            const SizedBox(height: 18),
            if (payments.isEmpty)
              Text(
                'No payments in this period.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              )
            else
              for (var index = 0; index < payments.length; index++) ...[
                if (index > 0) const SizedBox(height: 16),
                _PaymentRow(
                  payment: payments[index],
                  share: total == 0 ? 0 : payments[index].amount / total,
                  symbol: symbol,
                ),
              ],
          ],
        ),
      ),
    );
  }
}

class _PaymentRow extends StatelessWidget {
  const _PaymentRow({
    required this.payment,
    required this.share,
    required this.symbol,
  });

  final PaymentTotal payment;
  final double share;
  final String symbol;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                payment.method,
                style: theme.textTheme.bodyMedium,
              ),
            ),
            Text(
              formatMoney(payment.amount, symbol),
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: share.clamp(0, 1),
            minHeight: 6,
            backgroundColor: scheme.surfaceContainerHigh,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          '${payment.orders} orders · ${(share * 100).toStringAsFixed(0)}%',
          style: theme.textTheme.labelSmall?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _TransactionsCard extends StatelessWidget {
  const _TransactionsCard({
    required this.sales,
    required this.symbol,
    required this.onVoid,
  });

  final List<Sale> sales;
  final String symbol;
  final ValueChanged<Sale> onVoid;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 12, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: SectionHeader(
                title: 'Transactions',
                subtitle: '${sales.length} orders in this period',
              ),
            ),
            const SizedBox(height: 8),
            for (var index = 0; index < sales.length; index++) ...[
              if (index > 0) const Divider(height: 1),
              _TransactionRow(
                sale: sales[index],
                symbol: symbol,
                onVoid: () => onVoid(sales[index]),
              ),
            ],
            if (sales.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Text(
                  'No transactions yet.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _TransactionRow extends StatelessWidget {
  const _TransactionRow({
    required this.sale,
    required this.symbol,
    required this.onVoid,
  });

  final Sale sale;
  final String symbol;
  final VoidCallback onVoid;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return InkWell(
      onTap: () => showSaleDetail(context, sale),
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: scheme.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(
                sale.paymentMethod == 'Cash'
                    ? Icons.payments_outlined
                    : sale.paymentMethod == 'Card'
                    ? Icons.credit_card_outlined
                    : Icons.qr_code_2,
                size: 19,
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '#${ReceiptService.shortId(sale.id)} · ${sale.paymentMethod}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${formatDateTime(sale.createdAt)} · ${sale.itemCount} items',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              formatMoney(sale.total, symbol),
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            PopupMenuButton<String>(
              tooltip: 'Sale actions',
              icon: const Icon(Icons.more_vert),
              onSelected: (value) {
                if (value == 'void') onVoid();
              },
              itemBuilder: (context) => const [
                PopupMenuItem(
                  value: 'void',
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(Icons.delete_outline),
                    title: Text('Void sale'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
