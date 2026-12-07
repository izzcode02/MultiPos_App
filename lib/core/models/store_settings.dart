class StoreSettings {
  const StoreSettings({
    this.storeName = 'Multi POS',
    this.address = '',
    this.phone = '',
    this.receiptFooter = 'Thank you for your purchase',
    this.currencySymbol = 'RM',
    this.taxPercent = 0,
    this.themeMode = 'system',
    this.autoPrint = false,
    this.printerName,
    this.printerMac,
  });

  final String storeName;
  final String address;
  final String phone;
  final String receiptFooter;
  final String currencySymbol;
  final double taxPercent;
  final String themeMode;
  final bool autoPrint;
  final String? printerName;
  final String? printerMac;

  StoreSettings copyWith({
    String? storeName,
    String? address,
    String? phone,
    String? receiptFooter,
    String? currencySymbol,
    double? taxPercent,
    String? themeMode,
    bool? autoPrint,
    String? printerName,
    String? printerMac,
    bool clearPrinter = false,
  }) {
    return StoreSettings(
      storeName: storeName ?? this.storeName,
      address: address ?? this.address,
      phone: phone ?? this.phone,
      receiptFooter: receiptFooter ?? this.receiptFooter,
      currencySymbol: currencySymbol ?? this.currencySymbol,
      taxPercent: taxPercent ?? this.taxPercent,
      themeMode: themeMode ?? this.themeMode,
      autoPrint: autoPrint ?? this.autoPrint,
      printerName: clearPrinter ? null : (printerName ?? this.printerName),
      printerMac: clearPrinter ? null : (printerMac ?? this.printerMac),
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'storeName': storeName,
      'address': address,
      'phone': phone,
      'receiptFooter': receiptFooter,
      'currencySymbol': currencySymbol,
      'taxPercent': taxPercent,
      'themeMode': themeMode,
      'autoPrint': autoPrint,
      'printerName': printerName,
      'printerMac': printerMac,
    };
  }

  factory StoreSettings.fromMap(Map<String, dynamic> map) {
    return StoreSettings(
      storeName: map['storeName'] as String? ?? 'Multi POS',
      address: map['address'] as String? ?? '',
      phone: map['phone'] as String? ?? '',
      receiptFooter: map['receiptFooter'] as String? ?? 'Thank you for your purchase',
      currencySymbol: map['currencySymbol'] as String? ?? 'RM',
      taxPercent: (map['taxPercent'] as num?)?.toDouble() ?? 0,
      themeMode: map['themeMode'] as String? ?? 'system',
      autoPrint: map['autoPrint'] as bool? ?? false,
      printerName: map['printerName'] as String?,
      printerMac: map['printerMac'] as String?,
    );
  }
}
