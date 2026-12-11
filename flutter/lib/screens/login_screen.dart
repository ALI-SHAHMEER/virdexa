import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../theme.dart';
import '../l10n.dart';
import '../main.dart';
import 'main_shell.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool _isRegister = false;

  // Login fields
  final _emailCtrl  = TextEditingController();
  final _passCtrl   = TextEditingController();
  final _passFocus  = FocusNode();

  // Register fields
  final _nameCtrl         = TextEditingController();
  final _regEmailCtrl     = TextEditingController();
  final _regPassCtrl      = TextEditingController();
  final _confirmPassCtrl  = TextEditingController();
  final _regEmailFocus    = FocusNode();
  final _regPassFocus     = FocusNode();
  final _confirmPassFocus = FocusNode();

  bool   _loading = false;
  String? _error;
  bool   _passVisible = false;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _passFocus.dispose();
    _nameCtrl.dispose();
    _regEmailCtrl.dispose();
    _regPassCtrl.dispose();
    _confirmPassCtrl.dispose();
    _regEmailFocus.dispose();
    _regPassFocus.dispose();
    _confirmPassFocus.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    final email = _emailCtrl.text.trim();
    final pass  = _passCtrl.text;
    if (email.isEmpty || pass.isEmpty) {
      setState(() => _error = 'Please enter your email and password');
      return;
    }
    if (mounted) setState(() { _loading = true; _error = null; });
    try {
      await ApiService.login(email, pass);
      if (mounted) Navigator.pushReplacement(
        context, MaterialPageRoute(builder: (_) => const MainShell()));
    } catch (e) {
      if (mounted) setState(() => _error = e.toString().replaceAll('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _register() async {
    final name  = _nameCtrl.text.trim();
    final email = _regEmailCtrl.text.trim();
    final pass  = _regPassCtrl.text;
    final conf  = _confirmPassCtrl.text;

    if (name.isEmpty || email.isEmpty || pass.isEmpty) {
      setState(() => _error = 'Please fill in all fields');
      return;
    }
    if (pass != conf) {
      setState(() => _error = 'Passwords do not match');
      return;
    }
    if (pass.length < 8) {
      setState(() => _error = 'Password must be at least 8 characters');
      return;
    }

    if (mounted) setState(() { _loading = true; _error = null; });
    try {
      await ApiService.register(name, email, pass);
      // Auto-login after successful registration
      await ApiService.login(email, pass);
      if (mounted) Navigator.pushReplacement(
        context, MaterialPageRoute(builder: (_) => const MainShell()));
    } catch (e) {
      if (mounted) setState(() => _error = e.toString().replaceAll('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _toggleMode() {
    setState(() {
      _isRegister = !_isRegister;
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF1B4332), Color(0xFF2D6A4F), Color(0xFF52B788)],
          ),
        ),
        child: Stack(
          children: [
            // Language toggle
            Positioned(
              top: 40,
              right: 20,
              child: ValueListenableBuilder<String>(
                valueListenable: langNotifier,
                builder: (ctx, lang, _) => TextButton(
                  onPressed: () =>
                      langNotifier.value = lang == 'en' ? 'ur' : 'en',
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      lang == 'en' ? 'اردو' : 'EN',
                      style: TextStyle(
                          color: Colors.white, fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ),
            ),

            Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    child: _isRegister
                        ? _buildCard(_buildRegisterForm(), key: const ValueKey('reg'))
                        : _buildCard(_buildLoginForm(), key: const ValueKey('login')),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCard(Widget content, {required Key key}) {
    return Container(
      key: key,
      decoration: BoxDecoration(
        color: context.appCardBg,
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [
          BoxShadow(color: Colors.black26, blurRadius: 24, offset: Offset(0, 8)),
        ],
      ),
      padding: const EdgeInsets.all(36),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Logo
          Container(
            width: 72, height: 72,
            decoration: BoxDecoration(
              color: AppTheme.primary,
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Icon(Icons.grass, color: Colors.white, size: 40),
          ),
          const SizedBox(height: 16),
          Text('Virdexa',
              style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.primary)),
          const SizedBox(height: 4),
          Text(tr('app_tagline'),
              style: TextStyle(color: context.appTextSecondary, fontSize: 13)),
          const SizedBox(height: 28),
          content,
        ],
      ),
    );
  }

  Widget _buildLoginForm() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        TextField(
          controller: _emailCtrl,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          onSubmitted: (_) => _passFocus.requestFocus(),
          decoration: InputDecoration(
            labelText: tr('email'),
            prefixIcon: const Icon(Icons.email_outlined),
          ),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _passCtrl,
          focusNode: _passFocus,
          obscureText: !_passVisible,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _login(),
          decoration: InputDecoration(
            labelText: tr('password'),
            prefixIcon: const Icon(Icons.lock_outlined),
            suffixIcon: IconButton(
              icon: Icon(_passVisible ? Icons.visibility_off : Icons.visibility,
                  size: 20, color: context.appTextSecondary),
              onPressed: () => setState(() => _passVisible = !_passVisible),
            ),
          ),
        ),
        _buildError(),
        const SizedBox(height: 24),
        _loading
            ? const CircularProgressIndicator(color: AppTheme.primary)
            : SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _login,
                  child: Text(tr('login')),
                ),
              ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('${tr('no_account')} ',
                style: TextStyle(
                    fontSize: 13, color: context.appTextSecondary)),
            TextButton(
              onPressed: _toggleMode,
              style: TextButton.styleFrom(
                foregroundColor: AppTheme.primary,
                padding: const EdgeInsets.symmetric(horizontal: 4),
                minimumSize: const Size(44, 36),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(tr('register'),
                  style: TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w600)),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildRegisterForm() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        TextField(
          controller: _nameCtrl,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.next,
          onSubmitted: (_) => _regEmailFocus.requestFocus(),
          decoration: InputDecoration(
            labelText: tr('full_name'),
            prefixIcon: const Icon(Icons.person_outlined),
          ),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _regEmailCtrl,
          focusNode: _regEmailFocus,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          onSubmitted: (_) => _regPassFocus.requestFocus(),
          decoration: InputDecoration(
            labelText: tr('email'),
            prefixIcon: const Icon(Icons.email_outlined),
          ),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _regPassCtrl,
          focusNode: _regPassFocus,
          obscureText: !_passVisible,
          textInputAction: TextInputAction.next,
          onSubmitted: (_) => _confirmPassFocus.requestFocus(),
          decoration: InputDecoration(
            labelText: tr('password'),
            hintText: tr('min_8_chars'),
            prefixIcon: const Icon(Icons.lock_outlined),
            suffixIcon: IconButton(
              icon: Icon(_passVisible ? Icons.visibility_off : Icons.visibility,
                  size: 20, color: context.appTextSecondary),
              onPressed: () => setState(() => _passVisible = !_passVisible),
            ),
          ),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _confirmPassCtrl,
          focusNode: _confirmPassFocus,
          obscureText: !_passVisible,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _register(),
          decoration: InputDecoration(
            labelText: tr('confirm_password'),
            prefixIcon: const Icon(Icons.lock_outlined),
          ),
        ),
        _buildError(),
        const SizedBox(height: 24),
        _loading
            ? const CircularProgressIndicator(color: AppTheme.primary)
            : SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _register,
                  child: Text(tr('create_account')),
                ),
              ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('${tr('have_account')} ',
                style: TextStyle(
                    fontSize: 13, color: context.appTextSecondary)),
            TextButton(
              onPressed: _toggleMode,
              style: TextButton.styleFrom(
                foregroundColor: AppTheme.primary,
                padding: const EdgeInsets.symmetric(horizontal: 4),
                minimumSize: const Size(44, 36),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(tr('sign_in'),
                  style: TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w600)),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildError() {
    if (_error == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: AppTheme.danger.withOpacity(0.1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            const Icon(Icons.error_outline, color: AppTheme.danger, size: 16),
            const SizedBox(width: 8),
            Expanded(
              child: Text(_error!,
                  style: TextStyle(color: AppTheme.danger, fontSize: 13)),
            ),
          ],
        ),
      ),
    );
  }
}
