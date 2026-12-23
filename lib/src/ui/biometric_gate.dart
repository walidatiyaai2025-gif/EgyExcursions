import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/biometric_service.dart';
import '../state/app_state.dart';
import '../theme.dart';

class BiometricGate extends StatefulWidget {
  final Widget child;
  const BiometricGate({super.key, required this.child});

  @override
  State<BiometricGate> createState() => _BiometricGateState();
}

class _BiometricGateState extends State<BiometricGate>
    with WidgetsBindingObserver {
  bool _checking = true;
  bool _started = false;
  void _start() {
    if (!mounted || _started) return;
    _started = true;
    context.read<AppState>().bootstrap();
  }

  bool _unlocked = false;
  bool _authenticating = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _check());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && !_unlocked && !_authenticating) {
      _check();
    }
  }

  Future<void> _check() async {
    if (_authenticating || !mounted) return;
    _authenticating = true;
    final enabled = await BiometricService.isEnabled();
    final hasSession = await BiometricService.hasActiveSession();
    if (!mounted) return;
    if (!enabled || !hasSession) {
      _start();
      if (mounted) {
        setState(() {
          _checking = false;
          _authenticating = false;
          _unlocked = true;
        });
      }
      return;
    }
    setState(() {
      _checking = false;
      _authenticating = true;
    });
    final success = await BiometricService.authenticate();
    if (success) _start();
    if (mounted) {
      setState(() {
        _authenticating = false;
        _unlocked = success;
      });
    }
  }

  Future<void> _usePassword() async {
    await context.read<AppState>().signOut();
    _start();
    if (mounted) setState(() => _unlocked = true);
  }

  @override
  Widget build(BuildContext context) {
    if (_unlocked) return widget.child;
    if (_checking) {
      return const Scaffold(
        backgroundColor: AppColors.deepNavy,
        body: Center(child: CircularProgressIndicator(color: AppColors.gold)),
      );
    }
    return Scaffold(
      backgroundColor: AppColors.cream,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Image.asset('assets/images/logo.png', height: 92),
                const SizedBox(height: 32),
                const Icon(Icons.fingerprint, size: 82, color: AppColors.gold),
                const SizedBox(height: 18),
                const Text(
                  'Biometric sign-in',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                    color: AppColors.navy,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Confirm your device biometrics to open your saved account.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.muted, fontSize: 16),
                ),
                const SizedBox(height: 28),
                FilledButton.icon(
                  onPressed: _checking || _authenticating ? null : _check,
                  icon: const Icon(Icons.fingerprint),
                  label: Text(_authenticating ? 'Checking…' : 'Try again'),
                ),
                TextButton(
                  onPressed: _checking || _authenticating ? null : _usePassword,
                  child: const Text('Use email and password instead'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
