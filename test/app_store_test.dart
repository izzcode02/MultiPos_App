import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:multipos/core/data/app_store.dart';
import 'package:multipos/core/models/product.dart';
import 'package:multipos/core/models/sale.dart';

void main() {
  late Directory directory;
  late AppStore store;

  setUpAll(() async {
    directory = await Directory.systemTemp.createTemp('multipos_store_test');
    Hive.init(directory.path);
  });

  setUp(() async {
    store = await AppStore.open(initializeHive: false);
    await store.resetAll();
  });

  tearDown(() async {
    await Hive.close();
  });

  tearDownAll(() async {
    await Hive.deleteFromDisk();
    await directory.delete(recursive: true);
  });

  test('products are created, edited and deleted', () async {
    final product = await store.addProduct(
      name: '  Iced Latte  ',
      price: 12.344,
      category: 'Beverage',
      colorValue: productColorValues.first,
    );

    expect(store.products, hasLength(1));
    expect(store.products.single.name, 'Iced Latte');
    expect(store.products.single.price, 12.34);

    await store.updateProduct(
      product.copyWith(name: 'Iced Mocha', price: 14),
    );

    expect(store.productById(product.id)?.name, 'Iced Mocha');
    expect(store.productById(product.id)?.price, 14);

    await store.deleteProduct(product.id);

    expect(store.products, isEmpty);
    expect(store.productById(product.id), isNull);
  });

  test('sales apply tax, change and remove cleanly', () async {
    await store.saveSettings(store.settings.copyWith(taxPercent: 10));

    final sale = await store.completeSale(
      lines: const [
        SaleLine(
          productId: 'latte',
          name: 'Iced Latte',
          price: 12.5,
          quantity: 2,
        ),
      ],
      amountPaid: 30,
      paymentMethod: 'Cash',
      cashierName: 'Aina',
    );

    expect(sale.subtotal, 25);
    expect(sale.tax, 2.5);
    expect(sale.total, 27.5);
    expect(sale.change, 2.5);
    expect(sale.itemCount, 2);
    expect(store.sales.single.id, sale.id);

    await store.deleteSale(sale.id);

    expect(store.sales, isEmpty);
  });

  test('card payments record the exact total', () async {
    final sale = await store.completeSale(
      lines: const [
        SaleLine(
          productId: 'bag',
          name: 'Tote Bag',
          price: 25,
          quantity: 1,
        ),
      ],
      amountPaid: 1,
      paymentMethod: 'Card',
      cashierName: 'Walk-in',
    );

    expect(sale.amountPaid, 25);
    expect(sale.change, 0);
  });

  test('settings survive a save and can clear a printer', () async {
    await store.saveSettings(
      store.settings.copyWith(
        storeName: 'Kedai Biru',
        taxPercent: 6,
        printerName: 'RP58',
        printerMac: '00:11:22:33:44:55',
      ),
    );

    expect(store.settings.storeName, 'Kedai Biru');
    expect(store.settings.printerMac, '00:11:22:33:44:55');

    await store.saveSettings(store.settings.copyWith(clearPrinter: true));

    expect(store.settings.printerName, isNull);
    expect(store.settings.printerMac, isNull);
  });

  test('sample data only fills empty boxes', () async {
    await store.loadSampleData();

    final productCount = store.products.length;
    final saleCount = store.sales.length;

    expect(productCount, greaterThan(0));
    expect(store.staff, isNotEmpty);
    expect(saleCount, greaterThan(0));

    await store.loadSampleData();

    expect(store.products.length, productCount);
    expect(store.sales.length, saleCount);
  });
}
