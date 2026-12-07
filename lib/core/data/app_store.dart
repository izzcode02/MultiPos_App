import 'package:hive_ce/hive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:multipos/core/data/hive_init.dart';
import 'package:multipos/core/models/product.dart';
import 'package:multipos/core/models/sale.dart';
import 'package:multipos/core/models/staff_member.dart';
import 'package:multipos/core/models/store_settings.dart';
import 'package:multipos/core/utils/formatters.dart';
import 'package:uuid/uuid.dart';

class AppStore extends ChangeNotifier {
  AppStore._(
    this._productsBox,
    this._staffBox,
    this._salesBox,
    this._settingsBox,
  ) {
    _hydrate();
  }

  static const _productsKey = 'products';
  static const _staffKey = 'staff';
  static const _salesKey = 'sales';
  static const _settingsKey = 'settings';

  static final Uuid _uuid = Uuid();

  final Box<dynamic> _productsBox;
  final Box<dynamic> _staffBox;
  final Box<dynamic> _salesBox;
  final Box<dynamic> _settingsBox;

  final List<Product> _products = [];
  final List<StaffMember> _staff = [];
  final List<Sale> _sales = [];
  StoreSettings _settings = const StoreSettings();

  List<Product> get products {
    final list = [..._products];
    list.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return List.unmodifiable(list);
  }

  List<StaffMember> get staff {
    final list = [..._staff];
    list.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return List.unmodifiable(list);
  }

  List<StaffMember> get activeStaff =>
      staff.where((member) => member.isActive).toList();

  List<Sale> get sales {
    final list = [..._sales];
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return List.unmodifiable(list);
  }

  StoreSettings get settings => _settings;

  ThemeMode get themeMode {
    return switch (_settings.themeMode) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
  }

  static Future<AppStore> open({bool initializeHive = true}) async {
    if (initializeHive) {
      await initHiveStorage();
    }
    final products = await Hive.openBox<dynamic>(_productsKey);
    final staff = await Hive.openBox<dynamic>(_staffKey);
    final sales = await Hive.openBox<dynamic>(_salesKey);
    final settings = await Hive.openBox<dynamic>(_settingsKey);
    return AppStore._(products, staff, sales, settings);
  }

  void _hydrate() {
    _products
      ..clear()
      ..addAll(
        _productsBox.values
            .whereType<Map<dynamic, dynamic>>()
            .map((value) => Product.fromMap(Map<String, dynamic>.from(value))),
      );
    _staff
      ..clear()
      ..addAll(
        _staffBox.values
            .whereType<Map<dynamic, dynamic>>()
            .map((value) => StaffMember.fromMap(Map<String, dynamic>.from(value))),
      );
    _sales
      ..clear()
      ..addAll(
        _salesBox.values
            .whereType<Map<dynamic, dynamic>>()
            .map((value) => Sale.fromMap(Map<String, dynamic>.from(value))),
      );

    final rawSettings = _settingsBox.get(_settingsKey);
    _settings = rawSettings is Map<dynamic, dynamic>
        ? StoreSettings.fromMap(Map<String, dynamic>.from(rawSettings))
        : const StoreSettings();
  }

  Product? productById(String id) {
    for (final product in _products) {
      if (product.id == id) return product;
    }
    return null;
  }

  StaffMember? staffById(String id) {
    for (final member in _staff) {
      if (member.id == id) return member;
    }
    return null;
  }

  Future<Product> addProduct({
    required String name,
    required double price,
    required String category,
    required int colorValue,
    String? imageBase64,
  }) async {
    final now = DateTime.now();
    final product = Product(
      id: _uuid.v4(),
      name: name.trim(),
      price: roundMoney(price),
      category: category,
      colorValue: colorValue,
      imageBase64: imageBase64,
      createdAt: now,
      updatedAt: now,
    );
    await _productsBox.put(product.id, product.toMap());
    _products.add(product);
    notifyListeners();
    return product;
  }

  Future<void> updateProduct(Product product) async {
    final updated = product.copyWith(updatedAt: DateTime.now());
    await _productsBox.put(updated.id, updated.toMap());
    final index = _products.indexWhere((item) => item.id == updated.id);
    if (index == -1) {
      _products.add(updated);
    } else {
      _products[index] = updated;
    }
    notifyListeners();
  }

  Future<void> deleteProduct(String id) async {
    await _productsBox.delete(id);
    _products.removeWhere((product) => product.id == id);
    notifyListeners();
  }

  Future<StaffMember> addStaff({
    required String name,
    required String role,
    required String email,
    required String phone,
    required bool isActive,
  }) async {
    final member = StaffMember(
      id: _uuid.v4(),
      name: name.trim(),
      role: role,
      email: email.trim(),
      phone: phone.trim(),
      isActive: isActive,
      createdAt: DateTime.now(),
    );
    await _staffBox.put(member.id, member.toMap());
    _staff.add(member);
    notifyListeners();
    return member;
  }

  Future<void> updateStaff(StaffMember member) async {
    await _staffBox.put(member.id, member.toMap());
    final index = _staff.indexWhere((item) => item.id == member.id);
    if (index == -1) {
      _staff.add(member);
    } else {
      _staff[index] = member;
    }
    notifyListeners();
  }

