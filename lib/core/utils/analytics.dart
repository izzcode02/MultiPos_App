import 'package:multipos/core/data/app_store.dart';
import 'package:multipos/core/models/sale.dart';
import 'package:multipos/core/utils/formatters.dart';

class ProductTotal {
  const ProductTotal({
    required this.name,
    required this.quantity,
    required this.revenue,
    required this.colorValue,
  });

  final String name;
  final int quantity;
  final double revenue;
  final int colorValue;
}

class PaymentTotal {
  const PaymentTotal({
    required this.method,
    required this.orders,
    required this.amount,
  });

  final String method;
  final int orders;
  final double amount;
}

List<ProductTotal> topProductsOf(
  AppStore store,
  Iterable<Sale> sales, {
  int limit = 5,
}) {
  final totals = <String, ProductTotal>{};
  for (final sale in sales) {
    for (final line in sale.lines) {
      final existing = totals[line.productId];
      totals[line.productId] = ProductTotal(
        name: line.name,
        quantity: (existing?.quantity ?? 0) + line.quantity,
        revenue: roundMoney((existing?.revenue ?? 0) + line.total),
        colorValue:
            store.productById(line.productId)?.colorValue ?? 0xFF0F766E,
      );
    }
  }
  final list = totals.values.toList()
    ..sort((a, b) => b.revenue.compareTo(a.revenue));
  return limit <= 0 ? list : list.take(limit).toList();
}

List<PaymentTotal> paymentTotalsOf(Iterable<Sale> sales) {
  final totals = <String, PaymentTotal>{};
  for (final sale in sales) {
    final existing = totals[sale.paymentMethod];
    totals[sale.paymentMethod] = PaymentTotal(
      method: sale.paymentMethod,
      orders: (existing?.orders ?? 0) + 1,
      amount: roundMoney((existing?.amount ?? 0) + sale.total),
    );
  }
  final list = totals.values.toList()
    ..sort((a, b) => b.amount.compareTo(a.amount));
  return list;
}
