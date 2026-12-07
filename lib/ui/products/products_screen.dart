import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:multipos/app/routes.dart';
import 'package:multipos/core/data/app_store.dart';
import 'package:multipos/core/models/product.dart';
import 'package:multipos/core/utils/formatters.dart';
import 'package:multipos/ui/widgets/app_page.dart';
import 'package:multipos/ui/widgets/empty_state.dart';
import 'package:multipos/ui/widgets/feedback.dart';
import 'package:multipos/ui/widgets/product_avatar.dart';
import 'package:multipos/ui/widgets/tag.dart';
import 'package:provider/provider.dart';

class ProductsScreen extends StatefulWidget {
  const ProductsScreen({super.key});

  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _category = 'All';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final symbol = store.settings.currencySymbol;
    final categories = ['All', ...store.products.map((p) => p.category).toSet()];
    final selectedCategory = categories.contains(_category) ? _category : 'All';
    final query = _searchController.text.trim().toLowerCase();
    final products = store.products.where((product) {
      final matchesCategory =
          selectedCategory == 'All' || product.category == selectedCategory;
      final matchesQuery =
          query.isEmpty || product.name.toLowerCase().contains(query);
      return matchesCategory && matchesQuery;
    }).toList();

    return AppPage(
      title: 'Products',
      subtitle: '${store.products.length} items in your catalogue',
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.go(Routes.productNew),
        icon: const Icon(Icons.add),
        label: const Text('Add product'),
      ),
      child: Column(
        children: [
          TextField(
            controller: _searchController,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: 'Search the catalogue',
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
          const SizedBox(height: 8),
          SizedBox(
            height: 44,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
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
          const SizedBox(height: 8),
          Expanded(
            child: store.products.isEmpty
                ? EmptyState(
                    icon: Icons.inventory_2_outlined,
                    title: 'Your catalogue is empty',
                    message:
                        'Add your first product to start ringing up sales.',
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
                    title: 'No products found',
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
                    padding: const EdgeInsets.fromLTRB(0, 4, 0, 96),
                    gridDelegate:
                        const SliverGridDelegateWithMaxCrossAxisExtent(
                          maxCrossAxisExtent: 240,
                          mainAxisSpacing: 12,
                          crossAxisSpacing: 12,
                          mainAxisExtent: 184,
                        ),
                    itemCount: products.length,
                    itemBuilder: (context, index) {
                      final product = products[index];
                      return _ProductCard(
                        product: product,
                        symbol: symbol,
                        onTap: () =>
                            context.go(Routes.product(product.id)),
                        onDelete: () => _delete(context, store, product),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Future<void> _delete(
    BuildContext context,
    AppStore store,
    Product product,
  ) async {
    final confirmed = await confirmAction(
      context,
      title: 'Delete product?',
      message:
          '"${product.name}" will be removed from the catalogue. Past sales keep their records.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!confirmed) return;
    await store.deleteProduct(product.id);
    if (context.mounted) {
      showAppSnack(context, 'Product deleted');
    }
  }

  Future<void> _loadSamples(BuildContext context, AppStore store) async {
    await store.loadSampleData();
    if (context.mounted) {
      showAppSnack(context, 'Sample catalogue and sales loaded');
    }
  }
}

class _ProductCard extends StatelessWidget {
  const _ProductCard({
    required this.product,
    required this.symbol,
    required this.onTap,
    required this.onDelete,
  });

  final Product product;
  final String symbol;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Card(
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ProductAvatar(product: product, size: 48),
                  const Spacer(),
                  PopupMenuButton<String>(
                    tooltip: 'Product actions',
                    icon: const Icon(Icons.more_horiz),
                    onSelected: (value) {
                      if (value == 'edit') onTap();
                      if (value == 'delete') onDelete();
                    },
                    itemBuilder: (context) => const [
                      PopupMenuItem(
                        value: 'edit',
                        child: ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(Icons.edit_outlined),
                          title: Text('Edit'),
                        ),
                      ),
                      PopupMenuItem(
                        value: 'delete',
                        child: ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(Icons.delete_outline),
                          title: Text('Delete'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const Spacer(),
              Text(
                product.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Flexible(child: Tag(label: product.category)),
                  const Spacer(),
                  Text(
                    formatMoney(product.price, symbol),
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: scheme.primary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
