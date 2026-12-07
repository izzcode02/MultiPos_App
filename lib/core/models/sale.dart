import 'dart:math' as math;

import 'package:multipos/core/utils/formatters.dart';

const paymentMethods = <String>['Cash', 'Card', 'QR'];

class SaleLine {
  const SaleLine({
    required this.productId,
    required this.name,
    required this.price,
    required this.quantity,
  });

  final String productId;
  final String name;
  final double price;
  final int quantity;

  double get total => roundMoney(price * quantity);

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'productId': productId,
      'name': name,
      'price': price,
      'quantity': quantity,
    };
  }

  factory SaleLine.fromMap(Map<String, dynamic> map) {
    return SaleLine(
      productId: map['productId'] as String? ?? '',
      name: map['name'] as String? ?? 'Item',
      price: (map['price'] as num?)?.toDouble() ?? 0,
      quantity: (map['quantity'] as num?)?.toInt() ?? 0,
    );
  }
}

class Sale {
  const Sale({
    required this.id,
    required this.lines,
    required this.subtotal,
    required this.tax,
    required this.total,
    required this.amountPaid,
    required this.paymentMethod,
    required this.cashierName,
    required this.createdAt,
  });

  final String id;
  final List<SaleLine> lines;
  final double subtotal;
  final double tax;
  final double total;
  final double amountPaid;
  final String paymentMethod;
  final String cashierName;
  final DateTime createdAt;

  double get change => math.max(0, roundMoney(amountPaid - total));

  int get itemCount => lines.fold(0, (sum, line) => sum + line.quantity);

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'id': id,
      'lines': lines.map((line) => line.toMap()).toList(),
      'subtotal': subtotal,
      'tax': tax,
      'total': total,
      'amountPaid': amountPaid,
      'paymentMethod': paymentMethod,
      'cashierName': cashierName,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory Sale.fromMap(Map<String, dynamic> map) {
    final rawLines = map['lines'] as List<dynamic>? ?? const <dynamic>[];
    return Sale(
      id: map['id'] as String? ?? '',
      lines: rawLines
          .whereType<Map<dynamic, dynamic>>()
          .map((line) => SaleLine.fromMap(Map<String, dynamic>.from(line)))
          .toList(),
      subtotal: (map['subtotal'] as num?)?.toDouble() ?? 0,
      tax: (map['tax'] as num?)?.toDouble() ?? 0,
      total: (map['total'] as num?)?.toDouble() ?? 0,
      amountPaid: (map['amountPaid'] as num?)?.toDouble() ?? 0,
      paymentMethod: map['paymentMethod'] as String? ?? 'Cash',
      cashierName: map['cashierName'] as String? ?? 'Walk-in',
      createdAt: DateTime.tryParse(map['createdAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}
