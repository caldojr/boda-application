import 'package:boda/admin_home_screen.dart';
import 'package:boda/firebase/firebase_bootstrap.dart';
import 'package:boda/home_screen.dart';
import 'package:boda/loan_dashboard_screen.dart';
import 'package:boda/rider_dashboard_screen.dart';
import 'package:boda/services/auth_service.dart';
import 'package:boda/ui/app_feedback_dialog.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final firebaseBootstrap = await FirebaseBootstrap.initialize();
  runApp(MyApp(firebaseBootstrap: firebaseBootstrap));
}

class MyApp extends StatelessWidget {
  const MyApp({
    super.key,
    required this.firebaseBootstrap,
  });

  final FirebaseBootstrapResult firebaseBootstrap;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Boda Credit',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF4DA8DA),
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: const Color(0xFFEAF6FF),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: const Color(0xFFF5FBFF),
          labelStyle: const TextStyle(color: Color(0xFF4DA8DA)),
          hintStyle: const TextStyle(color: Color(0xFF97CDED)),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 18,
            vertical: 18,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: Color(0xFF4DA8DA), width: 1.4),
          ),
        ),
      ),
      home: AuthScreen(firebaseBootstrap: firebaseBootstrap),
    );
  }
}

enum AuthView { login, register }

class AuthScreen extends StatefulWidget {
  const AuthScreen({
    super.key,
    required this.firebaseBootstrap,
  });

  final FirebaseBootstrapResult firebaseBootstrap;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final AuthService _authService = AuthService();
  AuthView _view = AuthView.login;
  String? _prefilledLoginEmail;

  void _showLogin() {
    setState(() {
      _view = AuthView.login;
    });
  }

  void _showRegister() {
    setState(() {
      _view = AuthView.register;
      _prefilledLoginEmail = null;
    });
  }

  Future<void> _handleRegistrationSuccess(String email) async {
    setState(() {
      _view = AuthView.login;
      _prefilledLoginEmail = email;
    });

    await showAppFeedbackDialog(
      context: context,
      title: 'Account Created',
      message: 'Account created for $email. Please log in to continue.',
      type: FeedbackDialogType.success,
    );
  }

  void _openHome(AuthUserProfile profile) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) {
          if (profile.accountType == 'rider') {
            return RiderDashboardScreen(
              riderName: profile.displayName,
              riderUid: profile.uid,
            );
          }
          if (profile.accountType == 'admin') {
            return AdminHomeScreen(
              adminName: profile.displayName,
              adminEmail: profile.email,
              adminRole: profile.adminRole,
            );
          }
          if (profile.accountType == 'loan_provider' ||
              profile.accountType == 'loan_officer') {
            return const LoanDashboardScreen();
          }
          return HomeScreen(
            businessName: profile.displayName,
            registeredIdentifier: profile.email,
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.firebaseBootstrap.isConfigured) {
      return const FirebaseSetupRequiredScreen();
    }

    if (!widget.firebaseBootstrap.isReady) {
      return FirebaseSetupErrorScreen(
        message: widget.firebaseBootstrap.errorMessage ??
            'Firebase could not be initialized for this app.',
      );
    }

    final screenWidth = MediaQuery.of(context).size.width;
    final isWide = screenWidth >= 980;

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFFDFF4FF),
              Color(0xFFEAF6FF),
              Color(0xFFF7FCFF),
            ],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: isWide ? 1100 : 520),
                child: isWide
                    ? Wrap(
                        spacing: 24,
                        runSpacing: 24,
                        alignment: WrapAlignment.center,
                        children: [
                          SizedBox(
                            width: 520,
                            child: Container(
                              padding: const EdgeInsets.all(40),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    Color(0xFF67BFEA),
                                    Color(0xFF2F90C9),
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(32),
                              ),
                              child: const _AuthHero(),
                            ),
                          ),
                          SizedBox(
                            width: 520,
                            child: _AuthPanel(
                              view: _view,
                              onShowRegister: _showRegister,
                              onShowLogin: _showLogin,
                              onLoginSuccess: _openHome,
                              onRegistrationSuccess: _handleRegistrationSuccess,
                              initialLoginEmail: _prefilledLoginEmail,
                              authService: _authService,
                            ),
                          ),
                        ],
                      )
                    : _AuthPanel(
                        view: _view,
                        onShowRegister: _showRegister,
                        onShowLogin: _showLogin,
                        onLoginSuccess: _openHome,
                        onRegistrationSuccess: _handleRegistrationSuccess,
                        initialLoginEmail: _prefilledLoginEmail,
                        authService: _authService,
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AuthPanel extends StatelessWidget {
  const _AuthPanel({
    required this.view,
    required this.onShowRegister,
    required this.onShowLogin,
    required this.onLoginSuccess,
    required this.onRegistrationSuccess,
    required this.initialLoginEmail,
    required this.authService,
  });

  final AuthView view;
  final VoidCallback onShowRegister;
  final VoidCallback onShowLogin;
  final void Function(AuthUserProfile profile) onLoginSuccess;
  final Future<void> Function(String email) onRegistrationSuccess;
  final String? initialLoginEmail;
  final AuthService authService;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1F5DADE2),
            blurRadius: 24,
            offset: Offset(0, 12),
          ),
        ],
      ),
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 220),
        child: view == AuthView.login
            ? LoginForm(
                key: const ValueKey('login-form'),
                onRegisterTap: onShowRegister,
                onLoginSuccess: onLoginSuccess,
                initialEmail: initialLoginEmail,
                authService: authService,
              )
            : RegistrationForm(
                key: const ValueKey('register-form'),
                onLoginTap: onShowLogin,
                onRegistrationSuccess: onRegistrationSuccess,
                authService: authService,
              ),
      ),
    );
  }
}

