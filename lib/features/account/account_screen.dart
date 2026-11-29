import 'package:flutter/material.dart' hide Text;

import '../../widgets/text.dart';

import '../../core/api.dart';
import '../../core/auth.dart';
import '../../core/i18n.dart';
import '../../core/home_order.dart';
import '../../core/format.dart';
import '../../core/models.dart';
import '../../core/repo.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';
import '../../widgets/form_sheet.dart';
import '../auth/auth_widgets.dart';

/// Profile tab and the Settings tile: account, password, server, sign out.
class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key, this.standalone = false});
  final bool standalone; // opened from the Settings tile (has a back button)
  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  Future<void> _editName(User u) async {
    final name = TextEditingController(text: u.fullName);
    final saved = await openForm(
      context,
      FormPage(
        title: 'Your name',
        fields: [TextFieldX(name, 'Full name', required: true, caps: TextCapitalization.words)],
        onSave: () async => AuthController.instance.updateUser(await Repo.updateMe(name.text.trim())),
      ),
    );
    if (saved && mounted) setState(() {});
  }

  Future<void> _changePassword() async {
    final current = TextEditingController();
    final next = TextEditingController();
    final confirmCtrl = TextEditingController();
    var message = '';
    final saved = await openForm(
      context,
      FormPage(
        title: 'Change password',
        saveLabel: 'Change password',
        fields: [
          Text('Changing your password signs you out on all devices.', style: TextStyle(color: AppColors.muted)),
          const FieldLabel('Current password'),
          PasswordField(controller: current, validator: (v) => v == null || v.isEmpty ? 'Required' : null, hint: ''),
          const FieldLabel('New password'),
          PasswordField(
            controller: next,
            hint: '',
            validator: (v) {
              if (v == null || v.length < 8) return 'At least 8 characters';
              if (!RegExp(r'[A-Za-z]').hasMatch(v) || !RegExp(r'\d').hasMatch(v)) return 'Use a letter and a number';
              return null;
            },
          ),
          const FieldLabel('Confirm new password'),
          PasswordField(controller: confirmCtrl, hint: '', validator: (v) => v == next.text ? null : 'Passwords do not match'),
        ],
        onSave: () async => message = await Repo.changePassword(current.text, next.text),
      ),
    );
    if (saved) await AuthController.instance.endSession(message);
  }

  Future<void> _logout() async {
    if (!await confirm(context, title: 'Sign out?', confirmLabel: 'Sign out')) return;
    await AuthController.instance.logout();
  }

  @override
  Widget build(BuildContext context) {
    final u = AuthController.instance.user!;
    return Scaffold(
      appBar: AppBar(title: Text(widget.standalone ? 'Settings' : 'Profile'), automaticallyImplyLeading: widget.standalone),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 110), children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(children: [
              CircleAvatar(
                radius: 30,
                backgroundColor: AppColors.primary.withValues(alpha: 0.12),
                child: Text(u.fullName.isEmpty ? '?' : u.fullName[0].toUpperCase(),
                    style: const TextStyle(fontSize: 24, color: AppColors.primary, fontWeight: FontWeight.w700)),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(u.fullName, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700)),
                  Text(u.email, style: TextStyle(color: AppColors.muted)),
                  const SizedBox(height: 6),
                  Pill(roleLabels[u.role]!, color: AppColors.primary),
                ]),
              ),
            ]),
          ),
        ),
        const SizedBox(height: 16),
        Card(
          child: Column(children: [
            ListTile(
              leading: const Icon(Icons.badge_outlined),
              title: const Text('Your name'),
              subtitle: Text(u.fullName),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _editName(u),
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.lock_outline),
              title: const Text('Change password'),
              trailing: const Icon(Icons.chevron_right),
              onTap: _changePassword,
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.history),
              title: const Text('Last sign in'),
              subtitle: Text(formatDateTime(u.lastLoginAt)),
            ),
          ]),
        ),
        const SizedBox(height: 16),
        // ---- Language, appearance and Home tiles: remembered on this device
        SectionCard(
          title: 'Language',
          child: SegmentedButton<AppLang>(
            showSelectedIcon: false,
            segments: [for (final l in AppLang.values) ButtonSegment(value: l, label: Text(l.label))],
            selected: {I18n.instance.lang},
            onSelectionChanged: (v) => I18n.instance.setLang(v.first),
          ),
        ),
        const SizedBox(height: 16),
        SectionCard(
          title: 'Appearance',
          child: SegmentedButton<AppTheme>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: AppTheme.light, icon: Icon(Icons.light_mode_outlined), label: Text('Light')),
              ButtonSegment(value: AppTheme.dark, icon: Icon(Icons.dark_mode_outlined), label: Text('Dark')),
              ButtonSegment(value: AppTheme.modern, icon: Icon(Icons.auto_awesome_outlined), label: Text('Modern')),
            ],
            selected: {ThemeController.instance.theme},
            onSelectionChanged: (v) => ThemeController.instance.setTheme(v.first),
          ),
        ),
        const SizedBox(height: 16),
        SectionCard(
          title: 'Home screen',
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text('Touch and hold a tile on the home screen, then drag it to a new place.',
                style: TextStyle(color: AppColors.muted)),
            const SizedBox(height: 12),
            ListenableBuilder(
              listenable: HomeOrder.instance,
              builder: (context, _) => OutlinedButton.icon(
                onPressed: HomeOrder.instance.customized
                    ? () async {
                        await HomeOrder.instance.reset();
                        if (context.mounted) showOk(context, 'Tile order reset');
                      }
                    : null,
                icon: const Icon(Icons.restart_alt),
                label: const Text('Reset tile order'),
              ),
            ),
          ]),
        ),
        const SizedBox(height: 16),
        Card(
          child: Column(children: [
            ListTile(
              leading: const Icon(Icons.dns_outlined),
              title: const Text('Server'),
              subtitle: Text(Api.instance.serverUrl),
            ),
            const Divider(),
            const ListTile(leading: Icon(Icons.info_outline), title: Text('Nexinx ePaper'), subtitle: Text('Version 1.0.0')),
          ]),
        ),
        const SizedBox(height: 20),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(foregroundColor: AppColors.danger, minimumSize: const Size.fromHeight(50)),
          onPressed: _logout,
          icon: const Icon(Icons.logout),
          label: const Text('Sign out'),
        ),
      ]),
    );
  }
}
