import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/theme.dart';
import '../../providers/auth_provider.dart';
import '../../services/biometric_service.dart';

// ─────────────────────────────────────────────────────────────────────────────
// LOGIN
// ─────────────────────────────────────────────────────────────────────────────

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  bool _obscure = true;
  bool _biometricAvailable = false;
  bool _biometricTriggered = false;

  @override
  void initState() {
    super.initState();
    _initBiometrics();
  }

  Future<void> _initBiometrics() async {
    final available = await BiometricService.isAvailable();
    final enabled = await BiometricService.isEnabled();
    if (!mounted) return;
    setState(() => _biometricAvailable = available);
    if (available && enabled && !_biometricTriggered) {
      _biometricTriggered = true;
      await Future.delayed(const Duration(milliseconds: 400));
      if (mounted) _loginWithBiometrics();
    }
  }

  Future<void> _loginWithBiometrics() async {
    final auth = context.read<AuthProvider>();
    final ok = await auth.signInWithBiometrics();
    if (!mounted) return;
    if (!ok && auth.error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(auth.error!), backgroundColor: AppColors.error),
      );
    }
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;
    final email = _emailCtrl.text.trim();
    final password = _passwordCtrl.text;
    final auth = context.read<AuthProvider>();
    final ok = await auth.signIn(email, password);
    if (!mounted) return;
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(auth.error ?? 'Login failed'),
          backgroundColor: AppColors.error,
          duration: const Duration(seconds: 5),
        ),
      );
      return;
    }
    // Offer to enable biometrics if available and not yet set up
    if (_biometricAvailable && !auth.biometricEnabled) {
      _showEnableBiometricSheet(auth, email, password);
    }
  }

  void _showEnableBiometricSheet(AuthProvider auth, String email, String password) {
    if (!mounted) return;
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => _BiometricEnableSheet(
        onEnable: () async {
          Navigator.pop(context);
          final passed = await BiometricService.authenticate(
            'Verify your identity to enable biometric login',
          );
          if (!mounted) return;
          if (passed) {
            await auth.enableBiometricLogin(email, password);
            if (!mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Biometric login enabled!'),
                backgroundColor: AppColors.success,
              ),
            );
          }
        },
        onSkip: () => Navigator.pop(context),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 16),

                  // Back
                  _BackButton(onTap: () => context.go('/intro'))
                      .animate().fadeIn(duration: 250.ms),

                  const SizedBox(height: 40),

                  // Logo
                  _LogoRow().animate().fadeIn(delay: 60.ms).slideY(begin: 0.06, end: 0),

                  const SizedBox(height: 36),

                  // Headline
                  Text(
                    'Welcome back.',
                    style: GoogleFonts.inter(
                      fontSize: 32,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                      letterSpacing: -1.0,
                      height: 1.1,
                    ),
                  ).animate().fadeIn(delay: 100.ms).slideY(begin: 0.05, end: 0),

                  const SizedBox(height: 8),

                  Text(
                    'Log in to your lift club.',
                    style: GoogleFonts.inter(
                      fontSize: 16,
                      color: AppColors.textSecondary,
                      height: 1.5,
                    ),
                  ).animate().fadeIn(delay: 140.ms),

                  const SizedBox(height: 36),

                  // Fields
                  _AuthField(
                    controller: _emailCtrl,
                    label: 'Email address',
                    icon: Icons.email_outlined,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    validator: (v) => (v?.contains('@') ?? false) ? null : 'Enter a valid email',
                  ).animate().fadeIn(delay: 180.ms).slideY(begin: 0.04, end: 0),

                  const SizedBox(height: 14),

                  _AuthField(
                    controller: _passwordCtrl,
                    label: 'Password',
                    icon: Icons.lock_outline_rounded,
                    obscure: _obscure,
                    textInputAction: TextInputAction.done,
                    onToggleObscure: () => setState(() => _obscure = !_obscure),
                    onSubmitted: (_) => auth.loading ? null : _login(),
                    validator: (v) => (v?.length ?? 0) >= 6 ? null : 'At least 6 characters',
                  ).animate().fadeIn(delay: 210.ms).slideY(begin: 0.04, end: 0),

                  const SizedBox(height: 32),

                  _AuthButton(
                    label: 'Log in',
                    loading: auth.loading,
                    onTap: _login,
                  ).animate().fadeIn(delay: 260.ms),

                  if (_biometricAvailable && auth.biometricEnabled) ...[
                    const SizedBox(height: 16),
                    _BiometricButton(onTap: _loginWithBiometrics)
                        .animate().fadeIn(delay: 280.ms),
                  ],

                  const SizedBox(height: 32),

                  _AuthDivider().animate().fadeIn(delay: 300.ms),

                  const SizedBox(height: 28),

                  Center(
                    child: GestureDetector(
                      onTap: () => context.go('/register'),
                      child: RichText(
                        text: TextSpan(
                          style: GoogleFonts.inter(fontSize: 14, color: AppColors.textSecondary),
                          children: [
                            const TextSpan(text: "Don't have an account?  "),
                            TextSpan(
                              text: 'Sign up',
                              style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.primary),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ).animate().fadeIn(delay: 330.ms),

                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// REGISTER
// ─────────────────────────────────────────────────────────────────────────────

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool _obscure = true;
  bool _success = false;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;
    final auth = context.read<AuthProvider>();
    final ok = await auth.signUp(_emailCtrl.text.trim(), _passwordCtrl.text);
    if (!mounted) return;
    if (ok) {
      setState(() => _success = true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(auth.error ?? 'Registration failed'), backgroundColor: AppColors.error),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_success) return _SuccessScreen(email: _emailCtrl.text.trim());

    final auth = context.watch<AuthProvider>();

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 16),

                  _BackButton(onTap: () => context.go('/intro'))
                      .animate().fadeIn(duration: 250.ms),

                  const SizedBox(height: 40),

                  _LogoRow().animate().fadeIn(delay: 60.ms).slideY(begin: 0.06, end: 0),

                  const SizedBox(height: 36),

                  Text(
                    'Join the\nlift club.',
                    style: GoogleFonts.inter(
                      fontSize: 32,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                      letterSpacing: -1.0,
                      height: 1.1,
                    ),
                  ).animate().fadeIn(delay: 100.ms).slideY(begin: 0.05, end: 0),

                  const SizedBox(height: 8),

                  Text(
                    'Create your account and start saving.',
                    style: GoogleFonts.inter(fontSize: 16, color: AppColors.textSecondary, height: 1.5),
                  ).animate().fadeIn(delay: 140.ms),

                  const SizedBox(height: 36),

                  _AuthField(
                    controller: _emailCtrl,
                    label: 'Email address',
                    icon: Icons.email_outlined,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    validator: (v) => (v?.contains('@') ?? false) ? null : 'Enter a valid email',
                  ).animate().fadeIn(delay: 180.ms).slideY(begin: 0.04, end: 0),

                  const SizedBox(height: 14),

                  _AuthField(
                    controller: _passwordCtrl,
                    label: 'Password',
                    icon: Icons.lock_outline_rounded,
                    obscure: _obscure,
                    textInputAction: TextInputAction.next,
                    onToggleObscure: () => setState(() => _obscure = !_obscure),
                    validator: (v) => (v?.length ?? 0) >= 6 ? null : 'At least 6 characters',
                  ).animate().fadeIn(delay: 210.ms).slideY(begin: 0.04, end: 0),

                  const SizedBox(height: 14),

                  _AuthField(
                    controller: _confirmCtrl,
                    label: 'Confirm password',
                    icon: Icons.lock_outline_rounded,
                    obscure: _obscure,
                    textInputAction: TextInputAction.done,
                    validator: (v) => v == _passwordCtrl.text ? null : 'Passwords do not match',
                  ).animate().fadeIn(delay: 240.ms).slideY(begin: 0.04, end: 0),

                  const SizedBox(height: 32),

                  _AuthButton(
                    label: 'Create account',
                    loading: auth.loading,
                    onTap: _register,
                  ).animate().fadeIn(delay: 290.ms),

                  const SizedBox(height: 32),

                  _AuthDivider().animate().fadeIn(delay: 330.ms),

                  const SizedBox(height: 28),

                  Center(
                    child: GestureDetector(
                      onTap: () => context.go('/login'),
                      child: RichText(
                        text: TextSpan(
                          style: GoogleFonts.inter(fontSize: 14, color: AppColors.textSecondary),
                          children: [
                            const TextSpan(text: 'Already have an account?  '),
                            TextSpan(
                              text: 'Log in',
                              style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.primary),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ).animate().fadeIn(delay: 360.ms),

                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// SUCCESS
// ─────────────────────────────────────────────────────────────────────────────

class _SuccessScreen extends StatelessWidget {
  final String email;
  const _SuccessScreen({required this.email});

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 96,
                  height: 96,
                  decoration: BoxDecoration(
                    color: AppColors.successLight,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.success.withValues(alpha: 0.2), width: 1.5),
                  ),
                  child: Center(
                    child: Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [AppColors.success, Color(0xFF16A34A)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(color: AppColors.success.withValues(alpha: 0.35), blurRadius: 20, offset: const Offset(0, 8)),
                        ],
                      ),
                      child: const Icon(Icons.mark_email_read_rounded, color: Colors.white, size: 30),
                    ),
                  ),
                ).animate().scale(begin: const Offset(0.5, 0.5), end: const Offset(1, 1), duration: 500.ms, curve: Curves.elasticOut),

                const SizedBox(height: 36),

                Text(
                  "You're almost in!",
                  style: GoogleFonts.inter(fontSize: 30, fontWeight: FontWeight.w800, color: AppColors.textPrimary, letterSpacing: -0.8, height: 1.1),
                  textAlign: TextAlign.center,
                ).animate().fadeIn(delay: 300.ms).slideY(begin: 0.05, end: 0),

                const SizedBox(height: 14),

                Text(
                  'We sent a confirmation link to',
                  style: Theme.of(context).textTheme.bodyMedium,
                  textAlign: TextAlign.center,
                ).animate().fadeIn(delay: 380.ms),

                const SizedBox(height: 8),

                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
                  ),
                  child: Text(email, style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.primary)),
                ).animate().fadeIn(delay: 430.ms),

                const SizedBox(height: 12),

                Text(
                  'Click the link to confirm your account,\nthen come back to log in.',
                  style: Theme.of(context).textTheme.bodyMedium,
                  textAlign: TextAlign.center,
                ).animate().fadeIn(delay: 480.ms),

                const SizedBox(height: 48),

                _AuthButton(
                  label: 'Go to login',
                  onTap: () => context.go('/login'),
                ).animate().fadeIn(delay: 560.ms),

                const SizedBox(height: 16),

                Text(
                  'No email? Check your spam folder.',
                  style: Theme.of(context).textTheme.labelSmall,
                  textAlign: TextAlign.center,
                ).animate().fadeIn(delay: 640.ms),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// SHARED WIDGETS
// ─────────────────────────────────────────────────────────────────────────────

class _BackButton extends StatelessWidget {
  final VoidCallback onTap;
  const _BackButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: AppColors.divider, width: 1),
          boxShadow: AppShadows.sm,
        ),
        child: const Icon(Icons.arrow_back_rounded, color: AppColors.textPrimary, size: 20),
      ),
    );
  }
}

