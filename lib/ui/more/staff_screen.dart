import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:multipos/app/routes.dart';
import 'package:multipos/core/data/app_store.dart';
import 'package:multipos/core/models/staff_member.dart';
import 'package:multipos/core/utils/formatters.dart';
import 'package:multipos/ui/widgets/app_page.dart';
import 'package:multipos/ui/widgets/empty_state.dart';
import 'package:multipos/ui/widgets/feedback.dart';
import 'package:multipos/ui/widgets/tag.dart';
import 'package:provider/provider.dart';

class StaffScreen extends StatelessWidget {
  const StaffScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final staff = store.staff;

    return AppPage(
      title: 'Staff & access',
      subtitle:
          '${staff.length} people · ${store.activeStaff.length} active on the register',
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.go(Routes.staffNew),
        icon: const Icon(Icons.person_add_alt_1),
        label: const Text('Add staff'),
      ),
      child: staff.isEmpty
          ? EmptyState(
              icon: Icons.groups_outlined,
              title: 'No staff yet',
              message:
                  'Add cashiers and managers so every sale is linked to a name.',
              action: FilledButton.icon(
                onPressed: () => context.go(Routes.staffNew),
                icon: const Icon(Icons.person_add_alt_1),
                label: const Text('Add staff'),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(0, 8, 0, 96),
              itemCount: staff.length,
              separatorBuilder: (context, index) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final member = staff[index];
                return _StaffCard(
                  member: member,
                  onTap: () => context.go(Routes.staffMember(member.id)),
                  onToggle: (value) => _toggle(context, store, member, value),
                );
              },
            ),
    );
  }

  Future<void> _toggle(
    BuildContext context,
    AppStore store,
    StaffMember member,
    bool value,
  ) async {
    await store.updateStaff(member.copyWith(isActive: value));
    if (context.mounted) {
      showAppSnack(
        context,
        value
            ? '${member.name} can now take orders'
            : '${member.name} was deactivated',
      );
    }
  }
}

class _StaffCard extends StatelessWidget {
  const _StaffCard({
    required this.member,
    required this.onTap,
    required this.onToggle,
  });

  final StaffMember member;
  final VoidCallback onTap;
  final ValueChanged<bool> onToggle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 10, 14),
          child: Row(
            children: [
              CircleAvatar(
                radius: 23,
                backgroundColor: scheme.primaryContainer,
                child: Text(
                  initialsOf(member.name),
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: scheme.onPrimaryContainer,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            member.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Tag(label: member.role),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      member.email.isEmpty && member.phone.isEmpty
                          ? 'No contact details'
                          : [member.email, member.phone]
                                .where((value) => value.isNotEmpty)
                                .join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    if (!member.isActive)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          'Inactive',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: scheme.error,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Switch(
                value: member.isActive,
                onChanged: onToggle,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
