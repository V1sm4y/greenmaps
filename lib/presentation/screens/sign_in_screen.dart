import 'package:ecoroute/models/demo_user.dart';
import 'package:ecoroute/presentation/widgets/glass_panel.dart';
import 'package:ecoroute/presentation/widgets/section_heading.dart';
import 'package:flutter/material.dart';

typedef CredentialLoginHandler = DemoUser? Function(
    String username, String password);
typedef RegisterAccountHandler = Future<String?> Function({
  required String fullName,
  required String email,
  required String username,
  required String password,
});

class LoginScreen extends StatefulWidget {
  const LoginScreen({
    super.key,
    required this.onCredentialLogin,
    required this.onRegisterAccount,
    required this.onGooglePressed,
  });

  final CredentialLoginHandler onCredentialLogin;
  final RegisterAccountHandler onRegisterAccount;
  final VoidCallback onGooglePressed;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  late final TextEditingController _usernameController;
  late final TextEditingController _passwordController;
  late final TextEditingController _fullNameController;
  late final TextEditingController _emailController;
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  String? _errorText;
  bool _isRegistering = false;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _usernameController = TextEditingController();
    _passwordController = TextEditingController();
    _fullNameController = TextEditingController();
    _emailController = TextEditingController();
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    _fullNameController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final form = _formKey.currentState;
    if (form == null || !form.validate()) {
      return;
    }

    if (_isRegistering) {
      setState(() {
        _isSubmitting = true;
        _errorText = null;
      });

      final error = await widget.onRegisterAccount(
        fullName: _fullNameController.text,
        email: _emailController.text,
        username: _usernameController.text,
        password: _passwordController.text,
      );

      if (!mounted) return;

      setState(() {
        _isSubmitting = false;
        _errorText = error;
      });
      return;
    }

    final user = widget.onCredentialLogin(
      _usernameController.text.trim(),
      _passwordController.text,
    );

    if (user != null) {
      setState(() {
        _errorText = null;
      });
      return;
    }

