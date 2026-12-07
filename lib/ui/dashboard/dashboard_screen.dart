import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:multipos/app/routes.dart';
import 'package:multipos/core/data/app_store.dart';
import 'package:multipos/core/models/sale.dart';
import 'package:multipos/core/utils/analytics.dart';
import 'package:multipos/core/utils/formatters.dart';
import 'package:multipos/ui/widgets/app_page.dart';
import 'package:multipos/ui/widgets/empty_state.dart';
import 'package:multipos/ui/widgets/feedback.dart';
import 'package:multipos/ui/widgets/mini_bar_chart.dart';
import 'package:multipos/ui/widgets/sale_detail_sheet.dart';
import 'package:multipos/ui/widgets/section_header.dart';
import 'package:multipos/ui/widgets/stat_card.dart';
import 'package:multipos/ui/widgets/tag.dart';
import 'package:multipos/ui/widgets/top_products.dart';
import 'package:provider/provider.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final settings = store.settings;
    final now = DateTime.now();
    final todaySales = store.salesOn(now);
    final todayRevenue = todaySales.fold<double>(
      0,
      (sum, sale) => sum + sale.total,
    );
    final itemsToday = todaySales.fold<int>(
      0,
      (sum, sale) => sum + sale.itemCount,
    );
    final averageOrder = todaySales.isEmpty
        ? 0.0
        : todayRevenue / todaySales.length;
    final weekStart = startOfDay(now).subtract(const Duration(days: 6));
    final weekSales = store.salesBetween(weekStart, endOfDay(now));
    final weekRevenue = weekSales.fold<double>(
      0,
      (sum, sale) => sum + sale.total,
    );
    final chartPoints = <BarPoint>[
      for (var offset = 0; offset < 7; offset++)
        BarPoint(
          formatShortDay(weekStart.add(Duration(days: offset))),
          store.revenueOn(weekStart.add(Duration(days: offset))),
        ),
    ];
    final topProducts = topProductsOf(store, weekSales);
    final recent = store.sales.take(5).toList();

    return AppPage(
      title: _greeting(now),
      subtitle: '${settings.storeName} · ${formatDay(now)}',
      actions: [
        IconButton(
          tooltip: 'Toggle theme',
          onPressed: store.toggleTheme,
          icon: Icon(
            store.themeMode == ThemeMode.dark
                ? Icons.light_mode_outlined
                : Icons.dark_mode_outlined,
          ),
        ),
      ],
      child: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= 920;

          final blocks = <Widget>[
            _HeroCard(
              revenue: todayRevenue,
              orders: todaySales.length,
              items: itemsToday,
              averageOrder: averageOrder,
              symbol: settings.currencySymbol,
            ),
            StatGrid(
              children: [
                StatCard(
                  label: 'Sales today',
                  value: formatCompactMoney(todayRevenue, settings.currencySymbol),
                  icon: Icons.payments_outlined,
                  footnote: '${todaySales.length} orders',
                ),
                StatCard(
                  label: 'Items sold',
                  value: '$itemsToday',
                  icon: Icons.shopping_bag_outlined,
                  footnote: 'Average ${averageOrder.toStringAsFixed(2)}',
                  accent: const Color(0xFF1D4ED8),
                ),
                StatCard(
                  label: 'Weekly revenue',
                  value: formatCompactMoney(weekRevenue, settings.currencySymbol),
                  icon: Icons.calendar_view_week_outlined,
                  footnote: '${weekSales.length} orders',
                  accent: const Color(0xFF7C3AED),
                ),
                StatCard(
                  label: 'Active staff',
                  value: '${store.activeStaff.length}',
                  icon: Icons.groups_outlined,
                  footnote: '${store.staff.length} total',
                  accent: const Color(0xFFB45309),
                ),
              ],
            ),
            if (store.products.isEmpty)
              _SetupBanner(
                onAddProduct: () => context.go(Routes.productNew),
                onLoadSamples: () => _loadSamples(context, store),
              ),
            _QuickActions(
              onSale: () => context.go(Routes.register),
              onAddProduct: () => context.go(Routes.productNew),
              onReports: () => context.go(Routes.reports),
              onStaff: () => context.go(Routes.staff),
            ),
            if (wide)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 3,
                    child: Column(
                      children: [
                        _ChartCard(
                          points: chartPoints,
                          weekRevenue: weekRevenue,
                          symbol: settings.currencySymbol,
                        ),
                        const SizedBox(height: 16),
                        _TopProductsCard(items: topProducts, symbol: settings.currencySymbol),
                      ],
                    ),
                  ),
                  const SizedBox(width: 20),
                  Expanded(
                    flex: 2,
                    child: _RecentSalesCard(
                      sales: recent,
                      onViewAll: () => context.go(Routes.reports),
                    ),
                  ),
                ],
              )
            else ...[
              _ChartCard(
                points: chartPoints,
                weekRevenue: weekRevenue,
                symbol: settings.currencySymbol,
              ),
              _TopProductsCard(items: topProducts, symbol: settings.currencySymbol),
              _RecentSalesCard(
                sales: recent,
                onViewAll: () => context.go(Routes.reports),
              ),
            ],
          ];

          return SingleChildScrollView(
            padding: const EdgeInsets.only(bottom: 32),
            child: Column(
              children: [
                for (var index = 0; index < blocks.length; index++) ...[
                  if (index > 0) const SizedBox(height: 16),
                  blocks[index],
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _loadSamples(BuildContext context, AppStore store) async {
    await store.loadSampleData();
    if (context.mounted) {
      showAppSnack(context, 'Sample catalogue and sales loaded');
    }
  }

  static String _greeting(DateTime now) {
    if (now.hour < 12) return 'Good morning';
    if (now.hour < 18) return 'Good afternoon';
    return 'Good evening';
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({
    required this.revenue,
    required this.orders,
    required this.items,
    required this.averageOrder,
    required this.symbol,
  });

  final double revenue;
  final int orders;
  final int items;
  final double averageOrder;
  final String symbol;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final white = theme.colorScheme.onPrimary;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0F766E), Color(0xFF0B4F4A)],
        ),
        borderRadius: BorderRadius.circular(26),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -12,
            top: -24,
            child: Icon(
              Icons.storefront_rounded,
              size: 140,
              color: Colors.white.withValues(alpha: 0.07),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.trending_up,
                    size: 16,
                    color: Colors.white.withValues(alpha: 0.8),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    "Today's sales",
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: Colors.white.withValues(alpha: 0.8),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  formatMoney(revenue, symbol),
                  style: theme.textTheme.displaySmall?.copyWith(
                    color: white,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -1.4,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Wrap(
                spacing: 28,
                runSpacing: 12,
                children: [
                  _HeroStat(label: 'Orders', value: '$orders'),
                  _HeroStat(label: 'Items', value: '$items'),
                  _HeroStat(
                    label: 'Avg order',
                    value: formatMoney(averageOrder, symbol),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              FilledButton.icon(
                onPressed: () => context.go(Routes.register),
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: const Color(0xFF0B4F4A),
                ),
                icon: const Icon(Icons.qr_code_scanner),
                label: const Text('Start a sale'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeroStat extends StatelessWidget {
  const _HeroStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: Colors.white.withValues(alpha: 0.7),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: theme.textTheme.titleMedium?.copyWith(
            color: Colors.white,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _QuickActions extends StatelessWidget {
  const _QuickActions({
    required this.onSale,
    required this.onAddProduct,
    required this.onReports,
    required this.onStaff,
  });

  final VoidCallback onSale;
  final VoidCallback onAddProduct;
  final VoidCallback onReports;
  final VoidCallback onStaff;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SectionHeader(title: 'Quick actions'),
            const SizedBox(height: 14),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                FilledButton.tonalIcon(
                  onPressed: onSale,
                  icon: const Icon(Icons.point_of_sale_outlined),
                  label: const Text('New sale'),
                ),
                OutlinedButton.icon(
                  onPressed: onAddProduct,
                  icon: const Icon(Icons.add_box_outlined),
                  label: const Text('Add product'),
                ),
                OutlinedButton.icon(
                  onPressed: onReports,
                  icon: const Icon(Icons.insights_outlined),
                  label: const Text('Reports'),
                ),
                OutlinedButton.icon(
                  onPressed: onStaff,
                  icon: const Icon(Icons.groups_outlined),
                  label: const Text('Staff'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SetupBanner extends StatelessWidget {
  const _SetupBanner({
    required this.onAddProduct,
    required this.onLoadSamples,
  });

  final VoidCallback onAddProduct;
  final VoidCallback onLoadSamples;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Card(
      color: scheme.secondaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.rocket_launch_outlined, color: scheme.onSecondaryContainer),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Set up your catalogue',
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: scheme.onSecondaryContainer,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Add your first product to start selling, or load a sample menu to explore the app.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSecondaryContainer,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      FilledButton(
                        onPressed: onAddProduct,
                        child: const Text('Add product'),
                      ),
                      TextButton(
                        onPressed: onLoadSamples,
                        child: const Text('Load sample data'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChartCard extends StatelessWidget {
  const _ChartCard({
    required this.points,
    required this.weekRevenue,
    required this.symbol,
  });

  final List<BarPoint> points;
  final double weekRevenue;
  final String symbol;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionHeader(
              title: 'Last 7 days',
              subtitle: '${formatMoney(weekRevenue, symbol)} in revenue',
            ),
            const SizedBox(height: 20),
            MiniBarChart(points: points),
          ],
        ),
      ),
    );
  }
}

class _TopProductsCard extends StatelessWidget {
  const _TopProductsCard({required this.items, required this.symbol});

  final List<ProductTotal> items;
  final String symbol;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SectionHeader(title: 'Top sellers', subtitle: 'Last 7 days'),
            const SizedBox(height: 16),
            TopProductsList(items: items, symbol: symbol),
          ],
        ),
      ),
    );
  }
}

class _RecentSalesCard extends StatelessWidget {
  const _RecentSalesCard({required this.sales, required this.onViewAll});

  final List<Sale> sales;
  final VoidCallback onViewAll;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final symbol = store.settings.currencySymbol;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionHeader(
              title: 'Recent sales',
              trailing: TextButton(
                onPressed: onViewAll,
                child: const Text('View all'),
              ),
            ),
            const SizedBox(height: 6),
            if (sales.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: EmptyState(
                  compact: true,
                  icon: Icons.receipt_long_outlined,
                  title: 'No sales yet',
                  message: 'Complete a sale at the register and it will show up here.',
                  action: FilledButton.icon(
                    onPressed: () => context.go(Routes.register),
                    icon: const Icon(Icons.point_of_sale_outlined),
                    label: const Text('Open register'),
                  ),
                ),
              )
            else
              for (var index = 0; index < sales.length; index++) ...[
                if (index > 0) const Divider(height: 1),
                _SaleRow(sale: sales[index], symbol: symbol),
              ],
          ],
        ),
      ),
    );
  }
}

class _SaleRow extends StatelessWidget {
  const _SaleRow({required this.sale, required this.symbol});

  final Sale sale;
  final String symbol;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return InkWell(
      onTap: () => showSaleDetail(context, sale),
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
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
                size: 20,
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          '#${sale.id.split('-').first.toUpperCase()}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Tag(label: sale.paymentMethod),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${formatTime(sale.createdAt)} · ${sale.itemCount} items · ${sale.cashierName}',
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
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  formatMoney(sale.total, symbol),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Icon(
                  Icons.chevron_right,
                  size: 16,
                  color: scheme.onSurfaceVariant,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
