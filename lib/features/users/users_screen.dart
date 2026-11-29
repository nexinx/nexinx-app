import 'package:flutter/material.dart' hide Text;

import '../../widgets/text.dart';

import '../../core/auth.dart';
import '../../core/format.dart';
import '../../core/models.dart';
import '../../core/repo.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';
import '../../widgets/form_sheet.dart';
import '../../widgets/paged_list.dart';
import '../../core/i18n.dart';

/// Roles an admin can give; the single super admin is never assignable.
const _assignable = [Role.admin, Role.manager, Role.viewer];
const _roleDescriptions = {
  Role.superadmin: 'Full access, and the only one who can unblock accounts',
  Role.admin: 'Full access, including user management',
  Role.manager: 'Create and edit products, labels, racks and templates',
  Role.viewer: 'Read-only access',
};

class UsersScreen extends StatefulWidget {
  const UsersScreen({super.key});
  @override
  State<UsersScreen> createState() => _UsersScreenState();
}

class _UsersScreenState extends State<UsersScreen> {
  final _list = PagedListController();
  String? _state; // null | active | inactive | pending | blocked

  User get _me => AuthController.instance.user!;

  Map<String, dynamic> get _filters => switch (_state) {
        'active' => {'is_active': true},
        'inactive' => {'is_active': false},
        'pending' || 'blocked' => {'state': _state},
        _ => const {},
      };

  Future<void> _edit([User? u]) async {
    final isSelf = u?.id == _me.id;
    final name = TextEditingController(text: u?.fullName);
    final email = TextEditingController(text: u?.email);
    final password = TextEditingController();
    var role = u == null || u.isSuperAdmin ? Role.viewer : u.role;
    var active = u?.isActive ?? true;
    final saved = await openForm(
      context,
      FormPage(
        title: u == null ? 'Add user' : 'Edit user',
        fields: [
          TextFieldX(name, 'Full name', required: true, caps: TextCapitalization.words),
          if (u == null)
            TextFieldX(email, 'Email', required: true, keyboard: TextInputType.emailAddress,
                validator: (v) => v != null && v.contains('@') ? null : 'Enter a valid email address'),
          TextFieldX(
            password,
            u == null ? 'Password' : 'New password (leave blank to keep)',
            required: u == null,
            validator: (v) {
              if ((v == null || v.isEmpty) && u != null) return null;
              if (v == null || v.length < 8) return 'At least 8 characters';
              if (!RegExp(r'[A-Za-z]').hasMatch(v) || !RegExp(r'\d').hasMatch(v)) return 'Use a letter and a number';
              return null;
            },
          ),
          if (!isSelf) ...[
            DropdownButtonFormField<Role>(
              initialValue: role,
              isExpanded: true,
              decoration: InputDecoration(labelText: tx('Role')),
              items: [
                for (final r in _assignable)
                  DropdownMenuItem(value: r, child: Text('${roleLabels[r]} — ${_roleDescriptions[r]}', overflow: TextOverflow.ellipsis)),
              ],
              onChanged: (v) => role = v ?? role,
            ),
            StatefulBuilder(
              builder: (c, set) => Card(
                child: SwitchListTile(
                  title: const Text('Active'),
                  subtitle: const Text('Inactive users cannot sign in.'),
                  value: active,
                  onChanged: (v) => set(() => active = v),
                ),
              ),
            ),
          ],
        ],
        onSave: () async {
          if (u == null) {
            await Repo.users.create({
              'full_name': name.text.trim(),
              'email': email.text.trim(),
              'password': password.text,
              'role': role.name,
              'is_active': active,
            });
          } else {
            await Repo.users.update(u.id, {
              'full_name': name.text.trim(),
              if (password.text.isNotEmpty) 'password': password.text,
              if (!isSelf) 'role': role.name,
              if (!isSelf) 'is_active': active,
            });
          }
        },
      ),
    );
    if (saved && mounted) {
      showOk(context, u == null ? 'User created' : 'User updated');
      _list.reload();
    }
  }

  Future<void> _delete(User u) async {
    if (!await confirm(context,
        title: tx('Remove {name}?', {'name': u.fullName}),
        message: 'Their account is deleted and they are signed out everywhere. Consider deactivating instead.')) {
      return;
    }
    if (!mounted) return;
    if (await runAction(context, () => Repo.users.delete(u.id), success: tx('{name} was removed', {'name': u.fullName}))) _list.reload();
  }

