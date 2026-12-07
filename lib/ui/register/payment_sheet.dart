import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:multipos/core/models/sale.dart';
import 'package:multipos/core/utils/formatters.dart';

class PaymentResult {
  const PaymentResult({required this.method, required this.amountPaid});

  final String method;
  final double amountPaid;
}

Future<PaymentResult?> showPaymentSheet(
  BuildContext context, {
  required double total,
  required String symbol,
}) {
  return showModalBottomSheet<PaymentResult>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => _PaymentSheet(total: total, symbol: symbol),
  );
}

class _PaymentSheet extends StatefulWidget {
  const _PaymentSheet({required this.total, required this.symbol});

  final double total;
  final String symbol;

  @override
  State<_PaymentSheet> createState() => _PaymentSheetState();
}

class _PaymentSheetState extends State<_PaymentSheet> {
  late final TextEditingController _amountController;
  String _method = paymentMethods.first;

  @override
  void initState() {
    super.initState();
    _amountController = TextEditingController(
      text: widget.total.toStringAsFixed(2),
    );
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  double get _amount => double.tryParse(_amountController.text.trim()) ?? 0;

  double get _change => _amount - widget.total;

  bool get _canConfirm => _method != 'Cash' || _amount >= widget.total;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isCash = _method == 'Cash';
    final quickAmounts = <double>{
      widget.total,
      widget.total.ceilToDouble(),
      widget.total + 10,
      widget.total + 20,
    }.toList()..sort();

    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 8,
        bottom: 20 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Take payment', style: theme.textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(
              'Amount due',
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              formatMoney(widget.total, widget.symbol),
              style: theme.textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w800,
                letterSpacing: -0.8,
              ),
            ),
            const SizedBox(height: 20),
            SegmentedButton<String>(
              segments: [
                for (final method in paymentMethods)
                  ButtonSegment<String>(
                    value: method,
                    label: Text(method),
                    icon: Icon(
                      switch (method) {
                        'Cash' => Icons.payments_outlined,
                        'Card' => Icons.credit_card_outlined,
                        _ => Icons.qr_code_2,
                      },
                    ),
                  ),
              ],
              selected: {_method},
              showSelectedIcon: false,
              onSelectionChanged: (selection) {
                setState(() => _method = selection.first);
              },
            ),
            if (isCash) ...[
              const SizedBox(height: 20),
              TextField(
                controller: _amountController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                ],
                decoration: InputDecoration(
                  labelText: 'Cash received',
                  prefixText: '${widget.symbol} ',
                ),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final amount in quickAmounts)
                    ChoiceChip(
                      label: Text(
                        amount == widget.total
                            ? 'Exact'
                            : '+${(amount - widget.total).toStringAsFixed(0)}',
                      ),
                      selected: _amount == amount,
                      onSelected: (_) {
                        _amountController.text = amount.toStringAsFixed(2);
                        setState(() {});
                      },
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: _change >= 0
                      ? scheme.primaryContainer.withValues(alpha: 0.5)
                      : scheme.errorContainer,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    Text(
                      _change >= 0 ? 'Change due' : 'Short by',
                      style: theme.textTheme.bodyMedium,
                    ),
                    const Spacer(),
                    Text(
                      formatMoney(_change.abs(), widget.symbol),
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: _change >= 0
                            ? scheme.onPrimaryContainer
                            : scheme.onErrorContainer,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: FilledButton.icon(
                    onPressed: _canConfirm
                        ? () {
                            Navigator.of(context).pop(
                              PaymentResult(
                                method: _method,
                                amountPaid: isCash ? _amount : widget.total,
                              ),
                            );
                          }
                        : null,
                    icon: const Icon(Icons.check_circle_outline),
                    label: const Text('Complete sale'),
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
