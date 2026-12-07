import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:multipos/app/routes.dart';
import 'package:multipos/core/data/app_store.dart';
import 'package:multipos/core/models/product.dart';
import 'package:multipos/core/utils/validators.dart';
import 'package:multipos/ui/widgets/app_page.dart';
import 'package:multipos/ui/widgets/empty_state.dart';
import 'package:multipos/ui/widgets/feedback.dart';
import 'package:multipos/ui/widgets/section_header.dart';
import 'package:provider/provider.dart';

const _colorNames = [
  'Teal',
  'Ocean',
  'Blue',
  'Violet',
  'Rose',
  'Orange',
  'Amber',
  'Lime',
];

class ProductFormScreen extends StatefulWidget {
  const ProductFormScreen({super.key, this.productId});

  final String? productId;

  @override
  State<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends State<ProductFormScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final ImagePicker _picker = ImagePicker();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _priceController = TextEditingController();

  Product? _existing;
  String _category = productCategories.first;
  int _colorValue = productColorValues.first;
  String? _imageBase64;
  bool _saving = false;

  bool get _isEditing => widget.productId != null;

  @override
  void initState() {
    super.initState();
    final store = context.read<AppStore>();
    final existing = _isEditing
        ? store.productById(widget.productId!)
        : null;
    _existing = existing;
    if (existing != null) {
      _nameController.text = existing.name;
      _priceController.text = existing.price.toStringAsFixed(2);
      _category = existing.category;
      _colorValue = existing.colorValue;
      _imageBase64 = existing.imageBase64;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final symbol = store.settings.currencySymbol;

    if (_isEditing && _existing == null) {
      return AppPage(
        title: 'Product',
        child: EmptyState(
          icon: Icons.inventory_2_outlined,
          title: 'Product not found',
          message: 'This product may have been deleted.',
          action: FilledButton(
            onPressed: () => context.go(Routes.products),
            child: const Text('Back to products'),
          ),
        ),
      );
    }

    final categories = <String>{
      ...productCategories,
      if (_category.isNotEmpty) _category,
    }.toList();

    return AppPage(
      title: _isEditing ? 'Edit product' : 'New product',
      subtitle: _isEditing
          ? 'Changes apply to future sales'
          : 'Add an item to your catalogue',
      actions: [
        if (_isEditing)
          IconButton(
            tooltip: 'Delete product',
            onPressed: _saving ? null : _delete,
            icon: const Icon(Icons.delete_outline),
          ),
      ],
      child: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.only(bottom: 40),
          children: [
            _ImageCard(
              imageBase64: _imageBase64,
              onPick: _saving ? null : _pickImage,
              onRemove: _saving || _imageBase64 == null
                  ? null
                  : () => setState(() => _imageBase64 = null),
            ),
            const SizedBox(height: 20),
            TextFormField(
              controller: _nameController,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Product name',
                hintText: 'e.g. Iced Latte',
              ),
              validator: (value) =>
                  validateRequired(value, message: 'Enter a product name'),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _priceController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
              ],
              decoration: InputDecoration(
                labelText: 'Price',
                prefixText: '$symbol ',
              ),
              validator: validatePrice,
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: _category,
              decoration: const InputDecoration(labelText: 'Category'),
              items: [
                for (final category in categories)
                  DropdownMenuItem(
                    value: category,
                    child: Text(category),
                  ),
              ],
              onChanged: (value) {
                if (value != null) setState(() => _category = value);
              },
            ),
            const SizedBox(height: 24),
            SectionHeader(
              title: 'Tile colour',
              subtitle: 'Used when a product has no photo',
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (var index = 0; index < productColorValues.length; index++)
                  _ColorSwatch(
                    color: Color(productColorValues[index]),
                    label: _colorNames[index % _colorNames.length],
                    selected: _colorValue == productColorValues[index],
                    onTap: () => setState(
                      () => _colorValue = productColorValues[index],
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 32),
            FilledButton.icon(
              onPressed: _saving ? null : _save,
              icon: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.check),
              label: Text(_isEditing ? 'Save changes' : 'Add product'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickImage() async {
    try {
      final file = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1200,
        imageQuality: 82,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      setState(() => _imageBase64 = base64Encode(bytes));
    } on Exception catch (error) {
      if (mounted) {
        showAppSnack(context, 'Could not load image: $error', error: true);
      }
    }
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    final store = context.read<AppStore>();
    final price = double.parse(_priceController.text.trim());
    final name = _nameController.text.trim();

    try {
      if (_existing == null) {
        await store.addProduct(
          name: name,
          price: price,
          category: _category,
          colorValue: _colorValue,
          imageBase64: _imageBase64,
        );
      } else {
        await store.updateProduct(
          _existing!.copyWith(
            name: name,
            price: price,
            category: _category,
            colorValue: _colorValue,
            imageBase64: _imageBase64,
            clearImage: _imageBase64 == null,
          ),
        );
      }
      if (!mounted) return;
      showAppSnack(context, _isEditing ? 'Product updated' : 'Product added');
      _close();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete() async {
    final product = _existing;
    if (product == null) return;
    final confirmed = await confirmAction(
      context,
      title: 'Delete product?',
      message:
          '"${product.name}" will be removed from the catalogue. Past sales keep their records.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!confirmed || !mounted) return;

    final store = context.read<AppStore>();
    await store.deleteProduct(product.id);
    if (!mounted) return;
    showAppSnack(context, 'Product deleted');
    _close();
  }

  void _close() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.products);
    }
  }
}

class _ImageCard extends StatelessWidget {
  const _ImageCard({
    required this.imageBase64,
    required this.onPick,
    required this.onRemove,
  });

  final String? imageBase64;
  final VoidCallback? onPick;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    Uint8List? bytes;
    if (imageBase64 != null) {
      try {
        bytes = base64Decode(imageBase64!);
      } on FormatException {
        bytes = null;
      }
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: SizedBox(
                width: 76,
                height: 76,
                child: bytes == null
                    ? ColoredBox(
                        color: scheme.surfaceContainerHigh,
                        child: Icon(
                          Icons.image_outlined,
                          color: scheme.onSurfaceVariant,
                        ),
                      )
                    : Image.memory(bytes, fit: BoxFit.cover),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Product photo', style: theme.textTheme.titleSmall),
                  const SizedBox(height: 2),
                  Text(
                    'Optional. A square photo looks best.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      OutlinedButton.icon(
                        onPressed: onPick,
                        icon: const Icon(Icons.photo_library_outlined, size: 18),
                        label: Text(bytes == null ? 'Choose' : 'Replace'),
                      ),
                      if (bytes != null)
                        TextButton(
                          onPressed: onRemove,
                          child: const Text('Remove'),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ColorSwatch extends StatelessWidget {
  const _ColorSwatch({
    required this.color,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final Color color;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Tooltip(
      message: label,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(
              color: selected ? scheme.onSurface : Colors.transparent,
              width: 3,
            ),
          ),
          child: selected
              ? const Icon(Icons.check, color: Colors.white, size: 20)
              : null,
        ),
      ),
    );
  }
}
