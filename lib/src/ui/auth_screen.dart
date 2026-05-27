import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app.dart';
import '../models.dart';

class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key});

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isSignUp = false;
  bool _isLoading = false;
  bool _canResendVerification = false;
  UserRole _selectedRole = UserRole.restaurant;
  String? _message;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authServiceProvider);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Food Buzz',
                    style: Theme.of(context).textTheme.displaySmall,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Launch local creator boosts from traffic signals, not guesswork.',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 28),
                  _SupabaseAuthForm(
                    emailController: _emailController,
                    passwordController: _passwordController,
                    isSignUp: _isSignUp,
                    isLoading: _isLoading,
                    isConfigured: auth.isConfigured,
                    selectedRole: _selectedRole,
                    message: _message,
                    onModeChanged: (value) {
                      setState(() {
                        _isSignUp = value;
                        _message = null;
                        _canResendVerification = false;
                      });
                    },
                    onRoleChanged: (role) {
                      setState(() => _selectedRole = role);
                    },
                    onSubmit: _submit,
                    onResendVerification: _resendVerification,
                    canResendVerification: _canResendVerification,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _submit() async {
    setState(() {
      _isLoading = true;
      _message = null;
    });

    try {
      final auth = ref.read(authServiceProvider);
      final session = _isSignUp
          ? await auth.signUp(
              email: _emailController.text,
              password: _passwordController.text,
              role: _selectedRole,
            )
          : await auth.signIn(
              email: _emailController.text,
              password: _passwordController.text,
            );

      if (!mounted) {
        return;
      }
      if (session == null) {
        setState(() {
          _canResendVerification = true;
          _message =
              'Check your email to confirm your account, then sign in. If it does not arrive, use resend or disable email confirmation for local development.';
        });
      } else {
        ref.read(sessionProvider.notifier).state = session;
      }
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _canResendVerification = _isSignUp;
        _message = _friendlyAuthError(error);
      });
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _resendVerification() async {
    setState(() {
      _isLoading = true;
      _message = null;
    });

    try {
      await ref.read(authServiceProvider).resendSignupVerification(
            email: _emailController.text,
          );
      if (mounted) {
        setState(() {
          _message = 'Verification email resent. Check inbox and spam.';
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() => _message = _friendlyAuthError(error));
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  String _friendlyAuthError(Object error) {
    final text = error.toString();
    if (text.toLowerCase().contains('invalid login credentials')) {
      return 'Invalid email or password. If you just signed up, confirm your email first.';
    }
    if (text.toLowerCase().contains('email not confirmed')) {
      _canResendVerification = true;
      return 'Email is not confirmed yet. Check your inbox or resend verification.';
    }
    if (text.toLowerCase().contains('already registered') ||
        text.toLowerCase().contains('already exists')) {
      return 'That email may already have an account. Try signing in, or resend verification if you never confirmed it.';
    }
    return text;
  }
}

class _SupabaseAuthForm extends StatelessWidget {
  const _SupabaseAuthForm({
    required this.emailController,
    required this.passwordController,
    required this.isSignUp,
    required this.isLoading,
    required this.isConfigured,
    required this.selectedRole,
    required this.onModeChanged,
    required this.onRoleChanged,
    required this.onSubmit,
    required this.onResendVerification,
    required this.canResendVerification,
    this.message,
  });

  final TextEditingController emailController;
  final TextEditingController passwordController;
  final bool isSignUp;
  final bool isLoading;
  final bool isConfigured;
  final UserRole selectedRole;
  final ValueChanged<bool> onModeChanged;
  final ValueChanged<UserRole> onRoleChanged;
  final VoidCallback onSubmit;
  final VoidCallback onResendVerification;
  final bool canResendVerification;
  final String? message;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SegmentedButton<bool>(
          segments: const [
            ButtonSegment(
              value: false,
              label: Text('Sign in'),
              icon: Icon(Icons.login),
            ),
            ButtonSegment(
              value: true,
              label: Text('Sign up'),
              icon: Icon(Icons.person_add),
            ),
          ],
          selected: {isSignUp},
          onSelectionChanged: (selection) => onModeChanged(selection.first),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: emailController,
          keyboardType: TextInputType.emailAddress,
          autofillHints: const [AutofillHints.email],
          decoration: const InputDecoration(
            labelText: 'Email',
            prefixIcon: Icon(Icons.mail),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: passwordController,
          obscureText: true,
          autofillHints: const [AutofillHints.password],
          decoration: const InputDecoration(
            labelText: 'Password',
            prefixIcon: Icon(Icons.lock),
          ),
        ),
        if (isSignUp) ...[
          const SizedBox(height: 16),
          SegmentedButton<UserRole>(
            segments: const [
              ButtonSegment(
                value: UserRole.restaurant,
                label: Text('Restaurant'),
                icon: Icon(Icons.storefront),
              ),
              ButtonSegment(
                value: UserRole.creator,
                label: Text('Creator'),
                icon: Icon(Icons.photo_camera),
              ),
            ],
            selected: {selectedRole},
            onSelectionChanged: (selection) => onRoleChanged(selection.first),
          ),
        ],
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: isLoading || !isConfigured ? null : onSubmit,
          icon: isLoading
              ? const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Icon(isSignUp ? Icons.person_add : Icons.login),
          label: Text(isSignUp ? 'Create account' : 'Sign in'),
        ),
        if (canResendVerification) ...[
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: isLoading ? null : onResendVerification,
            icon: const Icon(Icons.mark_email_unread),
            label: const Text('Resend verification email'),
          ),
        ],
        if (!isConfigured) ...[
          const SizedBox(height: 12),
          Text(
            'Supabase is not configured. Run with scripts/run_with_env.sh.',
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ],
        if (message != null) ...[
          const SizedBox(height: 12),
          Text(
            message!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ],
        const SizedBox(height: 20),
        Text(
          isSignUp
              ? 'Admin accounts should be assigned from Supabase.'
              : 'Your saved Supabase role decides which workspace opens.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}
