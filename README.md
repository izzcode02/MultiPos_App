# Multi POS

An offline-first point of sale app for small shops. Products, staff, sales and
settings live on the device with Hive, so the app keeps working without an
account or an internet connection.

## Features

- **Register**: searchable catalogue, category filters, cart, cash/card/QR
  checkout and automatic change calculation.
- **Products**: create, edit and delete items, with an optional photo and a
  colour tile for items without one.
- **Reports**: revenue trend, payment breakdown, top sellers, transaction
  history and a PDF export.
- **Receipts**: 80mm PDF receipts and a sales report, plus optional ESC/POS
  printing to a paired Bluetooth thermal printer.
- **Staff**: cashier and manager profiles that can be activated or hidden from
  the register.
- **Settings**: store details, currency, tax, light/dark theme and printer
  pairing.
- **Sample data**: fills an empty install with demo products and sales so the
  screens are easy to explore.

## Getting started

```bash
flutter pub get
flutter run
```

Requires Flutter 3.50 or newer and Dart 3.14 or newer.

### Platforms

Android, iOS, web, Windows, macOS and Linux scaffolds are included.

- Bluetooth thermal printing works on Android and other platforms where the
  `print_bluetooth_thermal` plugin is available. Elsewhere the app still prints
  PDF receipts through the system print dialog.
- On Android, pair the printer in system Bluetooth settings, then choose it
  under **More → Store settings → Receipt printer**.

## Data

Everything is stored locally in Hive boxes (`products`, `staff`, `sales`,
`settings`). There is no cloud sync, no authentication and no Firebase.

**More → Reset everything** clears all local data. Use it before handing a
device to someone else.

## Project layout

```
lib/
  app/          router, routes, theme and app root
  core/         models, Hive-backed store, receipts and utilities
  ui/           dashboard, register, products, reports, more and widgets
test/           store, formatter and widget tests
```

## Checks

```bash
flutter analyze
flutter test
flutter build web
```
