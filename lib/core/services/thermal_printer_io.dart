import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';

import 'thermal_printer_base.dart';

Future<List<PrinterDevice>> pairedDevices() async {
  final devices = await PrintBluetoothThermal.pairedBluetooths;
  return [
    for (final device in devices)
      PrinterDevice(name: device.name, macAddress: device.macAdress),
  ];
}

Future<void> printBytes({
  required String macAddress,
  required List<int> bytes,
}) async {
  final connected = await PrintBluetoothThermal.connect(
    macPrinterAddress: macAddress,
  );
  if (!connected) {
    throw Exception(
      'Could not connect to the printer. Make sure it is paired and switched on.',
    );
  }
  try {
    await PrintBluetoothThermal.writeBytes(bytes);
  } finally {
    await PrintBluetoothThermal.disconnect;
  }
}
