import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:multipos/app/routes.dart';
import 'package:multipos/core/data/app_store.dart';
import 'package:multipos/ui/widgets/app_page.dart';
import 'package:multipos/ui/widgets/feedback.dart';
import 'package:multipos/ui/widgets/section_header.dart';
import 'package:provider/provider.dart';

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final settings = store.settings;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return AppPage(
      title: 'More',
      subtitle: 'Store setup, data and app info',
      child: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          Card(
            color: scheme.primaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: scheme.primary,
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: Icon(
                      Icons.storefront_rounded,
                      color: scheme.onPrimary,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          settings.storeName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleLarge?.copyWith(
                            color: scheme.onPrimaryContainer,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          settings.address.isEmpty
                              ? 'Add your shop details in settings'
                              : settings.address,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onPrimaryContainer.withValues(
                              alpha: 0.8,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          _MenuCard(
            title: 'Store',
            tiles: [
              _MenuTile(
                icon: Icons.settings_outlined,
                title: 'Store settings',
                subtitle: 'Branding, currency, tax and printer',
                onTap: () => context.go(Routes.settings),
              ),
              _MenuTile(
                icon: Icons.groups_outlined,
                title: 'Staff & access',
                subtitle: '${store.staff.length} people, ${store.activeStaff.length} active',
                onTap: () => context.go(Routes.staff),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _MenuCard(
            title: 'Data',
            tiles: [
              _MenuTile(
                icon: Icons.auto_awesome_outlined,
                title: 'Load sample data',
                subtitle: 'Fill empty sections with demo products and sales',
                onTap: () => _loadSamples(context, store),
              ),
              _MenuTile(
                icon: Icons.delete_sweep_outlined,
                title: 'Clear sales history',
                subtitle: '${store.sales.length} sales saved on this device',
                onTap: () => _clearSales(context, store),
              ),
              _MenuTile(
                icon: Icons.restart_alt,
                title: 'Reset everything',
                subtitle: 'Removes products, staff, sales and settings',
                destructive: true,
                onTap: () => _resetAll(context, store),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _MenuCard(
            title: 'About',
            tiles: [
              const _MenuTile(
                icon: Icons.shopping_bag_outlined,
                title: 'Multi POS',
                subtitle: 'Offline-first point of sale',
                trailing: Text('2.0.0'),
              ),
              const _MenuTile(
                icon: Icons.smartphone_outlined,
                title: 'Storage',
                subtitle: 'Data lives on this device',
                trailing: Text('Local'),
              ),
              const _MenuTile(
                icon: Icons.wifi_off_outlined,
                title: 'Works without internet',
                subtitle: 'No account, no cloud, no lock-in',
                trailing: Text('Offline'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _loadSamples(BuildContext context, AppStore store) async {
    await store.loadSampleData();
    if (context.mounted) {
      showAppSnack(context, 'Sample catalogue and sales loaded');
    }
  }

  Future<void> _clearSales(BuildContext context, AppStore store) async {
    final confirmed = await confirmAction(
      context,
      title: 'Clear sales history?',
      message:
          'This removes all recorded sales on this device. Products and staff stay.',
      confirmLabel: 'Clear sales',
      destructive: true,
    );
    if (!confirmed) return;
    await store.clearSales();
    if (context.mounted) {
      showAppSnack(context, 'Sales history cleared');
    }
  }

  Future<void> _resetAll(BuildContext context, AppStore store) async {
    final confirmed = await confirmAction(
      context,
      title: 'Reset all data?',
      message:
          'Everything - products, staff, sales and settings - will be deleted. This cannot be undone.',
      confirmLabel: 'Reset everything',
      destructive: true,
    );
    if (!confirmed) return;
    await store.resetAll();
    if (context.mounted) {
      showAppSnack(context, 'All data reset');
    }
  }
}

class _MenuCard extends StatelessWidget {
  const _MenuCard({required this.title, required this.tiles});

  final String title;
  final List<Widget> tiles;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionHeader(title: title),
            const SizedBox(height: 6),
            for (var index = 0; index < tiles.length; index++) ...[
              if (index > 0) const Divider(height: 1),
              tiles[index],
            ],
          ],
        ),
      ),
    );
  }
}

class _MenuTile extends StatelessWidget {
  const _MenuTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onTap,
    this.trailing,
    this.destructive = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;
  final Widget? trailing;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = destructive ? scheme.error : scheme.primary;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      onTap: onTap,
      leading: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(11),
        ),
        child: Icon(icon, size: 20, color: color),
      ),
      title: Text(title),
      subtitle: Text(subtitle),
      trailing:
          trailing ??
          (onTap == null
              ? null
              : Icon(
                  Icons.chevron_right,
                  color: scheme.onSurfaceVariant,
                )),
    );
  }
}
