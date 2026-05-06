import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/security/secure_storage.dart';

class PinSetupScreen extends ConsumerStatefulWidget {
  const PinSetupScreen({super.key});

  @override
  ConsumerState<PinSetupScreen> createState() => _PinSetupScreenState();
}

class _PinSetupScreenState extends ConsumerState<PinSetupScreen> {
  String _pin = '';
  String _confirmPin = '';
  bool _confirming = false;
  String? _error;

  void _onDigit(String d) {
    setState(() {
      _error = null;
      if (!_confirming) {
        if (_pin.length < AppConstants.pinLength) {
          _pin += d;
          if (_pin.length == AppConstants.pinLength) _confirming = true;
        }
      } else {
        if (_confirmPin.length < AppConstants.pinLength) {
          _confirmPin += d;
          if (_confirmPin.length == AppConstants.pinLength) _save();
        }
      }
    });
  }

  void _onDelete() {
    setState(() {
      _error = null;
      if (_confirming) {
        if (_confirmPin.isEmpty) {
          _confirming = false;
          _confirmPin = '';
        } else {
          _confirmPin = _confirmPin.substring(0, _confirmPin.length - 1);
        }
      } else {
        if (_pin.isNotEmpty) _pin = _pin.substring(0, _pin.length - 1);
      }
    });
  }

  Future<void> _save() async {
    if (_pin == _confirmPin) {
      await SecureStorage.setPin(_pin);
      if (mounted) context.go('/home');
    } else {
      setState(() {
        _error = 'PINs do not match. Try again.';
        _confirmPin = '';
        _pin = '';
        _confirming = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentInput = _confirming ? _confirmPin : _pin;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 60),
            const Icon(Icons.lock_outline_rounded, size: 52, color: AppColors.primary),
            const SizedBox(height: 24),
            Text(
              _confirming ? 'Confirm your PIN' : 'Create a PIN',
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Text(
              _confirming ? 'Enter your PIN again to confirm' : 'This PIN protects your financial data',
              style: const TextStyle(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 40),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(AppConstants.pinLength, (i) {
                final filled = i < currentInput.length;
                return Container(
                  margin: const EdgeInsets.symmetric(horizontal: 8),
                  width: 18,
                  height: 18,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: filled ? AppColors.primary : Colors.transparent,
                    border: Border.all(
                      color: filled ? AppColors.primary : AppColors.textHint,
                      width: 2,
                    ),
                  ),
                );
              }),
            ),
            if (_error != null) ...[
              const SizedBox(height: 16),
              Text(_error!, style: const TextStyle(color: AppColors.expense, fontSize: 14)),
            ],
            const Spacer(),
            _Numpad(onDigit: _onDigit, onDelete: _onDelete),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }
}

class PinLockScreen extends ConsumerStatefulWidget {
  const PinLockScreen({super.key});

  @override
  ConsumerState<PinLockScreen> createState() => _PinLockScreenState();
}

class _PinLockScreenState extends ConsumerState<PinLockScreen> {
  String _input = '';
  String? _error;
  int _attempts = 0;

  void _onDigit(String d) {
    setState(() {
      _error = null;
      if (_input.length < AppConstants.pinLength) {
        _input += d;
        if (_input.length == AppConstants.pinLength) _verify();
      }
    });
  }

  void _onDelete() {
    setState(() {
      if (_input.isNotEmpty) _input = _input.substring(0, _input.length - 1);
    });
  }

  Future<void> _verify() async {
    final storedPin = await SecureStorage.getPin();
    if (_input == storedPin) {
      await SecureStorage.updateLastActive();
      if (mounted) context.go('/home');
    } else {
      _attempts++;
      setState(() {
        _error = _attempts >= 3
            ? 'Too many attempts. Please sign in again.'
            : 'Incorrect PIN. Try again.';
        _input = '';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 60),
            const Icon(Icons.lock_rounded, size: 52, color: AppColors.primary),
            const SizedBox(height: 24),
            const Text('Enter PIN', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            const Text('Enter your PIN to access MoneyTracker',
                style: TextStyle(color: AppColors.textSecondary)),
            const SizedBox(height: 40),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(AppConstants.pinLength, (i) {
                final filled = i < _input.length;
                return Container(
                  margin: const EdgeInsets.symmetric(horizontal: 8),
                  width: 18,
                  height: 18,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: filled ? AppColors.primary : Colors.transparent,
                    border: Border.all(
                      color: filled ? AppColors.primary : AppColors.textHint,
                      width: 2,
                    ),
                  ),
                );
              }),
            ),
            if (_error != null) ...[
              const SizedBox(height: 16),
              Text(_error!, style: const TextStyle(color: AppColors.expense, fontSize: 14)),
            ],
            const Spacer(),
            _Numpad(onDigit: _onDigit, onDelete: _onDelete),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }
}

class _Numpad extends StatelessWidget {
  final void Function(String) onDigit;
  final VoidCallback onDelete;

  const _Numpad({required this.onDigit, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    final digits = [
      ['1', '2', '3'],
      ['4', '5', '6'],
      ['7', '8', '9'],
      ['', '0', '<'],
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 48),
      child: Column(
        children: digits.map((row) {
          return Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: row.map((key) {
              if (key.isEmpty) return const SizedBox(width: 80, height: 72);
              return GestureDetector(
                onTap: () => key == '<' ? onDelete() : onDigit(key),
                child: Container(
                  width: 80,
                  height: 72,
                  margin: const EdgeInsets.symmetric(vertical: 6),
                  decoration: BoxDecoration(
                    color: AppColors.backgroundLight,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Center(
                    child: key == '<'
                        ? const Icon(Icons.backspace_outlined, color: AppColors.textPrimary)
                        : Text(key,
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            )),
                  ),
                ),
              );
            }).toList(),
          );
        }).toList(),
      ),
    );
  }
}
