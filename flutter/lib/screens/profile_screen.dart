import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../theme.dart';
import '../l10n.dart';
import '../widgets/loading_card.dart';
import 'login_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> with LangListenerMixin<ProfileScreen> {
  Map<String, dynamic>? _user;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(tr('sign_out')),
        content: Text(tr('sign_out_confirm')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(tr('cancel'),
                style: TextStyle(color: context.appTextSecondary)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.danger,
                foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(tr('sign_out')),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await ApiService.clearToken();
    if (mounted) {
      Navigator.pushReplacement(
        context, MaterialPageRoute(builder: (_) => const LoginScreen()));
    }
  }

  Future<void> _load() async {
    if (mounted) setState(() { _user = null; _error = null; });
    try {
      final u = await ApiService.getMe();
      if (mounted) setState(() => _user = u);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString().replaceAll('Exception: ', ''));
    }
  }

  void _showEditSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _EditSheet(
        currentName: _user!['name']?.toString() ?? '',
        onSaved: _load,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(tr('profile'),
              style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: context.appTextPrimary)),
          const SizedBox(height: 4),
          Text(tr('account_details'),
              style: TextStyle(fontSize: 13, color: context.appTextSecondary)),
          const SizedBox(height: 20),

          if (_error != null)
            ErrorCard(message: _error!, onRetry: _load)
          else if (_user == null)
            const LoadingCard()
          else
            _buildProfile(_user!),

          const SizedBox(height: 8),

          // Logout is always reachable, even when profile data fails to load
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _logout,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppTheme.danger,
                side: const BorderSide(color: AppTheme.danger),
                minimumSize: const Size(double.infinity, 50),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              icon: const Icon(Icons.logout),
              label: Text(tr('sign_out')),
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Widget _buildProfile(Map<String, dynamic> u) {
    final name      = u['name']?.toString() ?? '—';
    final email     = u['email']?.toString() ?? '—';
    final role      = u['role']?.toString() ?? '—';
    final isActive  = u['is_active'] == true;
    final createdAt = (u['created_at']?.toString() ?? '').split('T').first;
    final initials  = name.trim().isNotEmpty
        ? name.trim().split(' ').where((w) => w.isNotEmpty).map((w) => w[0]).take(2).join().toUpperCase()
        : '?';

    return Column(
      children: [
        // Avatar card
        Container(
          width: double.infinity,
          decoration: context.appCardDeco,
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  color: AppTheme.primary,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(initials,
                      style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: Colors.white)),
                ),
              ),
              const SizedBox(height: 14),
              Text(name,
                  style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: context.appTextPrimary)),
              const SizedBox(height: 4),
              Text(email,
                  style: TextStyle(
                      fontSize: 14, color: context.appTextSecondary)),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _RoleBadge(role: role),
                  const SizedBox(width: 8),
                  _StatusBadge(active: isActive),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Details card
        Container(
          decoration: context.appCardDeco,
          child: Column(
            children: [
              _DetailRow(
                icon: Icons.person_outlined,
                label: tr('full_name'),
                value: name,
              ),
              const Divider(height: 1, indent: 56),
              _DetailRow(
                icon: Icons.email_outlined,
                label: tr('email'),
                value: email,
              ),
              const Divider(height: 1, indent: 56),
              _DetailRow(
                icon: Icons.badge_outlined,
                label: tr('role'),
                value: role.isNotEmpty ? role[0].toUpperCase() + role.substring(1) : role,
              ),
              const Divider(height: 1, indent: 56),
              _DetailRow(
                icon: Icons.calendar_today_outlined,
                label: tr('member_since'),
                value: createdAt,
              ),
              const Divider(height: 1, indent: 56),
              _DetailRow(
                icon: Icons.verified_outlined,
                label: tr('account_status'),
                value: isActive ? 'Active' : 'Inactive',
                valueColor: isActive ? AppTheme.success : AppTheme.danger,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Edit profile button
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: _showEditSheet,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primary,
              foregroundColor: Colors.white,
              minimumSize: const Size(double.infinity, 50),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            icon: const Icon(Icons.edit_outlined),
            label: Text(tr('edit_profile')),
          ),
        ),
        const SizedBox(height: 12),

        // App info card
        Container(
          decoration: context.appCardDeco,
          child: Column(
            children: [
              _DetailRow(
                icon: Icons.info_outlined,
                label: 'App Version',
                value: '1.0.0',
              ),
              const Divider(height: 1, indent: 56),
              _DetailRow(
                icon: Icons.school_outlined,
                label: 'Project',
                value: 'SMIU FYP 2025–2026',
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
      ],
    );
  }
}

// ── Edit Sheet ────────────────────────────────────────────────────────────────

class _EditSheet extends StatefulWidget {
  final String currentName;
  final VoidCallback onSaved;

  const _EditSheet({required this.currentName, required this.onSaved});

  @override
  State<_EditSheet> createState() => _EditSheetState();
}

class _EditSheetState extends State<_EditSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  final _curPassCtrl = TextEditingController();
  final _newPassCtrl = TextEditingController();
  final _confirmPassCtrl = TextEditingController();

  bool _showCurPass = false;
  bool _showNewPass = false;
  bool _showConfirmPass = false;
  bool _saving = false;
  String? _saveError;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.currentName);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _curPassCtrl.dispose();
    _newPassCtrl.dispose();
    _confirmPassCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final newName = _nameCtrl.text.trim();
    final curPass = _curPassCtrl.text;
    final newPass = _newPassCtrl.text;

    final nameChanged = newName.isNotEmpty && newName != widget.currentName;
    final passChanged = newPass.isNotEmpty;

    if (!nameChanged && !passChanged) {
      Navigator.pop(context);
      return;
    }

    setState(() { _saving = true; _saveError = null; });
    try {
      await ApiService.updateMe(
        name: nameChanged ? newName : null,
        currentPassword: passChanged ? curPass : null,
        newPassword: passChanged ? newPass : null,
      );
      if (mounted) {
        Navigator.pop(context);
        widget.onSaved();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(tr('profile_updated'))),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _saving = false;
          _saveError = e.toString().replaceAll('Exception: ', '');
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    return Container(
      decoration: BoxDecoration(
        color: context.appCardBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + bottom),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Handle bar
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: context.appTrackBg,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),

              Text('Edit Profile',
                  style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: context.appTextPrimary)),
              const SizedBox(height: 20),

              // Name field
              Text('Full Name',
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: context.appTextSecondary)),
              const SizedBox(height: 6),
              TextFormField(
                controller: _nameCtrl,
                decoration: _inputDeco(Icons.person_outlined, 'Your name'),
                validator: (v) {
                  if (v != null && v.trim().isEmpty) return 'Name cannot be blank';
                  return null;
                },
              ),
              const SizedBox(height: 20),

              // Password section header
              Row(children: [
                const Expanded(child: Divider()),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Text('Change Password',
                      style: TextStyle(fontSize: 12, color: context.appTextSecondary)),
                ),
                const Expanded(child: Divider()),
              ]),
              const SizedBox(height: 12),

              // Current password
              Text('Current Password',
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: context.appTextSecondary)),
              const SizedBox(height: 6),
              TextFormField(
                controller: _curPassCtrl,
                obscureText: !_showCurPass,
                decoration: _inputDeco(Icons.lock_outline, 'Required to change password',
                    suffix: IconButton(
                      icon: Icon(_showCurPass ? Icons.visibility_off : Icons.visibility,
                          size: 20, color: context.appTextSecondary),
                      onPressed: () => setState(() => _showCurPass = !_showCurPass),
                    )),
                validator: (v) {
                  if (_newPassCtrl.text.isNotEmpty && (v == null || v.isEmpty)) {
                    return 'Required when changing password';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),

              // New password
              Text('New Password',
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: context.appTextSecondary)),
              const SizedBox(height: 6),
              TextFormField(
                controller: _newPassCtrl,
                obscureText: !_showNewPass,
                decoration: _inputDeco(Icons.lock_outline, 'At least 8 characters',
                    suffix: IconButton(
                      icon: Icon(_showNewPass ? Icons.visibility_off : Icons.visibility,
                          size: 20, color: context.appTextSecondary),
                      onPressed: () => setState(() => _showNewPass = !_showNewPass),
                    )),
                validator: (v) {
                  if (v != null && v.isNotEmpty && v.length < 8) {
                    return 'Minimum 8 characters';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),

              // Confirm new password
              Text('Confirm New Password',
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: context.appTextSecondary)),
              const SizedBox(height: 6),
              TextFormField(
                controller: _confirmPassCtrl,
                obscureText: !_showConfirmPass,
                decoration: _inputDeco(Icons.lock_outline, 'Repeat new password',
                    suffix: IconButton(
                      icon: Icon(_showConfirmPass ? Icons.visibility_off : Icons.visibility,
                          size: 20, color: context.appTextSecondary),
                      onPressed: () => setState(() => _showConfirmPass = !_showConfirmPass),
                    )),
                validator: (v) {
                  if (_newPassCtrl.text.isNotEmpty && v != _newPassCtrl.text) {
                    return 'Passwords do not match';
                  }
                  return null;
                },
              ),

              if (_saveError != null) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.danger.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppTheme.danger.withOpacity(0.3)),
                  ),
                  child: Row(children: [
                    const Icon(Icons.error_outline,
                        color: AppTheme.danger, size: 16),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(_saveError!,
                          style: TextStyle(
                              fontSize: 13, color: AppTheme.danger)),
                    ),
                  ]),
                ),
              ],

              const SizedBox(height: 24),

              Row(children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _saving ? null : () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 48),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    child: Text('Cancel'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _saving ? null : _save,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primary,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(0, 48),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    child: _saving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white))
                        : Text('Save Changes'),
                  ),
                ),
              ]),
            ],
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDeco(IconData icon, String hint, {Widget? suffix}) {
    return InputDecoration(
      prefixIcon: Icon(icon, color: AppTheme.primary, size: 20),
      suffixIcon: suffix,
      hintText: hint,
      hintStyle: TextStyle(color: context.appTextSecondary, fontSize: 13),
      filled: true,
      fillColor: context.appTrackBg,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: AppTheme.primary, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppTheme.danger),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppTheme.danger, width: 1.5),
      ),
    );
  }
}

