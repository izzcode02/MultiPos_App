import 'thermal_printer_stub.dart'
    if (dart.library.io) 'thermal_printer_io.dart' as impl;

import 'thermal_printer_base.dart';

export 'thermal_printer_base.dart';

abstract final class ThermalPrinter {
  static Future<List<PrinterDevice>> pairedDevices() => impl.pairedDevices();

  static Future<void> printBytes({
    required String macAddress,
    required List<int> bytes,
  }) {
    return impl.printBytes(macAddress: macAddress, bytes: bytes);
  }
}