class _AuthHero extends StatelessWidget {
  const _AuthHero();

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'Boda Credit',
          style: TextStyle(
            color: Colors.white,
            fontSize: 38,
            fontWeight: FontWeight.w800,
          ),
        ),
        SizedBox(height: 18),
        Text(
          'A laptop-friendly workspace for bodaboda businesses, riders, payments, and reports.',
          style: TextStyle(
            color: Colors.white,
            fontSize: 18,
            height: 1.6,
          ),
        ),
        SizedBox(height: 24),
        Text(
          'This wider layout keeps your forms clear and visible on desktop and full-screen displays.',
          style: TextStyle(
            color: Color(0xFFE8F7FF),
            fontSize: 16,
            height: 1.6,
          ),
        ),
      ],
    );
  }
}

class LoginForm extends StatefulWidget {
  const LoginForm({
    super.key,
    required this.onRegisterTap,
    required this.onLoginSuccess,
    this.initialEmail,
    required this.authService,
  });

  final VoidCallback onRegisterTap;
  final void Function(AuthUserProfile profile) onLoginSuccess;
  final String? initialEmail;
  final AuthService authService;

  @override
  State<LoginForm> createState() => _LoginFormState();
}

class _LoginFormState extends State<LoginForm> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isSubmitting = false;
  bool _obscurePassword = true;

  @override
  void initState() {
    super.initState();
    _emailController.text = widget.initialEmail ?? '';
  }

  @override
  void didUpdateWidget(covariant LoginForm oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialEmail != oldWidget.initialEmail &&
        (widget.initialEmail?.isNotEmpty ?? false)) {
      _emailController.text = widget.initialEmail!;
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submitLogin() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() {
      _isSubmitting = true;
    });

    try {
      final profile = await widget.authService.signIn(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );

      if (!mounted) {
        return;
      }
      widget.onLoginSuccess(profile);
    } on FirebaseAuthException catch (error) {
      if (!mounted) {
        return;
      }
      await showAppFeedbackDialog(
        context: context,
        title: 'Login Failed',
        message: _firebaseErrorMessage(error),
        type: FeedbackDialogType.error,
      );
    } catch (error) {
      if (!mounted) {
        return;
      }
      await showAppFeedbackDialog(
        context: context,
        title: 'Login Failed',
        message: 'We could not log you in right now. Please try again.',
        type: FeedbackDialogType.error,
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      key: widget.key,
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Center(
          child: Text(
            'Login',
            style: theme.textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: const Color(0xFF4DA8DA),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Center(
          child: Text(
            'Enter your email address and password.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: const Color(0xFF6EBBE5),
            ),
            textAlign: TextAlign.center,
          ),
        ),
        const SizedBox(height: 24),
        Form(
          key: _formKey,
          child: Column(
            children: [
              TextFormField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Email Address',
                  hintText: 'name@example.com',
                  prefixIcon: Icon(Icons.person_outline),
                ),
                validator: validateEmail,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _passwordController,
                obscureText: _obscurePassword,
                textInputAction: TextInputAction.done,
                decoration: InputDecoration(
                  labelText: 'Password',
                  hintText: 'Enter your password',
                  prefixIcon: const Icon(Icons.lock_outline),
                  suffixIcon: IconButton(
                    onPressed: () {
                      setState(() {
                        _obscurePassword = !_obscurePassword;
                      });
                    },
                    icon: Icon(
                      _obscurePassword
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                    ),
                  ),
                ),
                validator: validatePassword,
                onFieldSubmitted: (_) => _submitLogin(),
              ),
              const SizedBox(height: 20),
              Center(
                child: FilledButton(
                  onPressed: _isSubmitting ? null : _submitLogin,
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF4DA8DA),
                    foregroundColor: Colors.white,
                    minimumSize: const Size(170, 48),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 28,
                      vertical: 14,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: _isSubmitting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Login'),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Center(
          child: Text.rich(
            TextSpan(
              text: 'If you do not have an account, ',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: const Color(0xFF6EBBE5),
              ),
              children: [
                TextSpan(
                  text: 'register',
                  style: const TextStyle(
                    color: Color(0xFF4DA8DA),
                    fontWeight: FontWeight.w700,
                  ),
                  recognizer: TapGestureRecognizer()
                    ..onTap = widget.onRegisterTap,
                ),
              ],
            ),
            textAlign: TextAlign.center,
          ),
        ),
      ],
    );
  }
}

