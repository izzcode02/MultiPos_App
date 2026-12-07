import 'thermal_printer_base.dart';

Future<List<PrinterDevice>> pairedDevices() async => const [];

Future<void> printBytes({
  required String macAddress,
  required List<int> bytes,
}) async {
  throw UnsupportedError(
    'Bluetooth printing is only available on mobile and desktop.',
  );
}