class _LogoRow extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppColors.gradientStart, AppColors.gradientEnd],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(color: AppColors.primary.withValues(alpha: 0.35), blurRadius: 14, offset: const Offset(0, 5)),
            ],
          ),
          child: const Icon(Icons.directions_car_rounded, color: Colors.white, size: 22),
        ),
        const SizedBox(width: 12),
        Text(
          "S'cooch",
          style: GoogleFonts.inter(fontSize: 24, fontWeight: FontWeight.w800, color: AppColors.textPrimary, letterSpacing: -0.6),
        ),
      ],
    );
  }
}

class _AuthField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final IconData icon;
  final bool obscure;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final String? Function(String?)? validator;
  final VoidCallback? onToggleObscure;
  final void Function(String)? onSubmitted;

  const _AuthField({
    required this.controller,
    required this.label,
    required this.icon,
    this.obscure = false,
    this.keyboardType,
    this.textInputAction,
    this.validator,
    this.onToggleObscure,
    this.onSubmitted,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      obscureText: obscure,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      onFieldSubmitted: onSubmitted,
      validator: validator,
      style: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w500, color: AppColors.textPrimary),
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, size: 20),
        suffixIcon: onToggleObscure != null
            ? IconButton(
                icon: Icon(obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined, size: 20),
                onPressed: onToggleObscure,
              )
            : null,
      ),
    );
  }
}