// ── Reusable widgets ──────────────────────────────────────────────────────────

class _DetailRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;

  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Icon(icon, color: AppTheme.primary, size: 22),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: TextStyle(
                        fontSize: 11, color: context.appTextSecondary)),
                const SizedBox(height: 2),
                Text(value,
                    style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: valueColor ?? context.appTextPrimary)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RoleBadge extends StatelessWidget {
  final String role;
  const _RoleBadge({required this.role});

  @override
  Widget build(BuildContext context) {
    final color = role == 'admin'
        ? const Color(0xFF8B5CF6)
        : role == 'analyst'
            ? AppTheme.accent
            : AppTheme.primary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Text(
        role.isNotEmpty ? role[0].toUpperCase() + role.substring(1) : role,
        style: TextStyle(
            fontSize: 12, fontWeight: FontWeight.w600, color: color),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final bool active;
  const _StatusBadge({required this.active});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: (active ? AppTheme.success : AppTheme.danger).withOpacity(0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
            color: (active ? AppTheme.success : AppTheme.danger).withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            active ? Icons.check_circle_outline : Icons.cancel_outlined,
            size: 12,
            color: active ? AppTheme.success : AppTheme.danger,
          ),
          const SizedBox(width: 4),
          Text(
            active ? 'Active' : 'Inactive',
            style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: active ? AppTheme.success : AppTheme.danger),
          ),
        ],
      ),
    );
  }
}
