import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unistore/core/utils/app_localizations.dart';
import 'package:unistore/core/utils/validators.dart';

void main() {
  final l10n = AppLocalizations(const Locale('en'));

  group('Validators.name', () {
    test('rejects an empty or whitespace-only name', () {
      expect(Validators.name('', l10n), 'Please enter your name');
      expect(Validators.name('   ', l10n), 'Please enter your name');
    });

    test('rejects names shorter than three characters', () {
      expect(Validators.name('Al', l10n), 'Name must be at least 3 characters');
    });

    test('accepts a real student name', () {
      expect(Validators.name('Sara Alharbi', l10n), isNull);
    });
  });

  group('Validators.email', () {
    test('requires a value', () {
      expect(Validators.email(null, l10n), 'Please enter your email');
    });

    test('rejects malformed addresses the API would also refuse', () {
      for (final value in ['sara', 'sara@', 'sara@unistore', '@unistore.app']) {
        expect(Validators.email(value, l10n), 'Enter a valid email address', reason: value);
      }
    });

    test('accepts a campus address', () {
      expect(Validators.email(' student@unistore.app ', l10n), isNull);
    });
  });

  group('Validators.strongPassword', () {
    test('mirrors the Laravel Password rule: 8+, letters and digits', () {
      expect(Validators.strongPassword('', l10n), 'Please enter your password');
      expect(Validators.strongPassword('Password', l10n),
          'Use 8+ characters with letters and numbers');
      expect(Validators.strongPassword('12345678', l10n),
          'Use 8+ characters with letters and numbers');
      expect(Validators.strongPassword('Pass1', l10n),
          'Use 8+ characters with letters and numbers');
    });

    test('accepts a strong password', () {
      expect(Validators.strongPassword('Password123', l10n), isNull);
    });
  });

  group('Validators.confirmPassword', () {
    test('reports a mismatch', () {
      expect(Validators.confirmPassword('Password124', 'Password123', l10n),
          'Passwords do not match');
    });

    test('accepts an identical confirmation', () {
      expect(Validators.confirmPassword('Password123', 'Password123', l10n), isNull);
    });
  });

  group('Validators.otpCode', () {
    test('requires exactly six digits', () {
      expect(Validators.otpCode('', l10n), 'Please enter the verification code');
      expect(Validators.otpCode('123', l10n), 'The code must be 6 digits');
      expect(Validators.otpCode('12345a', l10n), 'The code must be 6 digits');
    });

    test('accepts a six-digit code', () {
      expect(Validators.otpCode('482913', l10n), isNull);
    });
  });
}