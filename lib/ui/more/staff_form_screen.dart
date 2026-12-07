import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:multipos/app/routes.dart';
import 'package:multipos/core/data/app_store.dart';
import 'package:multipos/core/models/staff_member.dart';
import 'package:multipos/core/utils/validators.dart';
import 'package:multipos/ui/widgets/app_page.dart';
import 'package:multipos/ui/widgets/empty_state.dart';
import 'package:multipos/ui/widgets/feedback.dart';
import 'package:multipos/ui/widgets/section_header.dart';
import 'package:provider/provider.dart';

class StaffFormScreen extends StatefulWidget {
  const StaffFormScreen({super.key, this.staffId});

  final String? staffId;

  @override
  State<StaffFormScreen> createState() => _StaffFormScreenState();
}

class _StaffFormScreenState extends State<StaffFormScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();

  StaffMember? _existing;
  String _role = staffRoles.first;
  bool _isActive = true;
  bool _saving = false;

  bool get _isEditing => widget.staffId != null;

  @override
  void initState() {
    super.initState();
    final store = context.read<AppStore>();
    final existing = _isEditing ? store.staffById(widget.staffId!) : null;
    _existing = existing;
    if (existing != null) {
      _nameController.text = existing.name;
      _emailController.text = existing.email;
      _phoneController.text = existing.phone;
      _role = existing.role;
      _isActive = existing.isActive;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isEditing && _existing == null) {
      return AppPage(
        title: 'Staff member',
        child: EmptyState(
          icon: Icons.person_off_outlined,
          title: 'Staff member not found',
          message: 'This person may have been removed.',
          action: FilledButton(
            onPressed: () => context.go(Routes.staff),
            child: const Text('Back to staff'),
          ),
        ),
      );
    }

    final roles = <String>{
      ...staffRoles,
      if (_role.isNotEmpty) _role,
    }.toList();

    return AppPage(
      title: _isEditing ? 'Edit staff member' : 'Add staff member',
      subtitle: _isEditing
          ? 'Update role and contact details'
          : 'Create a profile for a cashier or manager',
      actions: [
        if (_isEditing)
          IconButton(
            tooltip: 'Delete staff member',
            onPressed: _saving ? null : _delete,
            icon: const Icon(Icons.delete_outline),
          ),
      ],
      child: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.only(bottom: 40),
          children: [
            TextFormField(
              controller: _nameController,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Full name',
                hintText: 'e.g. Aina Rahman',
              ),
              validator: (value) =>
                  validateRequired(value, message: 'Enter a name'),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: _role,
              decoration: const InputDecoration(labelText: 'Role'),
              items: [
                for (final role in roles)
                  DropdownMenuItem(value: role, child: Text(role)),
              ],
              onChanged: (value) {
                if (value != null) setState(() => _role = value);
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'Email (optional)',
                hintText: 'name@example.com',
              ),
              validator: validateEmail,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Phone (optional)',
                hintText: '012 345 6789',
              ),
              validator: validatePhone,
            ),
            const SizedBox(height: 24),
            SectionHeader(
              title: 'Availability',
              subtitle: 'Inactive staff are hidden from the register',
            ),
            const SizedBox(height: 10),
            Card(
              child: SwitchListTile(
                value: _isActive,
                onChanged: (value) => setState(() => _isActive = value),
                title: const Text('Active on the register'),
                subtitle: Text(
                  _isActive
                      ? 'Can be selected as the cashier for a sale'
                      : 'Will not appear in the cashier list',
                ),
              ),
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
              label: Text(_isEditing ? 'Save changes' : 'Add staff member'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    final store = context.read<AppStore>();
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final phone = _phoneController.text.trim();

    try {
      if (_existing == null) {
        await store.addStaff(
          name: name,
          role: _role,
          email: email,
          phone: phone,
          isActive: _isActive,
        );
      } else {
        await store.updateStaff(
          _existing!.copyWith(
            name: name,
            role: _role,
            email: email,
            phone: phone,
            isActive: _isActive,
          ),
        );
      }
      if (!mounted) return;
      showAppSnack(
        context,
        _isEditing ? 'Staff member updated' : 'Staff member added',
      );
      _close();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete() async {
    final member = _existing;
    if (member == null) return;
    final confirmed = await confirmAction(
      context,
      title: 'Delete staff member?',
      message:
          '"${member.name}" will be removed. Past sales keep their cashier name.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!confirmed || !mounted) return;

    final store = context.read<AppStore>();
    await store.deleteStaff(member.id);
    if (!mounted) return;
    showAppSnack(context, 'Staff member deleted');
    _close();
  }

  void _close() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.staff);
    }
  }
}
