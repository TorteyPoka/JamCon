import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../models/app_user.dart';
import '../../../../services/auth_service.dart';
import '../../../../services/backend/backend.dart';
import '../../../../widgets/motion.dart';
import '../../../../widgets/ambient_backdrop.dart';
import '../../../../widgets/app_button.dart';
import '../../../../widgets/app_icon.dart';
import '../../../../widgets/app_messages.dart';
import '../../../../widgets/app_sheet.dart';
import '../../../../widgets/app_text_field.dart';
import '../../../../widgets/responsive.dart';
import '../../../../widgets/segmented_tabs.dart';

/// Sign in and register. The router leaves this screen once a user is set.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();

  bool _registering = false;
  UserRole _role = UserRole.artist;
  bool _showPassword = false;

  /// The button that is waiting for an answer, if any.
  String? _pending;

  static final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  static final _idPattern = RegExp(
    r'^[a-z0-9]+(-[a-z0-9]+)*$',
    caseSensitive: false,
  );

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  String? get _problem {
    if (_registering && _name.text.trim().isEmpty) return 'Enter your name.';
    // Test accounts sign in with an ID such as `audio-temple`.
    final id = !_registering && _idPattern.hasMatch(_email.text.trim());
    if (!id && !_emailPattern.hasMatch(_email.text.trim())) {
      return 'Enter a valid email address.';
    }
    if (_password.text.isEmpty) return 'Enter your password.';
    if (_registering && _password.text.length < 8) {
      return 'Use at least 8 characters for the password.';
    }
    return null;
  }

  void _submit() {
    final problem = _problem;
    if (problem != null) return showMessage(context, problem);
    final email = _email.text.trim();
    _run(
      'submit',
      () => _registering
          ? _register(email)
          : AuthService.instance.signIn(email: email, password: _password.text),
    );
  }

  Future<void> _register(String email) async {
    final done = await AuthService.instance.signUp(
      name: _name.text.trim(),
      email: email,
      password: _password.text,
      role: _role,
    );
    if (done || !mounted) return;
    setState(() => _registering = false);
    showInfoSheet(
      context,
      title: 'Confirm Your Email',
      subtitle: 'Open the link we sent you, then sign in.',
      lines: [('info', email)],
    );
  }

  Future<void> _run(String button, Future<void> Function() signIn) async {
    if (_pending != null) return;
    FocusScope.of(context).unfocus();
    setState(() => _pending = button);
    try {
      await signIn();
    } catch (e) {
      debugPrint('Sign-in failed: $e');
      if (mounted) {
        showMessage(
          context,
          describeError(e, fallback: 'Could not sign in. Try again.'),
          kind: ToastKind.error,
        );
      }
    } finally {
      if (mounted) setState(() => _pending = null);
    }
  }

  Future<void> _forgotPassword() async {
    final sent = await showAppSheet<String>(
      context,
      title: 'Forgot Password?',
      subtitle: 'We will send a reset link to your email.',
      builder: (_) => _ResetForm(initialEmail: _email.text.trim()),
    );
    if (sent != null && mounted) {
      showMessage(context, 'If $sent has an account, a reset link is coming.');
    }
  }

  Widget _googleButton() => AppButton(
    'Google',
    style: AppButtonStyle.outline,
    loading: _pending == 'google',
    icon: const AppIcon('circle_x', size: 18),
    onPressed: () => _run(
      'google',
      () => AuthService.instance.signInWithGoogle(
        role: _registering ? _role : null,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    body: AmbientBackdrop(
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            child: ContentWidth(
              maxWidth: 480,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: AutofillGroup(
                  child: Reveal.column(
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Welcome Back',
                          style: AppTypography.headlineMedium,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Sign in to book your next session',
                          style: AppTypography.geist(
                            14,
                            color: AppColors.textMuted,
                          ),
                        ),
                        const SizedBox(height: 32),
                        SegmentedTabs(
                          labels: const ['Login', 'Register'],
                          selected: _registering ? 1 : 0,
                          onChanged: (i) =>
                              setState(() => _registering = i == 1),
                        ),
                        const SizedBox(height: 32),
                        if (_registering) ...[
                          SegmentedTabs(
                            labels: const ['Artist', 'Studio'],
                            selected: _role.index,
                            onChanged: (i) =>
                                setState(() => _role = UserRole.values[i]),
                          ),
                          const SizedBox(height: 16),
                          AppTextField(
                            label: 'FULL NAME',
                            controller: _name,
                            hint: 'Alex Johnson',
                            autofillHints: const [AutofillHints.name],
                            textInputAction: TextInputAction.next,
                          ),
                          const SizedBox(height: 16),
                        ],
                        AppTextField(
                          label: _registering
                              ? 'EMAIL ADDRESS'
                              : 'EMAIL ADDRESS OR ID',
                          controller: _email,
                          hint: 'alex.music@gmail.com',
                          keyboardType: TextInputType.emailAddress,
                          autofillHints: const [AutofillHints.email],
                          textInputAction: TextInputAction.next,
                        ),
                        const SizedBox(height: 16),
                        AppTextField(
                          label: 'PASSWORD',
                          labelTrailing: _registering
                              ? null
                              : TextLink(
                                  'Forgot Password?',
                                  onPressed: _forgotPassword,
                                  style: AppTypography.geist(
                                    12,
                                    weight: FontWeight.w500,
                                    color: AppColors.secondary,
                                  ),
                                ),
                          controller: _password,
                          hint: '••••••••',
                          obscure: !_showPassword,
                          autofillHints: [
                            _registering
                                ? AutofillHints.newPassword
                                : AutofillHints.password,
                          ],
                          textInputAction: TextInputAction.done,
                          onSubmitted: (_) => _submit(),
                          suffix: Tooltip(
                            message: _showPassword
                                ? 'Hide password'
                                : 'Show password',
                            child: InkWell(
                              onTap: () => setState(
                                () => _showPassword = !_showPassword,
                              ),
                              child: MorphIcon(
                                state: _showPassword,
                                child: _showPassword
                                    ? const Icon(
                                        Icons.lock_open_rounded,
                                        size: 18,
                                        color: AppColors.primary,
                                      )
                                    : AppIcon(
                                        'user_lock',
                                        size: 18,
                                        color: AppColors.textMuted,
                                      ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 32),
                        AppButton(
                          _registering ? 'Create Account' : 'Sign In',
                          loading: _pending == 'submit',
                          onPressed: _submit,
                        ),
                        const SizedBox(height: 32),
                        const _OrDivider(),
                        const SizedBox(height: 32),
                        // The design also has Apple, which needs a paid Apple
                        // developer account first.
                        _googleButton(),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _OrDivider extends StatelessWidget {
  const _OrDivider();

  @override
  Widget build(BuildContext context) {
    final line = Expanded(child: Divider(height: 1, color: AppColors.border));
    return Row(
      spacing: 16,
      children: [
        line,
        Text(
          'OR CONTINUE WITH',
          style: AppTypography.geist(12, color: AppColors.textMuted),
        ),
        line,
      ],
    );
  }
}

class _ResetForm extends StatefulWidget {
  const _ResetForm({required this.initialEmail});

  final String initialEmail;

  @override
  State<_ResetForm> createState() => _ResetFormState();
}

class _ResetFormState extends State<_ResetForm> {
  late final _email = TextEditingController(text: widget.initialEmail);
  bool _sending = false;
  String? _problem;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    setState(() => _sending = true);
    final email = _email.text.trim();
    try {
      await AuthService.instance.sendPasswordReset(email);
      if (mounted) Navigator.pop(context, email);
    } catch (e) {
      debugPrint('Password reset failed: $e');
      if (mounted) setState(() => _problem = describeError(e));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    spacing: 20,
    children: [
      AppTextField(
        label: 'EMAIL ADDRESS',
        controller: _email,
        hint: 'alex.music@gmail.com',
        compact: true,
        keyboardType: TextInputType.emailAddress,
        onChanged: (_) => setState(() {}),
      ),
      if (_problem != null)
        Text(
          _problem!,
          style: AppTypography.geist(12, color: AppColors.danger),
        ),
      AppButton(
        'Send Reset Link',
        loading: _sending,
        onPressed: _LoginScreenState._emailPattern.hasMatch(_email.text.trim())
            ? _send
            : null,
      ),
    ],
  );
}