class RegistrationForm extends StatefulWidget {
  const RegistrationForm({
    super.key,
    required this.onLoginTap,
    required this.onRegistrationSuccess,
    required this.authService,
  });

  final VoidCallback onLoginTap;
  final Future<void> Function(String email) onRegistrationSuccess;
  final AuthService authService;

  @override
  State<RegistrationForm> createState() => _RegistrationFormState();
}

class _RegistrationFormState extends State<RegistrationForm> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _businessController = TextEditingController();

  bool _isSubmitting = false;
  bool _obscurePassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _businessController.dispose();
    super.dispose();
  }

  Future<void> _submitRegistration() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() {
      _isSubmitting = true;
    });

    try {
      final email = _emailController.text.trim();
      await widget.authService.register(
        email: email,
        password: _passwordController.text,
        businessName: _businessController.text.trim(),
      );

      if (!mounted) {
        return;
      }

      await widget.onRegistrationSuccess(email);
    } on FirebaseAuthException catch (error) {
      if (!mounted) {
        return;
      }
      await showAppFeedbackDialog(
        context: context,
        title: 'Registration Failed',
        message: _firebaseErrorMessage(error),
        type: FeedbackDialogType.error,
      );
    } catch (error) {
      if (!mounted) {
        return;
      }
      await showAppFeedbackDialog(
        context: context,
        title: 'Registration Failed',
        message:
            'We could not create the account right now. Please try again.',
        type: FeedbackDialogType.error,
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      key: widget.key,
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Center(
          child: Text(
            'Register',
            style: theme.textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: const Color(0xFF4DA8DA),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Center(
          child: Text(
            'Create an owner account using your email address and password.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: const Color(0xFF6EBBE5),
            ),
            textAlign: TextAlign.center,
          ),
        ),
        const SizedBox(height: 24),
        Form(
          key: _formKey,
          child: Column(
            children: [
              TextFormField(
                controller: _emailController,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Email Address',
                  hintText: 'name@example.com',
                  prefixIcon: Icon(Icons.person_outline),
                ),
                validator: validateEmail,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _passwordController,
                obscureText: _obscurePassword,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: 'Password',
                  hintText: 'Create your password',
                  prefixIcon: const Icon(Icons.lock_outline),
                  suffixIcon: IconButton(
                    onPressed: () {
                      setState(() {
                        _obscurePassword = !_obscurePassword;
                      });
                    },
                    icon: Icon(
                      _obscurePassword
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                    ),
                  ),
                ),
                validator: validatePassword,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _businessController,
                textInputAction: TextInputAction.done,
                decoration: const InputDecoration(
                  labelText: 'Business / Organization Name',
                  hintText: 'Enter your business or organization name',
                  prefixIcon: Icon(Icons.business_outlined),
                ),
                validator: requiredField(
                  'Enter your business or organization name.',
                ),
                onFieldSubmitted: (_) => _submitRegistration(),
              ),
              const SizedBox(height: 20),
              Center(
                child: FilledButton(
                  onPressed: _isSubmitting ? null : _submitRegistration,
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF4DA8DA),
                    foregroundColor: Colors.white,
                    minimumSize: const Size(170, 48),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 28,
                      vertical: 14,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: _isSubmitting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Create Account'),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Center(
          child: Text.rich(
            TextSpan(
              text: 'Already have an account? ',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: const Color(0xFF6EBBE5),
              ),
              children: [
                TextSpan(
                  text: 'Login',
                  style: const TextStyle(
                    color: Color(0xFF4DA8DA),
                    fontWeight: FontWeight.w700,
                  ),
                  recognizer: TapGestureRecognizer()..onTap = widget.onLoginTap,
                ),
              ],
            ),
            textAlign: TextAlign.center,
          ),
        ),
      ],
    );
  }
}