  Future<void> deleteStaff(String id) async {
    await _staffBox.delete(id);
    _staff.removeWhere((member) => member.id == id);
    notifyListeners();
  }

  Future<Sale> completeSale({
    required List<SaleLine> lines,
    required double amountPaid,
    required String paymentMethod,
    required String cashierName,
    DateTime? createdAt,
  }) async {
    final subtotal = roundMoney(
      lines.fold(0, (sum, line) => sum + line.total),
    );
    final tax = roundMoney(subtotal * _settings.taxPercent / 100);
    final total = roundMoney(subtotal + tax);
    final sale = Sale(
      id: _uuid.v4(),
      lines: List.unmodifiable(lines),
      subtotal: subtotal,
      tax: tax,
      total: total,
      amountPaid: paymentMethod == 'Cash' ? roundMoney(amountPaid) : total,
      paymentMethod: paymentMethod,
      cashierName: cashierName,
      createdAt: createdAt ?? DateTime.now(),
    );
    await _salesBox.put(sale.id, sale.toMap());
    _sales.add(sale);
    notifyListeners();
    return sale;
  }

  Future<void> deleteSale(String id) async {
    await _salesBox.delete(id);
    _sales.removeWhere((sale) => sale.id == id);
    notifyListeners();
  }

  List<Sale> salesBetween(DateTime start, DateTime end) {
    return sales
        .where(
          (sale) =>
              !sale.createdAt.isBefore(start) && !sale.createdAt.isAfter(end),
        )
        .toList();
  }

  List<Sale> salesOn(DateTime day) => salesBetween(startOfDay(day), endOfDay(day));

  double revenueOn(DateTime day) {
    return salesOn(day).fold(0, (sum, sale) => sum + sale.total);
  }

  Future<void> saveSettings(StoreSettings settings) async {
    _settings = settings;
    await _settingsBox.put(_settingsKey, settings.toMap());
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode mode) {
    return saveSettings(_settings.copyWith(themeMode: mode.name));
  }

  Future<void> toggleTheme() {
    final next = themeMode == ThemeMode.dark ? 'light' : 'dark';
    return saveSettings(_settings.copyWith(themeMode: next));
  }

  Future<void> clearSales() async {
    await _salesBox.clear();
    _sales.clear();
    notifyListeners();
  }

  Future<void> resetAll() async {
    await _productsBox.clear();
    await _staffBox.clear();
    await _salesBox.clear();
    await _settingsBox.clear();
    _products.clear();
    _staff.clear();
    _sales.clear();
    _settings = const StoreSettings();
    notifyListeners();
  }

  Future<void> loadSampleData() async {
    if (_products.isEmpty) {
      final samples = <(String, double, String, int)>[
        ('Espresso', 8, 'Beverage', productColorValues[0]),
        ('Iced Latte', 12.5, 'Beverage', productColorValues[1]),
        ('Butter Croissant', 7.5, 'Food', productColorValues[5]),
        ('Chicken Rice', 15, 'Food', productColorValues[6]),
        ('Tote Bag', 25, 'Merchandise', productColorValues[3]),
        ('Gift Wrapping', 5, 'Service', productColorValues[2]),
      ];
      for (final sample in samples) {
        await addProduct(
          name: sample.$1,
          price: sample.$2,
          category: sample.$3,
          colorValue: sample.$4,
        );
      }
    }

    if (_staff.isEmpty) {
      await addStaff(
        name: 'Aina Rahman',
        role: 'Cashier',
        email: 'aina@multipos.local',
        phone: '0123456789',
        isActive: true,
      );
      await addStaff(
        name: 'Daniel Lee',
        role: 'Supervisor',
        email: 'daniel@multipos.local',
        phone: '0198765432',
        isActive: true,
      );
    }

    if (_sales.isEmpty) {
      final catalogue = products;
      if (catalogue.isEmpty) return;
      final cashier = activeStaff.isEmpty ? 'Walk-in' : activeStaff.first.name;
      final today = startOfDay(DateTime.now());
      for (var daysAgo = 6; daysAgo >= 0; daysAgo--) {
        final day = today.subtract(Duration(days: daysAgo));
        for (var order = 0; order < 2; order++) {
          final first = catalogue[(daysAgo + order) % catalogue.length];
          final second =
              catalogue[(daysAgo + order + 2) % catalogue.length];
          final lines = [
            SaleLine(
              productId: first.id,
              name: first.name,
              price: first.price,
              quantity: order == 0 ? 2 : 1,
            ),
            SaleLine(
              productId: second.id,
              name: second.name,
              price: second.price,
              quantity: 1,
            ),
          ];
          final total = lines.fold(0.0, (sum, line) => sum + line.total);
          await completeSale(
            lines: lines,
            amountPaid: total,
            paymentMethod: order == 0 ? 'Cash' : 'Card',
            cashierName: cashier,
            createdAt: day.add(Duration(hours: 9 + order * 5)),
          );
        }
      }
    }
  }
}
