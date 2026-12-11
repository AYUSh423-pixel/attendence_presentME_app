import 'package:material_ui/material_ui.dart';

import '../services/cloud_sync_service.dart';
import 'terms_privacy_screen.dart' deferred as terms_page;

class AuthScreen extends StatefulWidget {
  const AuthScreen({
    super.key,
    required this.onAuthenticated,
    this.initialSignUp = false,
  });

  final VoidCallback onAuthenticated;
  final bool initialSignUp;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  static const _bg = Color(0xFF0E0F0D);
  static const _cardBg = Color(0xFF1A1B18);
  static const _inputBg = Color(0xFF252622);
  static const _border = Color(0xFF2F312B);
  static const _lime = Color(0xFFE2F14C);
  static const _muted = Color(0xFF8C9088);

  late bool _isSignUp = widget.initialSignUp;
  bool _loading = false;
  bool _rememberMe = true;
  bool _acceptedTerms = false;
  bool _mlConsent = true;
  bool _obscure = true;

  final _firstCtrl = TextEditingController();
  final _lastCtrl = TextEditingController();
  final _univCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();

  @override
  void dispose() {
    _firstCtrl.dispose();
    _lastCtrl.dispose();
    _univCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final email = _emailCtrl.text.trim();
    final pass = _passCtrl.text;
    if (email.isEmpty || pass.length < 8) {
      _showMsg('Enter a valid email and password (min 8 characters).', true);
      return;
    }
    if (_isSignUp && !_acceptedTerms) {
      _showMsg('Please accept the Terms & Privacy Policy to continue.', true);
      return;
    }

    setState(() => _loading = true);
    try {
      if (_isSignUp) {
        final fullName = '${_firstCtrl.text.trim()} ${_lastCtrl.text.trim()}'.trim();
        final signedInNow = await CloudSyncService.instance.signUp(
          email: email,
          password: pass,
          fullName: fullName,
          university: _univCtrl.text.trim(),
          mlTrainingConsent: _mlConsent,
        );
        if (!signedInNow) {
          _showMsg(
            'Account created! Check your email to confirm, then Log In.',
            false,
          );
          if (mounted) setState(() => _isSignUp = false);
          return;
        }
        _showMsg('Account created! Signed in.', false);
      } else {
        await CloudSyncService.instance.signIn(email: email, password: pass);
      }
      if (mounted) widget.onAuthenticated();
    } catch (e) {
      _showMsg('Auth failed: $e', true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _forgotPassword() async {
    final emailCtrl = TextEditingController(text: _emailCtrl.text.trim());
    final otpCtrl = TextEditingController();
    final newPassCtrl = TextEditingController();
    var codeSent = false;
    var busy = false;
    String? dialogErr;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          backgroundColor: _cardBg,
          title: Text(
            codeSent ? 'Verify Code & Reset' : 'Reset Password',
            style: const TextStyle(color: Colors.white),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: emailCtrl,
                enabled: !codeSent,
                style: const TextStyle(color: Colors.white),
                decoration: _inputDec('Email', Icons.email_outlined),
              ),
              if (codeSent) ...[
                const SizedBox(height: 12),
                TextField(
                  controller: otpCtrl,
                  keyboardType: TextInputType.number,
                  style: const TextStyle(color: Colors.white),
                  decoration: _inputDec(
                    '6-digit verification code',
                    Icons.pin_outlined,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: newPassCtrl,
                  obscureText: true,
                  style: const TextStyle(color: Colors.white),
                  decoration: _inputDec(
                    'New password (min 8 chars)',
                    Icons.lock_reset,
                  ),
                ),
              ],
              if (dialogErr != null) ...[
                const SizedBox(height: 8),
                Text(
                  dialogErr!,
                  style: const TextStyle(
                    color: Color(0xFFFF6B6B),
                    fontSize: 12.5,
                  ),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: busy ? null : () => Navigator.pop(ctx),
              child: const Text('Cancel', style: TextStyle(color: _muted)),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: _lime,
                foregroundColor: _bg,
              ),
              onPressed: busy
                  ? null
                  : () async {
                      setLocal(() {
                        busy = true;
                        dialogErr = null;
                      });
                      try {
                        if (!codeSent) {
                          final email = emailCtrl.text.trim();
                          if (email.isEmpty) {
                            setLocal(() {
                              dialogErr = 'Enter your email.';
                              busy = false;
                            });
                            return;
                          }
                          await CloudSyncService.instance.resetPassword(email);
                          setLocal(() {
                            codeSent = true;
                            busy = false;
                          });
                        } else {
                          if (otpCtrl.text.trim().length < 6 ||
                              newPassCtrl.text.length < 8) {
                            setLocal(() {
                              dialogErr =
                                  'Enter the 6-digit code and min 8-char password.';
                              busy = false;
                            });
                            return;
                          }
                          await CloudSyncService.instance
                              .verifyRecoveryOtpAndUpdatePassword(
                            email: emailCtrl.text.trim(),
                            token: otpCtrl.text.trim(),
                            newPassword: newPassCtrl.text,
                          );
                          if (ctx.mounted) Navigator.pop(ctx);
                          _showMsg('Password updated! You are signed in.', false);
                          if (mounted) widget.onAuthenticated();
                        }
                      } catch (e) {
                        setLocal(() {
                          dialogErr = '$e';
                          busy = false;
                        });
                      }
                    },
              child: Text(
                busy
                    ? 'Please wait...'
                    : codeSent
                        ? 'Verify & Update'
                        : 'Send Code',
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showMsg(String msg, bool isError) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError ? Theme.of(context).colorScheme.error : null,
      ),
    );
  }

  InputDecoration _inputDec(String hint, IconData icon, {Widget? suffix}) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: _muted, fontSize: 14),
      prefixIcon: Icon(icon, color: _muted, size: 19),
      suffixIcon: suffix,
      filled: true,
      fillColor: _inputBg,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: _border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: _lime, width: 1.4),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.of(context).size.width >= 820;

    return Scaffold(
      backgroundColor: _bg,
      body: Container(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(0, -1.1),
            radius: 1.25,
            colors: [
              _lime.withValues(alpha: 0.14),
              _bg,
            ],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: _isSignUp && isWide ? 960 : 440,
                ),
                child: _isSignUp && isWide
                    ? Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(child: _buildSignUpPitch()),
                          const SizedBox(width: 48),
                          Expanded(child: _buildAuthCard()),
                        ],
                      )
                    : Column(
                        children: [
                          _buildLogoHeader(),
                          const SizedBox(height: 24),
                          _buildAuthCard(),
                          const SizedBox(height: 24),
                          _buildFooterLinks(),
                        ],
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLogoHeader() {
    return Column(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: const BoxDecoration(
            color: _lime,
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.auto_awesome, color: _bg, size: 22),
        ),
        const SizedBox(height: 14),
        Text(
          _isSignUp ? 'Create PresentMe Account' : 'Login to PresentMe',
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 24,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.4,
          ),
        ),
      ],
    );
  }

  Widget _buildSignUpPitch() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: const BoxDecoration(
                color: _lime,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.auto_awesome, color: _bg, size: 18),
            ),
            const SizedBox(width: 10),
            const Text(
              'PresentMe',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        const Text(
          'Own your attendance proof',
          style: TextStyle(
            color: Colors.white,
            fontSize: 32,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.6,
          ),
        ),
        const SizedBox(height: 8),
        const Row(
          children: [
            Icon(Icons.check_circle_outline, color: _muted, size: 16),
            SizedBox(width: 6),
            Text(
              'Free forever • Zero university portal scraping',
              style: TextStyle(color: _muted, fontSize: 13.5),
            ),
          ],
        ),
        const SizedBox(height: 32),
        const _PitchItem(
          icon: Icons.sensors,
          title: 'Automatic campus detection',
          body: 'Background geofencing & scheduled checks record your presence effortlessly.',
        ),
        const SizedBox(height: 22),
        const _PitchItem(
          icon: Icons.verified_outlined,
          title: 'Ensure compliance & disputes',
          body: 'SHA-256 hash-chained GPS proofs ready to share whenever portals mismatch.',
        ),
        const SizedBox(height: 22),
        const _PitchItem(
          icon: Icons.shield_outlined,
          title: 'Built-in cloud security',
          body: 'Row-Level Security keeps your timetable, zones, and proofs synced safely.',
        ),
        const SizedBox(height: 36),
        _buildFooterLinks(),
      ],
    );
  }

  Widget _buildAuthCard() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: _cardBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_isSignUp) ...[
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const _FieldLabel('First Name'),
                      TextField(
                        controller: _firstCtrl,
                        style: const TextStyle(color: Colors.white),
                        decoration: _inputDec(
                          'First Name',
                          Icons.person_outline,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const _FieldLabel('Last Name'),
                      TextField(
                        controller: _lastCtrl,
                        style: const TextStyle(color: Colors.white),
                        decoration: _inputDec(
                          'Last Name',
                          Icons.person_outline,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            const _FieldLabel('University / College'),
            TextField(
              controller: _univCtrl,
              style: const TextStyle(color: Colors.white),
              decoration: _inputDec('University', Icons.school_outlined),
            ),
            const SizedBox(height: 14),
          ],
          const _FieldLabel('Email'),
          TextField(
            controller: _emailCtrl,
            keyboardType: TextInputType.emailAddress,
            style: const TextStyle(color: Colors.white),
            decoration: _inputDec('you@university.edu', Icons.email_outlined),
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const _FieldLabel('Password'),
              if (!_isSignUp)
                GestureDetector(
                  onTap: _forgotPassword,
                  child: const Text(
                    'Forgot Password?',
                    style: TextStyle(color: _lime, fontSize: 12.5),
                  ),
                ),
            ],
          ),
          TextField(
            controller: _passCtrl,
            obscureText: _obscure,
            style: const TextStyle(color: Colors.white),
            decoration: _inputDec(
              'Password',
              Icons.lock_outline,
              suffix: IconButton(
                icon: Icon(
                  _obscure ? Icons.visibility_off : Icons.visibility,
                  color: _muted,
                  size: 19,
                ),
                onPressed: () => setState(() => _obscure = !_obscure),
              ),
            ),
          ),
          if (_isSignUp) ...[
            const SizedBox(height: 6),
            const Text(
              'Minimum length is 8 characters.',
              style: TextStyle(color: _muted, fontSize: 12),
            ),
            const SizedBox(height: 10),
            Theme(
              data: Theme.of(context).copyWith(
                unselectedWidgetColor: _muted,
              ),
              child: Column(
                children: [
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    activeColor: _lime,
                    checkColor: _bg,
                    value: _mlConsent,
                    onChanged: (v) => setState(() => _mlConsent = v ?? true),
                    title: const Text(
                      'Allow anonymized attendance data for ML model training',
                      style: TextStyle(color: Colors.white70, fontSize: 12.5),
                    ),
                  ),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    activeColor: _lime,
                    checkColor: _bg,
                    value: _acceptedTerms,
                    onChanged: (v) =>
                        setState(() => _acceptedTerms = v ?? false),
                    title: const Text(
                      'I agree to the Terms of Service & Privacy Policy',
                      style: TextStyle(color: Colors.white70, fontSize: 12.5),
                    ),
                  ),
                ],
              ),
            ),
          ] else ...[
            const SizedBox(height: 10),
            Theme(
              data: Theme.of(context).copyWith(
                unselectedWidgetColor: _muted,
              ),
              child: CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                activeColor: _lime,
                checkColor: _bg,
                value: _rememberMe,
                onChanged: (v) => setState(() => _rememberMe = v ?? true),
                title: const Text(
                  'Remember Me',
                  style: TextStyle(color: Colors.white, fontSize: 13),
                ),
              ),
            ),
          ],
          const SizedBox(height: 16),
          SizedBox(
            height: 48,
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: _lime,
                foregroundColor: _bg,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: _loading ? null : _submit,
              child: Text(
                _loading
                    ? 'Please wait...'
                    : _isSignUp
                        ? 'Sign Up'
                        : 'Log In',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Center(
            child: GestureDetector(
              onTap: () => setState(() => _isSignUp = !_isSignUp),
              child: Text.rich(
                TextSpan(
                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                  children: [
                    TextSpan(
                      text: _isSignUp
                          ? 'Already have an account? '
                          : 'Do not have an account? ',
                    ),
                    TextSpan(
                      text: _isSignUp ? 'Login' : 'Sign Up',
                      style: const TextStyle(
                        color: _lime,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFooterLinks() {
    return GestureDetector(
      onTap: () async {
        await terms_page.loadLibrary();
        if (!mounted) return;
        await Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => terms_page.TermsPrivacyScreen(),
          ),
        );
      },
      child: const Text(
        'Terms  •  Privacy  •  Disclaimer  •  Data Rights',
        textAlign: TextAlign.center,
        style: TextStyle(color: _muted, fontSize: 12.5),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 13,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}

class _PitchItem extends StatelessWidget {
  const _PitchItem({
    required this.icon,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: const Color(0xFFE2F14C), size: 24),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                body,
                style: const TextStyle(
                  color: Color(0xFF8C9088),
                  fontSize: 13,
                  height: 1.45,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