String? validateEmail(String? value) {
  final input = value?.trim() ?? '';
  if (input.isEmpty) {
    return 'Enter your email address.';
  }

  final emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
  if (!emailPattern.hasMatch(input)) {
    return 'Enter a valid email address.';
  }
  return null;
}

String? validatePassword(String? value) {
  final password = value ?? '';
  if (password.isEmpty) {
    return 'Enter your password.';
  }
  if (password.length < 6) {
    return 'Password must be at least 6 characters.';
  }
  return null;
}

FormFieldValidator<String> requiredField(String message) {
  return (value) {
    final input = value?.trim() ?? '';
    if (input.isEmpty) {
      return message;
    }
    return null;
  };
}

String _firebaseErrorMessage(FirebaseAuthException error) {
  switch (error.code) {
    case 'invalid-credential':
    case 'wrong-password':
    case 'user-not-found':
      return 'The email or password is incorrect.';
    case 'email-already-in-use':
      return 'That email address is already registered.';
    case 'invalid-email':
      return 'That email address is not valid.';
    case 'weak-password':
      return 'Choose a stronger password with at least 6 characters.';
    case 'network-request-failed':
      return 'Network error. Check your internet connection and try again.';
    case 'account-disabled':
    case 'account-deleted':
      return error.message ?? 'This account is not available.';
    default:
      return error.message ?? 'Authentication failed.';
  }
}

class FirebaseSetupRequiredScreen extends StatelessWidget {
  const FirebaseSetupRequiredScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Container(
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x1F5DADE2),
                    blurRadius: 24,
                    offset: Offset(0, 12),
                  ),
                ],
              ),
              child: const Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Firebase still needs project values',
                    style: TextStyle(
                      color: Color(0xFF4DA8DA),
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  SizedBox(height: 16),
                  Text(
                    'This app is set up for Android and web, but Firebase configuration is still missing for the current platform.',
                    style: TextStyle(
                      color: Color(0xFF5C8EAD),
                      fontSize: 16,
                      height: 1.6,
                    ),
                  ),
                  SizedBox(height: 12),
                  Text(
                    'Check FIREBASE_SETUP.md in the project root and make sure you are running on Android or web with matching Firebase configuration.',
                    style: TextStyle(
                      color: Color(0xFF5C8EAD),
                      fontSize: 16,
                      height: 1.6,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class FirebaseSetupErrorScreen extends StatelessWidget {
  const FirebaseSetupErrorScreen({
    super.key,
    required this.message,
  });

  final String message;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Container(
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x1F5DADE2),
                    blurRadius: 24,
                    offset: Offset(0, 12),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Firebase initialization failed',
                    style: TextStyle(
                      color: Color(0xFF4DA8DA),
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    message,
                    style: const TextStyle(
                      color: Color(0xFF5C8EAD),
                      fontSize: 16,
                      height: 1.6,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
