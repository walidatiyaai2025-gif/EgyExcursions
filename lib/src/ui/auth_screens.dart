import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/api_service.dart';
import '../services/biometric_service.dart';
import '../state/app_state.dart';
import '../theme.dart';
import 'guide_screens.dart';
import 'account_privacy.dart';
import 'vehicle_partner_screens.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final email = TextEditingController();
  final password = TextEditingController();
  bool busy = false;
  bool rememberMe = true;
  bool biometricReady = false;
  String? error;

  @override
  void initState() {
    super.initState();
    _loadSavedSignIn();
  }

  Future<void> _loadSavedSignIn() async {
    final remember = await BiometricService.rememberMe();
    final enabled = await BiometricService.isEnabled();
    final saved =
        remember && enabled && await BiometricService.hasSavedCredentials();
    if (mounted) {
      setState(() {
        rememberMe = remember;
        biometricReady = remember && enabled && saved;
      });
    }
  }

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(),
    body: SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Image.asset('assets/images/logo.png', height: 90),
          const SizedBox(height: 30),
          const Text(
            'Welcome back',
            style: TextStyle(
              fontSize: 34,
              fontWeight: FontWeight.w900,
              color: AppColors.navy,
            ),
          ),
          const Text(
            'Sign in to manage your journeys.',
            style: TextStyle(color: AppColors.muted),
          ),
          const SizedBox(height: 26),
          TextField(
            controller: email,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(labelText: 'Email'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: password,
            obscureText: true,
            decoration: const InputDecoration(labelText: 'Password'),
          ),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            value: rememberMe,
            controlAffinity: ListTileControlAffinity.leading,
            title: const Text('Remember me'),
            subtitle: const Text(
              'Keep this account available for biometric sign-in.',
            ),
            onChanged: busy
                ? null
                : (value) => setState(() => rememberMe = value ?? true),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ForgotPasswordScreen()),
              ),
              child: const Text('Forgot password?'),
            ),
          ),
          if (error != null)
            Text(error!, style: const TextStyle(color: Colors.red)),
          FilledButton(
            onPressed: busy ? null : submit,
            child: Padding(
              padding: const EdgeInsets.all(15),
              child: Text(busy ? 'Signing in…' : 'Sign in'),
            ),
          ),
          if (biometricReady) ...[
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: busy ? null : signInWithFingerprint,
              icon: const Icon(Icons.fingerprint),
              label: const Padding(
                padding: EdgeInsets.all(13),
                child: Text('Sign in with biometrics'),
              ),
            ),
          ],
          const SizedBox(height: 10),
          OutlinedButton(
            onPressed: () => Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (_) => const RegisterScreen()),
            ),
            child: const Text('Create customer or company account'),
          ),
          const PrivacyLink(),
          TextButton.icon(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const GuideRegistrationScreen(),
              ),
            ),
            icon: const Icon(Icons.badge_outlined),
            label: const Text('Apply as a tour guide'),
          ),
          TextButton.icon(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const VehiclePartnerRegistrationScreen(),
              ),
            ),
            icon: const Icon(Icons.directions_car_outlined),
            label: const Text('Join as a vehicle partner'),
          ),
        ],
      ),
    ),
  );

  Future<void> submit() async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await context.read<AppState>().signIn(email.text.trim(), password.text);
      if (!mounted) return;
      await BiometricService.setRememberMe(rememberMe);
      await BiometricService.setEnabled(false);
      await BiometricService.clearSavedCredentials();
      if (rememberMe && mounted) {
        if (BiometricService.temporarySession) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Signed in for this session. Secure storage is unavailable on this device.',
              ),
            ),
          );
        } else {
          await _offerBiometricSignIn();
        }
      }
      if (mounted) Navigator.pop(context);
    } catch (exception) {
      if (mounted) setState(() => error = '$exception');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> signInWithFingerprint() async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final verified = await BiometricService.authenticate(
        reason: 'Use your device biometrics to sign in to Egy Excursions',
      );
      if (!verified) return;
      final credentials = await BiometricService.readCredentials();
      if (credentials == null) {
        await BiometricService.setEnabled(false);
        throw Exception(
          'Saved sign-in details are unavailable. Sign in with your password once.',
        );
      }
      if (!mounted) return;
      await context.read<AppState>().signIn(
        credentials['email']!,
        credentials['password']!,
      );
      if (mounted) Navigator.pop(context);
    } catch (exception) {
      if (mounted) setState(() => error = '$exception');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _offerBiometricSignIn() async {
    if (!await BiometricService.isAvailable() ||
        await BiometricService.isEnabled() ||
        !mounted) {
      return;
    }
    final enable = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(Icons.fingerprint, size: 48, color: AppColors.gold),
        title: const Text('Enable biometric sign-in?'),
        content: const Text(
          'Save your sign-in details in secure storage on this device and unlock them using Face ID, Touch ID or another supported biometric method.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Not now'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Enable'),
          ),
        ],
      ),
    );
    if (enable != true) return;
    final verified = await BiometricService.authenticate(
      reason: 'Confirm to enable biometric sign-in',
    );
    if (verified && mounted) {
      final saved = await BiometricService.saveCredentials(
        email.text.trim(),
        password.text,
      );
      if (!saved) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Biometric sign-in could not be enabled. Please use your password.',
              ),
            ),
          );
        }
        return;
      }
      await BiometricService.setEnabled(true);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Biometric sign-in is enabled.')),
        );
      }
    }
  }
}

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});
  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final email = TextEditingController();
  String? message;
  bool busy = false;

  @override
  void dispose() {
    email.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Reset password')),
    body: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Enter your account email and we will send reset instructions.',
            style: TextStyle(fontSize: 18),
          ),
          const SizedBox(height: 24),
          TextField(
            controller: email,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(labelText: 'Email'),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: busy ? null : submit,
            child: Text(busy ? 'Sending…' : 'Send reset link'),
          ),
          if (message != null)
            Padding(
              padding: const EdgeInsets.only(top: 18),
              child: Text(
                message!,
                style: const TextStyle(color: AppColors.success),
              ),
            ),
        ],
      ),
    ),
  );

  Future<void> submit() async {
    setState(() => busy = true);
    try {
      message = await ApiService().forgotPassword(email.text.trim());
    } catch (exception) {
      message = '$exception';
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }
}

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});
  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final name = TextEditingController();
  final email = TextEditingController();
  final phone = TextEditingController();
  final password = TextEditingController();
  final company = TextEditingController();
  final license = TextEditingController();
  String type = 'customer';
  bool busy = false;
  String? error;

  @override
  void dispose() {
    for (final controller in [name, email, phone, password, company, license]) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Create account')),
    body: SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(
                value: 'customer',
                label: Text('Traveler'),
                icon: Icon(Icons.person),
              ),
              ButtonSegment(
                value: 'provider',
                label: Text('Tour company'),
                icon: Icon(Icons.business),
              ),
            ],
            selected: {type},
            onSelectionChanged: (selection) =>
                setState(() => type = selection.first),
          ),
          const SizedBox(height: 20),
          const PrivacyLink(),
          _field(name, 'Full name'),
          _field(email, 'Email'),
          _field(phone, 'Phone / WhatsApp'),
          _field(password, 'Password (8+ characters)', secret: true),
          if (type == 'provider') ...[
            _field(company, 'Company name'),
            _field(license, 'Tourism license number'),
          ],
          if (error != null)
            Text(error!, style: const TextStyle(color: Colors.red)),
          FilledButton(
            onPressed: busy ? null : submit,
            child: Padding(
              padding: const EdgeInsets.all(15),
              child: Text(busy ? 'Creating…' : 'Create account'),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _field(
    TextEditingController controller,
    String label, {
    bool secret = false,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TextField(
      controller: controller,
      obscureText: secret,
      decoration: InputDecoration(labelText: label),
    ),
  );

  Future<void> submit() async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final user = await ApiService().register({
        'name': name.text,
        'email': email.text.trim(),
        'password': password.text,
        'phone': phone.text,
        'country': 'EG',
        'account_type': type,
        'company': company.text,
        'license': license.text,
      });
      if (mounted) {
        context.read<AppState>().setRegisteredUser(user);
        Navigator.pop(context);
      }
    } catch (exception) {
      if (mounted) setState(() => error = '$exception');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }
}
