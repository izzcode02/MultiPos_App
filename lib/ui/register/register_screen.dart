import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:multipos/app/routes.dart';
import 'package:multipos/core/data/app_store.dart';
import 'package:multipos/core/models/product.dart';
import 'package:multipos/core/models/sale.dart';
import 'package:multipos/core/models/staff_member.dart';
import 'package:multipos/core/models/store_settings.dart';
import 'package:multipos/core/services/receipt_service.dart';
import 'package:multipos/core/utils/formatters.dart';
import 'package:multipos/ui/register/payment_sheet.dart';
import 'package:multipos/ui/widgets/empty_state.dart';
import 'package:multipos/ui/widgets/feedback.dart';
import 'package:multipos/ui/widgets/product_avatar.dart';
import 'package:multipos/ui/widgets/tag.dart';
import 'package:provider/provider.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final Map<String, int> _quantities = {};
  final TextEditingController _searchController = TextEditingController();
  String _category = 'All';
  String? _cashierId;
  bool _showingCart = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<Product> _filteredProducts(AppStore store, String category) {
    final query = _searchController.text.trim().toLowerCase();
    return store.products.where((product) {
      final matchesCategory =
          category == 'All' || product.category == category;
      final matchesQuery =
          query.isEmpty || product.name.toLowerCase().contains(query);
      return matchesCategory && matchesQuery;
    }).toList();
  }

  List<SaleLine> _cartLines(AppStore store) {
    final lines = <SaleLine>[];
    for (final entry in _quantities.entries) {
      final product = store.productById(entry.key);
      if (product == null) continue;
      lines.add(
        SaleLine(
          productId: product.id,
          name: product.name,
          price: product.price,
          quantity: entry.value,
        ),
      );
    }
    return lines;
  }

  double _subtotalOf(List<SaleLine> lines) {
    return roundMoney(lines.fold(0, (sum, line) => sum + line.total));
  }

  double _taxOf(AppStore store, double subtotal) {
    return roundMoney(subtotal * store.settings.taxPercent / 100);
  }

  void _addProduct(Product product) {
    setState(() {
      _quantities.update(product.id, (value) => value + 1, ifAbsent: () => 1);
    });
  }

  void _decrement(Product product) {
    setState(() {
      final quantity = _quantities[product.id];
      if (quantity == null) return;
      if (quantity <= 1) {
        _quantities.remove(product.id);
      } else {
        _quantities[product.id] = quantity - 1;
      }
    });
  }

  void _increment(Product product) {
    setState(() {
      _quantities.update(product.id, (value) => value + 1, ifAbsent: () => 1);
    });
  }

  void _clearCart() {
    setState(_quantities.clear);
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final settings = store.settings;
    final lines = _cartLines(store);
    final subtotal = _subtotalOf(lines);
    final tax = _taxOf(store, subtotal);
    final total = roundMoney(subtotal + tax);
    final itemCount = lines.fold<int>(0, (sum, line) => sum + line.quantity);

    final activeStaff = store.activeStaff;
    final ids = activeStaff.map((member) => member.id).toList();
    final cashierId = _cashierId != null && ids.contains(_cashierId)
        ? _cashierId!
        : (ids.isEmpty ? 'walk-in' : ids.first);
    final cashierName = cashierId == 'walk-in'
        ? 'Walk-in'
        : activeStaff.firstWhere((member) => member.id == cashierId).name;

    return LayoutBuilder(
      builder: (context, constraints) {
        final split = constraints.maxWidth >= 1000;
        final cartVisible = split || _showingCart;
        final theme = Theme.of(context);

        return Scaffold(
          appBar: AppBar(
            leading: !split && _showingCart
                ? IconButton(
                    tooltip: 'Back to products',
                    icon: const Icon(Icons.arrow_back),
                    onPressed: () => setState(() => _showingCart = false),
                  )
                : null,
            title: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _showingCart && !split ? 'Current order' : 'Register',
                  maxLines: 1,
                ),
                Text(
                  _showingCart && !split
                      ? '$itemCount items · ${formatMoney(total, settings.currencySymbol)}'
                      : 'Tap a product to add it to the order',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            actions: [
              if (itemCount > 0)
                IconButton(
                  tooltip: 'Clear order',
                  onPressed: _clearCart,
                  icon: const Icon(Icons.delete_sweep_outlined),
                ),
              const SizedBox(width: 4),
            ],
          ),
          body: split
              ? Row(
                  children: [
                    Expanded(
                      child: _buildCatalogue(
                        context,
                        store: store,
                        split: true,
                        cartVisible: cartVisible,
                      ),
                    ),
                    VerticalDivider(
                      width: 1,
                      color: theme.colorScheme.outlineVariant,
                    ),
                    SizedBox(
                      width: 384,
                      child: _buildCart(
                        context,
                        store: store,
                        lines: lines,
                        subtotal: subtotal,
                        tax: tax,
                        total: total,
                        cashierId: cashierId,
                        cashierName: cashierName,
                        activeStaff: store.activeStaff,
                        showBack: false,
                      ),
                    ),
                  ],
                )
              : cartVisible
              ? _buildCart(
                  context,
                  store: store,
                  lines: lines,
                  subtotal: subtotal,
                  tax: tax,
                  total: total,
                  cashierId: cashierId,
                  cashierName: cashierName,
                  activeStaff: store.activeStaff,
                  showBack: true,
                )
              : _buildCatalogue(
                  context,
                  store: store,
                  split: false,
                  cartVisible: cartVisible,
                ),
          floatingActionButton:
              !split && !cartVisible && itemCount > 0
              ? FloatingActionButton.extended(
                  onPressed: () => setState(() => _showingCart = true),
                  icon: Badge(
                    label: Text('$itemCount'),
                    child: const Icon(Icons.shopping_cart_outlined),
                  ),
                  label: Text(formatMoney(total, settings.currencySymbol)),
                )
              : null,
        );
      },
    );
  }

  Widget _buildCatalogue(
    BuildContext context, {
    required AppStore store,
    required bool split,
    required bool cartVisible,
  }) {
    final categories = ['All', ...store.products.map((p) => p.category).toSet()];
    final selectedCategory = categories.contains(_category) ? _category : 'All';
    final products = _filteredProducts(store, selectedCategory);
    final padding = split ? 24.0 : 16.0;
    final symbol = store.settings.currencySymbol;

    return Column(
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(padding, 8, padding, 8),
          child: TextField(
            controller: _searchController,
            onChanged: (_) => setState(() {}),
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'Search products',
              prefixIcon: const Icon(Icons.search),
              isDense: true,
              suffixIcon: _searchController.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Clear search',
                      onPressed: () {
                        _searchController.clear();
                        setState(() {});
                      },
                      icon: const Icon(Icons.close),
                    ),
            ),
          ),
        ),
        SizedBox(
          height: 44,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.symmetric(horizontal: padding),
            itemCount: categories.length,
            separatorBuilder: (context, index) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final category = categories[index];
              return Center(
                child: ChoiceChip(
                  label: Text(category),
                  selected: selectedCategory == category,
                  onSelected: (_) => setState(() => _category = category),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 4),
        Expanded(
          child: store.products.isEmpty
              ? EmptyState(
                  icon: Icons.inventory_2_outlined,
                  title: 'No products yet',
                  message:
                      'Add products to your catalogue to start taking orders.',
                  action: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    alignment: WrapAlignment.center,
                    children: [
                      FilledButton.icon(
                        onPressed: () => context.go(Routes.productNew),
                        icon: const Icon(Icons.add),
                        label: const Text('Add product'),
                      ),
                      OutlinedButton(
                        onPressed: () => _loadSamples(context, store),
                        child: const Text('Load sample data'),
                      ),
                    ],
                  ),
                )
              : products.isEmpty
              ? EmptyState(
                  compact: true,
                  icon: Icons.search_off,
                  title: 'No matches',
                  message: 'Try a different search or category.',
                  action: TextButton(
                    onPressed: () {
                      _searchController.clear();
                      setState(() => _category = 'All');
                    },
                    child: const Text('Clear filters'),
                  ),
                )
              : GridView.builder(
                  padding: EdgeInsets.fromLTRB(
                    padding,
                    4,
                    padding,
                    cartVisible ? 24 : 112,
                  ),
                  gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: split ? 208 : 192,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 0.8,
                  ),
                  itemCount: products.length,
                  itemBuilder: (context, index) {
                    final product = products[index];
                    return _ProductTile(
                      product: product,
                      symbol: symbol,
                      quantity: _quantities[product.id] ?? 0,
                      onTap: () => _addProduct(product),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildCart(
    BuildContext context, {
    required AppStore store,
    required List<SaleLine> lines,
    required double subtotal,
    required double tax,
    required double total,
    required String cashierId,
    required String cashierName,
    required List<StaffMember> activeStaff,
    required bool showBack,
  }) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final symbol = store.settings.currencySymbol;

    return Container(
      color: scheme.surfaceContainerLowest,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 12, 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Current order',
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                Tag(
                  label: '${lines.fold<int>(0, (sum, line) => sum + line.quantity)} items',
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: DropdownButtonFormField<String>(
              key: ValueKey(cashierId),
              initialValue: cashierId,
              isDense: true,
              decoration: const InputDecoration(
                labelText: 'Cashier',
                prefixIcon: Icon(Icons.person_outline),
              ),
              items: [
                const DropdownMenuItem(
                  value: 'walk-in',
                  child: Text('Walk-in'),
                ),
                for (final member in activeStaff)
                  DropdownMenuItem(
                    value: member.id,
                    child: Text(member.name),
                  ),
              ],
              onChanged: (value) => setState(() => _cashierId = value),
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: lines.isEmpty
                ? EmptyState(
                    compact: true,
                    icon: Icons.shopping_cart_outlined,
                    title: 'Order is empty',
                    message: showBack
                        ? 'Go back and tap products to build the order.'
                        : 'Products you tap will appear here.',
                    action: showBack
                        ? OutlinedButton.icon(
                            onPressed: () =>
                                setState(() => _showingCart = false),
                            icon: const Icon(Icons.arrow_back),
                            label: const Text('Browse products'),
                          )
                        : null,
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                    itemCount: lines.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final line = lines[index];
                      final product = store.productById(line.productId);
                      return _CartLineRow(
                        line: line,
                        product: product,
                        symbol: symbol,
                        onIncrement: product == null
                            ? null
                            : () => _increment(product),
                        onDecrement: product == null
                            ? null
                            : () => _decrement(product),
                      );
                    },
                  ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerLowest,
              border: Border(
                top: BorderSide(color: scheme.outlineVariant),
              ),
            ),
            child: Column(
              children: [
                _SummaryRow(
                  label: 'Subtotal',
                  value: formatMoney(subtotal, symbol),
                ),
                if (tax > 0)
                  _SummaryRow(
                    label: 'Tax ${store.settings.taxPercent.toStringAsFixed(1)}%',
                    value: formatMoney(tax, symbol),
                  ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Text('Total', style: theme.textTheme.titleMedium),
                    const Spacer(),
                    Text(
                      formatMoney(total, symbol),
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: lines.isEmpty
                        ? null
                        : () => _checkout(
                            store: store,
                            lines: lines,
                            total: total,
                            cashierName: cashierName,
                          ),
                    icon: const Icon(Icons.check_circle_outline),
                    label: Text('Charge ${formatMoney(total, symbol)}'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _checkout({
    required AppStore store,
    required List<SaleLine> lines,
    required double total,
    required String cashierName,
  }) async {
    final result = await showPaymentSheet(
      context,
      total: total,
      symbol: store.settings.currencySymbol,
    );
    if (result == null || !mounted) return;

    final sale = await store.completeSale(
      lines: lines,
      amountPaid: result.amountPaid,
      paymentMethod: result.method,
      cashierName: cashierName,
    );
    if (!mounted) return;

    setState(() {
      _quantities.clear();
      _showingCart = false;
    });

    final settings = store.settings;
    if (settings.autoPrint && settings.printerMac != null) {
      unawaited(_printSilently(sale, settings));
    }

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => _SaleCompleteSheet(sale: sale),
    );
  }

  Future<void> _printSilently(Sale sale, StoreSettings settings) async {
    final mac = settings.printerMac;
    if (mac == null) return;
    try {
      await ReceiptService.printThermalReceipt(
        sale: sale,
        settings: settings,
        macAddress: mac,
      );
      if (mounted) showAppSnack(context, 'Receipt sent to printer');
    } on Exception catch (error) {
      if (mounted) {
        showAppSnack(context, 'Auto-print failed: $error', error: true);
      }
    }
  }

  Future<void> _loadSamples(BuildContext context, AppStore store) async {
    await store.loadSampleData();
    if (context.mounted) {
      showAppSnack(context, 'Sample catalogue and sales loaded');
    }
  }
}

class _ProductTile extends StatelessWidget {
  const _ProductTile({
    required this.product,
    required this.symbol,
    required this.quantity,
    required this.onTap,
  });

  final Product product;
  final String symbol;
  final int quantity;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final color = Color(product.colorValue);
    final imageBytes = product.imageBytes;

    return Card(
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: imageBytes != null
                            ? Image.memory(
                                imageBytes,
                                fit: BoxFit.cover,
                                gaplessPlayback: true,
                                errorBuilder: (context, error, stack) =>
                                    _tileFallback(context, color),
                              )
                            : _tileFallback(context, color),
                      ),
                    ),
                    if (quantity > 0)
                      Positioned(
                        top: 6,
                        right: 6,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: scheme.primary,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            'x$quantity',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: scheme.onPrimary,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Text(
                product.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                formatMoney(product.price, symbol),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: scheme.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tileFallback(BuildContext context, Color color) {
    final textColor = Theme.of(context).brightness == Brightness.dark
        ? Color.lerp(color, Colors.white, 0.4)!
        : color;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
      ),
      child: Center(
        child: Text(
          firstLetterOf(product.name),
          style: TextStyle(
            color: textColor,
            fontSize: 34,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}

class _CartLineRow extends StatelessWidget {
  const _CartLineRow({
    required this.line,
    required this.product,
    required this.symbol,
    required this.onIncrement,
    required this.onDecrement,
  });

  final SaleLine line;
  final Product? product;
  final String symbol;
  final VoidCallback? onIncrement;
  final VoidCallback? onDecrement;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Row(
      children: [
        product != null
            ? ProductAvatar(product: product!, size: 36, radius: 10)
            : Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.inventory_2_outlined,
                  size: 18,
                  color: scheme.onSurfaceVariant,
                ),
              ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                line.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium,
              ),
              Text(
                formatMoney(line.price, symbol),
                style: theme.textTheme.labelSmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 6),
        _Stepper(
          value: line.quantity,
          onDecrement: onDecrement,
          onIncrement: onIncrement,
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: 62,
          child: Text(
            formatMoney(line.total, symbol),
            textAlign: TextAlign.right,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

class _Stepper extends StatelessWidget {
  const _Stepper({
    required this.value,
    required this.onDecrement,
    required this.onIncrement,
  });

  final int value;
  final VoidCallback? onDecrement;
  final VoidCallback? onIncrement;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: scheme.outlineVariant),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _StepButton(
            icon: Icons.remove,
            onTap: onDecrement,
            tooltip: 'Remove one',
          ),
          SizedBox(
            width: 22,
            child: Text(
              '$value',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: scheme.onSurface,
              ),
            ),
          ),
          _StepButton(
            icon: Icons.add,
            onTap: onIncrement,
            tooltip: 'Add one',
          ),
        ],
      ),
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({
    required this.icon,
    required this.onTap,
    required this.tooltip,
  });

  final IconData icon;
  final VoidCallback? onTap;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: SizedBox(
          width: 44,
          height: 44,
          child: Icon(
            icon,
            size: 18,
            color: onTap == null ? scheme.outline : scheme.onSurface,
          ),
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const Spacer(),
          Text(value, style: theme.textTheme.bodySmall),
        ],
      ),
    );
  }
}

class _SaleCompleteSheet extends StatelessWidget {
  const _SaleCompleteSheet({required this.sale});

  final Sale sale;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final settings = store.settings;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final symbol = settings.currencySymbol;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: scheme.primaryContainer,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.check_rounded,
              size: 40,
              color: scheme.onPrimaryContainer,
            ),
          ),
          const SizedBox(height: 16),
          Text('Sale complete', style: theme.textTheme.titleLarge),
          const SizedBox(height: 4),
          Text(
            formatMoney(sale.total, symbol),
            style: theme.textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                _SummaryRow(
                  label: 'Receipt',
                  value: '#${ReceiptService.shortId(sale.id)}',
                ),
                _SummaryRow(label: 'Payment', value: sale.paymentMethod),
                _SummaryRow(
                  label: 'Paid',
                  value: formatMoney(sale.amountPaid, symbol),
                ),
                _SummaryRow(
                  label: 'Change',
                  value: formatMoney(sale.change, symbol),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _printPdf(context, settings),
                  icon: const Icon(Icons.picture_as_pdf_outlined),
                  label: const Text('PDF'),
                ),
              ),
              if (settings.printerMac != null) ...[
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _printThermal(context, settings),
                    icon: const Icon(Icons.print_outlined),
                    label: const Text('Thermal'),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('New sale'),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _printPdf(
    BuildContext context,
    StoreSettings settings,
  ) async {
    try {
      await ReceiptService.printReceiptPdf(sale: sale, settings: settings);
    } on Exception catch (error) {
      if (context.mounted) {
        showAppSnack(context, 'Could not print receipt: $error', error: true);
      }
    }
  }

  Future<void> _printThermal(
    BuildContext context,
    StoreSettings settings,
  ) async {
    final mac = settings.printerMac;
    if (mac == null) return;
    try {
      await ReceiptService.printThermalReceipt(
        sale: sale,
        settings: settings,
        macAddress: mac,
      );
    } on Exception catch (error) {
      if (context.mounted) {
        showAppSnack(context, error.toString(), error: true);
      }
    }
  }
}