    setState(() {
      _errorText = 'Invalid username or password.';
    });
  }

  void _toggleMode() {
    setState(() {
      _isRegistering = !_isRegistering;
      _errorText = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Stack(
      children: <Widget>[
        _LoginBackground(scheme: scheme),
        Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const SectionHeading(
                    eyebrow: 'Welcome back',
                    title: 'Sign in to continue',
                    subtitle:
                        'Log in with your username and password, or create a new account.',
                  ),
                  const SizedBox(height: 18),
                  GlassPanel(
                    padding: const EdgeInsets.all(24),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: <Color>[
                        scheme.primary.withValues(alpha: 0.22),
                        Colors.white.withValues(alpha: 0.88),
                      ],
                    ),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            _isRegistering ? 'Create account' : 'Account login',
                            style: theme.textTheme.titleLarge,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _isRegistering
                                ? 'Register a profile to track greener trips and savings.'
                                : 'Use your account details to access your route and savings dashboard.',
                            style: theme.textTheme.bodyMedium,
                          ),
                          const SizedBox(height: 18),
                          if (_isRegistering) ...<Widget>[
                            TextFormField(
                              controller: _fullNameController,
                              textInputAction: TextInputAction.next,
                              decoration: const InputDecoration(
                                labelText: 'Full name',
                                hintText: 'Enter your name',
                                prefixIcon: Icon(Icons.badge_outlined),
                              ),
                              validator: (value) {
                                if (value == null || value.trim().length < 2) {
                                  return 'Enter your full name.';
                                }
                                return null;
                              },
                              onChanged: (_) {
                                if (_errorText != null) {
                                  setState(() {
                                    _errorText = null;
                                  });
                                }
                              },
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: _emailController,
                              keyboardType: TextInputType.emailAddress,
                              textInputAction: TextInputAction.next,
                              decoration: const InputDecoration(
                                labelText: 'Email',
                                hintText: 'Enter your email',
                                prefixIcon: Icon(Icons.mail_outline),
                              ),
                              validator: (value) {
                                final email = value?.trim() ?? '';
                                if (!email.contains('@') ||
                                    !email.contains('.')) {
                                  return 'Enter a valid email.';
                                }
                                return null;
                              },
                              onChanged: (_) {
                                if (_errorText != null) {
                                  setState(() {
                                    _errorText = null;
                                  });
                                }
                              },
                            ),
                            const SizedBox(height: 16),
                          ],
                          TextFormField(
                            controller: _usernameController,
                            textInputAction: TextInputAction.next,
                            decoration: const InputDecoration(
                              labelText: 'Username',
                              hintText: 'Enter your username',
                              prefixIcon: Icon(Icons.person_outline),
                            ),
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Enter your username.';
                              }
                              return null;
                            },
                            onChanged: (_) {
                              if (_errorText != null) {
                                setState(() {
                                  _errorText = null;
                                });
                              }
                            },
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _passwordController,
                            obscureText: true,
                            onFieldSubmitted: (_) => _submit(),
                            decoration: const InputDecoration(
                              labelText: 'Password',
                              hintText: 'Enter your password',
                              prefixIcon: Icon(Icons.lock_outline),
                            ),
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Enter your password.';
                              }
                              if (_isRegistering && value.trim().length < 6) {
                                return 'Use at least 6 characters.';
                              }
                              return null;
                            },
                            onChanged: (_) {
                              if (_errorText != null) {
                                setState(() {
                                  _errorText = null;
                                });
                              }
                            },
                          ),
                          if (_errorText != null) ...<Widget>[
                            const SizedBox(height: 12),
                            Text(
                              _errorText!,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: scheme.error,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                          const SizedBox(height: 20),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton(
                              onPressed: _isSubmitting ? null : _submit,
                              child: Text(
                                _isRegistering ? 'Create account' : 'Log in',
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          SizedBox(
                            width: double.infinity,
                            child: TextButton(
                              onPressed: _isSubmitting ? null : _toggleMode,
                              child: Text(
                                _isRegistering
                                    ? 'Already have an account? Log in'
                                    : 'New here? Create an account',
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: <Widget>[
                              Expanded(
                                child: Divider(
                                  color:
                                      scheme.onSurface.withValues(alpha: 0.12),
                                ),
                              ),
                              Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 12),
                                child: Text(
                                  'or',
                                  style: theme.textTheme.bodySmall,
                                ),
                              ),
                              Expanded(
                                child: Divider(
                                  color:
                                      scheme.onSurface.withValues(alpha: 0.12),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton.icon(
                              onPressed: widget.onGooglePressed,
                              icon: const _GoogleBadge(size: 24),
                              label: const Text('Continue with Google'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _LoginBackground extends StatelessWidget {
  const _LoginBackground({required this.scheme});

  final ColorScheme scheme;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Stack(
        children: <Widget>[
          Positioned(
            top: -70,
            right: -60,
            child: _Orb(
              size: 220,
              colors: <Color>[
                scheme.primary.withValues(alpha: 0.18),
                Colors.transparent,
              ],
            ),
          ),
          Positioned(
            top: 280,
            left: -80,
            child: _Orb(
              size: 240,
              colors: <Color>[
                scheme.secondary.withValues(alpha: 0.16),
                Colors.transparent,
              ],
            ),
          ),
          Positioned(
            bottom: -40,
            right: -50,
            child: _Orb(
              size: 210,
              colors: <Color>[
                scheme.tertiary.withValues(alpha: 0.18),
                Colors.transparent,
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Orb extends StatelessWidget {
  const _Orb({
    required this.size,
    required this.colors,
  });

  final double size;
  final List<Color> colors;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(colors: colors),
      ),
    );
  }
}

class _GoogleBadge extends StatelessWidget {
  const _GoogleBadge({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    final letterStyle = Theme.of(context).textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w800,
          height: 1,
          fontSize: size * 0.54,
          color: const Color(0xFF4285F4),
        );

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: Color(0x16000000),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      alignment: Alignment.center,
      child: Text('G', style: letterStyle),
    );
  }
}
