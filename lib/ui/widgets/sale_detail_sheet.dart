import 'package:material_ui/material_ui.dart';
import 'package:multipos/core/data/app_store.dart';
import 'package:multipos/core/models/sale.dart';
import 'package:multipos/core/services/receipt_service.dart';
import 'package:multipos/core/utils/formatters.dart';
import 'package:multipos/ui/widgets/feedback.dart';
import 'package:multipos/ui/widgets/tag.dart';
import 'package:provider/provider.dart';

Future<void> showSaleDetail(BuildContext context, Sale sale) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => SaleDetailSheet(sale: sale),
  );
}

class SaleDetailSheet extends StatelessWidget {
  const SaleDetailSheet({super.key, required this.sale});

  final Sale sale;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final settings = store.settings;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.72,
      minChildSize: 0.45,
      maxChildSize: 0.95,
      builder: (context, controller) {
        return ListView(
          controller: controller,
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        formatMoney(sale.total, settings.currencySymbol),
                        style: theme.textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.6,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Receipt #${ReceiptService.shortId(sale.id)}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                Tag(
                  label: sale.paymentMethod,
                  icon: Icons.payments_outlined,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              '${formatDateTime(sale.createdAt)}  ·  ${sale.cashierName}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            const Divider(height: 28),
            for (final line in sale.lines)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(line.name, style: theme.textTheme.bodyMedium),
                          Text(
                            '${line.quantity} x ${formatMoney(line.price, settings.currencySymbol)}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      formatMoney(line.total, settings.currencySymbol),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            const Divider(height: 20),
            _TotalRow(label: 'Subtotal', value: sale.subtotal),
            if (sale.tax > 0) _TotalRow(label: 'Tax', value: sale.tax),
            _TotalRow(label: 'Total', value: sale.total, bold: true),
            _TotalRow(label: 'Paid', value: sale.amountPaid),
            _TotalRow(label: 'Change', value: sale.change),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _printPdf(context),
                    icon: const Icon(Icons.picture_as_pdf_outlined),
                    label: const Text('PDF receipt'),
                  ),
                ),
                if (settings.printerMac != null) ...[
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () => _printThermal(context),
                      icon: const Icon(Icons.print_outlined),
                      label: const Text('Thermal'),
                    ),
                  ),
                ],
              ],
            ),
          ],
        );
      },
    );
  }

  Future<void> _printPdf(BuildContext context) async {
    final store = context.read<AppStore>();
    try {
      await ReceiptService.printReceiptPdf(
        sale: sale,
        settings: store.settings,
      );
    } on Exception catch (error) {
      if (context.mounted) {
        showAppSnack(context, 'Could not print receipt: $error', error: true);
      }
    }
  }

  Future<void> _printThermal(BuildContext context) async {
    final store = context.read<AppStore>();
    final mac = store.settings.printerMac;
    if (mac == null) return;
    try {
      await ReceiptService.printThermalReceipt(
        sale: sale,
        settings: store.settings,
        macAddress: mac,
      );
      if (context.mounted) {
        showAppSnack(context, 'Receipt sent to printer');
      }
    } on Exception catch (error) {
      if (context.mounted) {
        showAppSnack(context, error.toString(), error: true);
      }
    }
  }
}

class _TotalRow extends StatelessWidget {
  const _TotalRow({
    required this.label,
    required this.value,
    this.bold = false,
  });

  final String label;
  final double value;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final symbol = store.settings.currencySymbol;
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: bold ? FontWeight.w700 : FontWeight.normal,
              ),
            ),
          ),
          Text(
            formatMoney(value, symbol),
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