class _AuthButton extends StatelessWidget {
  final String label;
  final bool loading;
  final VoidCallback? onTap;

  const _AuthButton({required this.label, this.loading = false, this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: loading ? null : onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: double.infinity,
        height: 54,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [AppColors.gradientStart, AppColors.gradientEnd],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: loading ? 0.15 : 0.3),
              blurRadius: loading ? 8 : 18,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Center(
          child: loading
              ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
              : Text(label, style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white, letterSpacing: 0.1)),
        ),
      ),
    );
  }
}

class _AuthDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Container(height: 1, color: AppColors.divider)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text('or', style: GoogleFonts.inter(fontSize: 13, color: AppColors.textTertiary, fontWeight: FontWeight.w500)),
        ),
        Expanded(child: Container(height: 1, color: AppColors.divider)),
      ],
    );
  }
}

class _BiometricButton extends StatelessWidget {
  final VoidCallback onTap;
  const _BiometricButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: BiometricService.isFacePrimary(),
      builder: (_, snap) {
        final isFace = snap.data ?? false;
        return GestureDetector(
          onTap: () { HapticFeedback.selectionClick(); onTap(); },
          child: Container(
            width: double.infinity,
            height: 54,
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.primary.withValues(alpha: 0.3), width: 1.5),
              boxShadow: AppShadows.sm,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  isFace ? Icons.face_rounded : Icons.fingerprint_rounded,
                  color: AppColors.primary,
                  size: 24,
                ),
                const SizedBox(width: 10),
                Text(
                  isFace ? 'Sign in with Face ID' : 'Sign in with fingerprint',
                  style: GoogleFonts.inter(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _BiometricEnableSheet extends StatelessWidget {
  final VoidCallback onEnable;
  final VoidCallback onSkip;
  const _BiometricEnableSheet({required this.onEnable, required this.onSkip});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: BiometricService.isFacePrimary(),
      builder: (_, snap) {
        final isFace = snap.data ?? false;
        return Padding(
          padding: EdgeInsets.fromLTRB(28, 0, 28, MediaQuery.of(context).viewInsets.bottom + 36),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 12),
              Center(
                child: Container(
                  width: 36, height: 4,
                  decoration: BoxDecoration(color: AppColors.divider, borderRadius: BorderRadius.circular(2)),
                ),
              ),
              const SizedBox(height: 28),
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.gradientStart, AppColors.gradientEnd],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: [
                    BoxShadow(color: AppColors.primary.withValues(alpha: 0.3), blurRadius: 18, offset: const Offset(0, 6)),
                  ],
                ),
                child: Icon(
                  isFace ? Icons.face_rounded : Icons.fingerprint_rounded,
                  color: Colors.white,
                  size: 36,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                isFace ? 'Enable Face ID login?' : 'Enable fingerprint login?',
                style: GoogleFonts.inter(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.textPrimary, letterSpacing: -0.5),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 10),
              Text(
                'Skip typing your password next time — your ${isFace ? 'face' : 'fingerprint'} is all you need.',
                style: GoogleFonts.inter(fontSize: 14, color: AppColors.textSecondary, height: 1.5),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 28),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: onEnable,
                  icon: Icon(isFace ? Icons.face_rounded : Icons.fingerprint_rounded, size: 20),
                  label: Text('Enable ${isFace ? 'Face ID' : 'fingerprint'} login'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    textStyle: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: onSkip,
                child: Text(
                  'Not now',
                  style: GoogleFonts.inter(fontSize: 14, color: AppColors.textSecondary),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
