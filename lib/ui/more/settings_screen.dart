import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:multipos/core/data/app_store.dart';
import 'package:multipos/core/services/receipt_service.dart';
import 'package:multipos/core/services/thermal_printer.dart';
import 'package:multipos/core/utils/validators.dart';
import 'package:multipos/ui/widgets/app_page.dart';
import 'package:multipos/ui/widgets/feedback.dart';
import 'package:multipos/ui/widgets/section_header.dart';
import 'package:provider/provider.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _addressController;
  late final TextEditingController _phoneController;
  late final TextEditingController _footerController;
  late final TextEditingController _symbolController;
  late final TextEditingController _taxController;

  late bool _autoPrint;
  String? _printerName;
  String? _printerMac;
  bool _saving = false;
  bool _loadingPrinters = false;

  @override
  void initState() {
    super.initState();
    final settings = context.read<AppStore>().settings;
    _nameController = TextEditingController(text: settings.storeName);
    _addressController = TextEditingController(text: settings.address);
    _phoneController = TextEditingController(text: settings.phone);
    _footerController = TextEditingController(text: settings.receiptFooter);
    _symbolController = TextEditingController(text: settings.currencySymbol);
    _taxController = TextEditingController(
      text: settings.taxPercent.toStringAsFixed(
        settings.taxPercent == settings.taxPercent.roundToDouble() ? 0 : 1,
      ),
    );
    _autoPrint = settings.autoPrint;
    _printerName = settings.printerName;
    _printerMac = settings.printerMac;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _addressController.dispose();
    _phoneController.dispose();
    _footerController.dispose();
    _symbolController.dispose();
    _taxController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final scheme = Theme.of(context).colorScheme;

    return AppPage(
      title: 'Store settings',
      subtitle: 'Branding, tax, appearance and receipts',
      actions: [
        IconButton(
          tooltip: 'Save settings',
          onPressed: _saving ? null : _save,
          icon: const Icon(Icons.save_outlined),
        ),
      ],
      child: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.only(bottom: 40),
          children: [
            _SettingsCard(
              title: 'Store details',
              subtitle: 'Shown on receipts and around the app',
              children: [
                TextFormField(
                  controller: _nameController,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(labelText: 'Store name'),
                  validator: (value) =>
                      validateRequired(value, message: 'Enter a store name'),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _addressController,
                  textCapitalization: TextCapitalization.sentences,
                  minLines: 1,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Address (optional)',
                  ),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Phone (optional)',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _SettingsCard(
              title: 'Appearance',
              subtitle: 'Applies immediately',
              children: [
                SegmentedButton<ThemeMode>(
                  segments: const [
                    ButtonSegment(
                      value: ThemeMode.system,
                      icon: Icon(Icons.brightness_auto_outlined),
                      label: Text('Auto'),
                    ),
                    ButtonSegment(
                      value: ThemeMode.light,
                      icon: Icon(Icons.light_mode_outlined),
                      label: Text('Light'),
                    ),
                    ButtonSegment(
                      value: ThemeMode.dark,
                      icon: Icon(Icons.dark_mode_outlined),
                      label: Text('Dark'),
                    ),
                  ],
                  selected: {store.themeMode},
                  showSelectedIcon: false,
                  onSelectionChanged: (selection) =>
                      store.setThemeMode(selection.first),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _SettingsCard(
              title: 'Sales & receipts',
              subtitle: 'Currency, tax and receipt footer',
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 112,
                      child: TextFormField(
                        controller: _symbolController,
                        textCapitalization: TextCapitalization.characters,
                        inputFormatters: [
                          LengthLimitingTextInputFormatter(4),
                        ],
                        decoration: const InputDecoration(
                          labelText: 'Currency',
                          hintText: 'RM',
                        ),
                        validator: (value) => validateRequired(
                          value,
                          message: 'Required',
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _taxController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                        ],
                        decoration: const InputDecoration(
                          labelText: 'Tax rate',
                          suffixText: '%',
                        ),
                        validator: validatePercent,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _footerController,
                  textCapitalization: TextCapitalization.sentences,
                  minLines: 1,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Receipt footer',
                    hintText: 'Thank you for your purchase',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _SettingsCard(
              title: 'Receipt printer',
              subtitle: 'Bluetooth thermal printer, 58mm or 80mm',
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _autoPrint,
                  onChanged: (value) => setState(() => _autoPrint = value),
                  title: const Text('Auto-print after each sale'),
                  subtitle: const Text(
                    'Sends the receipt to the selected printer right away',
                  ),
                ),
                const Divider(height: 20),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: scheme.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Icon(Icons.print_outlined, color: scheme.primary),
                  ),
                  title: Text(_printerName ?? 'No printer selected'),
                  subtitle: Text(
                    _printerMac ?? 'Pair a printer in your device settings',
                  ),
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: _loadingPrinters ? null : _choosePrinter,
                      icon: _loadingPrinters
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.bluetooth_searching, size: 18),
                      label: const Text('Choose printer'),
                    ),
                    if (_printerMac != null)
                      TextButton(
                        onPressed: () => setState(() {
                          _printerName = null;
                          _printerMac = null;
                        }),
                        child: const Text('Forget'),
                      ),
                    if (_printerMac != null)
                      TextButton(
                        onPressed: () => _testPrint(store),
                        child: const Text('Test print'),
                      ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 28),
            FilledButton.icon(
              onPressed: _saving ? null : _save,
              icon: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.check),
              label: const Text('Save settings'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _choosePrinter() async {
    setState(() => _loadingPrinters = true);
    try {
      final devices = await ThermalPrinter.pairedDevices();
      if (!mounted) return;
      if (devices.isEmpty) {
        showAppSnack(
          context,
          'No paired printers found. Pair one in your device Bluetooth settings first.',
          error: true,
        );
        return;
      }
      final selected = await showDialog<PrinterDevice>(
        context: context,
        builder: (context) {
          return SimpleDialog(
            title: const Text('Paired printers'),
            children: [
              for (final device in devices)
                SimpleDialogOption(
                  onPressed: () => Navigator.of(context).pop(device),
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.print_outlined),
                    title: Text(device.name),
                    subtitle: Text(device.macAddress),
                  ),
                ),
            ],
          );
        },
      );
      if (selected == null) return;
      setState(() {
        _printerName = selected.name;
        _printerMac = selected.macAddress;
      });
      if (mounted) {
        showAppSnack(context, '${selected.name} selected. Save to keep it.');
      }
    } on Exception catch (error) {
      if (mounted) {
        showAppSnack(context, 'Could not read printers: $error', error: true);
      }
    } finally {
      if (mounted) setState(() => _loadingPrinters = false);
    }
  }

  Future<void> _testPrint(AppStore store) async {
    final mac = _printerMac;
    if (mac == null) return;
    final sales = store.sales;
    if (sales.isEmpty) {
      showAppSnack(
        context,
        'Complete a sale first, then print it as a test receipt.',
        error: true,
      );
      return;
    }
    try {
      await ReceiptService.printThermalReceipt(
        sale: sales.first,
        settings: store.settings.copyWith(
          printerName: _printerName,
          printerMac: mac,
        ),
        macAddress: mac,
      );
      if (mounted) showAppSnack(context, 'Test receipt sent to the printer');
    } on Exception catch (error) {
      if (mounted) showAppSnack(context, error.toString(), error: true);
    }
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    final store = context.read<AppStore>();
    final tax = double.tryParse(_taxController.text.trim()) ?? 0;

    final settings = store.settings.copyWith(
      storeName: _nameController.text.trim(),
      address: _addressController.text.trim(),
      phone: _phoneController.text.trim(),
      receiptFooter: _footerController.text.trim(),
      currencySymbol: _symbolController.text.trim(),
      taxPercent: tax,
      autoPrint: _autoPrint,
      printerName: _printerName,
      printerMac: _printerMac,
      clearPrinter: _printerMac == null,
    );

    await store.saveSettings(settings);
    if (!mounted) return;
    setState(() => _saving = false);
    showAppSnack(context, 'Settings saved');
  }
}

class _SettingsCard extends StatelessWidget {
  const _SettingsCard({
    required this.title,
    required this.subtitle,
    required this.children,
  });

  final String title;
  final String subtitle;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionHeader(title: title, subtitle: subtitle),
            const SizedBox(height: 16),
            ...children,
          ],
        ),
      ),
    );
  }
}