  Future<void> _accountAction(User u, Future<void> Function(String) call, String done) async {
    if (await runAction(context, () => call(u.id), success: done)) _list.reload();
  }

  void _details(User u) {
    final isSelf = u.id == _me.id;
    void close() => Navigator.pop(context);
    showDetailsSheet<void>(context, title: u.fullName, subtitle: u.email, children: [
      Wrap(spacing: 8, children: [_RolePill(u.role), _StatePill(u)]),
      const SizedBox(height: 8),
      DetailRows([
        ('Access', _roleDescriptions[u.role]),
        ('Last sign in', u.lastLoginAt == null ? 'Never' : formatDateTime(u.lastLoginAt)),
        if (u.lockedAt != null) ('Blocked since', formatDateTime(u.lockedAt)),
        ('Joined', formatDateTime(u.createdAt)),
      ]),
      const SizedBox(height: 12),
      if (!u.isApproved)
        FilledButton.icon(
          onPressed: () {
            close();
            _accountAction(u, Repo.approveUser, tx('{name} can now sign in', {'name': u.fullName}));
          },
          icon: const Icon(Icons.how_to_reg),
          label: const Text('Approve'),
        ),
      // Only the super admin may unblock an account.
      if (u.lockedAt != null && _me.isSuperAdmin)
        FilledButton.icon(
          onPressed: () {
            close();
            _accountAction(u, Repo.unblockUser, tx('{name} was unblocked', {'name': u.fullName}));
          },
          icon: const Icon(Icons.lock_open),
          label: const Text('Unblock'),
        ),
      const SizedBox(height: 8),
      Row(children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: () {
              close();
              _edit(u);
            },
            icon: const Icon(Icons.edit_outlined),
            label: const Text('Edit'),
          ),
        ),
        if (!isSelf) ...[
          const SizedBox(width: 8),
          Expanded(
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(foregroundColor: AppColors.danger),
              onPressed: () {
                close();
                _delete(u);
              },
              icon: const Icon(Icons.delete_outline),
              label: const Text('Remove'),
            ),
          ),
        ],
      ]),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Users')),
      floatingActionButton: FloatingActionButton.extended(onPressed: () => _edit(), icon: const Icon(Icons.person_add_alt), label: const Text('Add user')),
      body: PagedList<User>(
        controller: _list,
        filterKey: _state,
        searchHint: 'Search name or email',
        filters: FilterChips(
          options: const {null: 'All', 'pending': 'Pending approval', 'blocked': 'Blocked', 'active': 'Active', 'inactive': 'Inactive'},
          value: _state,
          onChanged: (v) => setState(() => _state = v),
        ),
        emptyIcon: Icons.groups_outlined,
        emptyTitle: 'No users found',
        fetch: (page, search) => Repo.users.list(page: page, search: search, filters: _filters),
        itemBuilder: (c, u) => ListCard(
          leading: CircleAvatar(
            backgroundColor: AppColors.primary.withValues(alpha: 0.12),
            child: Text(_initials(u.fullName), style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700)),
          ),
          title: u.id == _me.id ? tx('{name} (you)', {'name': u.fullName}) : u.fullName,
          subtitle: u.email,
          trailing: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            _RolePill(u.role),
            const SizedBox(height: 4),
            _StatePill(u),
          ]),
          onTap: () => _details(u),
        ),
      ),
    );
  }

  static String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    return (parts.first[0] + (parts.length > 1 ? parts.last[0] : '')).toUpperCase();
  }
}

class _RolePill extends StatelessWidget {
  const _RolePill(this.role);
  final Role role;
  @override
  Widget build(BuildContext context) => Pill(roleLabels[role]!, color: switch (role) {
        Role.superadmin => const Color(0xFF7C3AED),
        Role.admin => AppColors.primary,
        Role.manager => const Color(0xFF0284C7),
        Role.viewer => AppColors.muted,
      });
}

class _StatePill extends StatelessWidget {
  const _StatePill(this.u);
  final User u;
  @override
  Widget build(BuildContext context) {
    if (u.lockedAt != null) return const Pill('Blocked', color: AppColors.danger);
    if (!u.isApproved) return const Pill('Pending approval', color: AppColors.warning);
    return Pill(u.isActive ? 'Active' : 'Inactive', color: u.isActive ? AppColors.success : AppColors.muted);
  }
}
