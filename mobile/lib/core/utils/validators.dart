import '../../core/utils/app_localizations.dart';

/// Field validators shared by every auth form, with localised messages.
abstract final class Validators {
  static String? name(String? value, AppLocalizations l10n) {
    final text = value?.trim() ?? '';

    if (text.isEmpty) return l10n.errNameRequired;
    if (text.length < 3) return l10n.errNameShort;

    return null;
  }

  static String? email(String? value, AppLocalizations l10n) {
    final text = value?.trim() ?? '';

    if (text.isEmpty) return l10n.errEmailRequired;

    final pattern = RegExp(r'^[\w.+\-]+@[\w\-]+\.[\w.\-]{2,}$');
    if (!pattern.hasMatch(text)) return l10n.errEmailInvalid;

    return null;
  }

  static String? passwordPresence(String? value, AppLocalizations l10n) {
    if ((value ?? '').isEmpty) return l10n.errPasswordRequired;
    return null;
  }

  /// Minimum 8 characters with at least one letter and one digit — mirrors the
  /// `Password::min(8)->letters()->numbers()` rule enforced by the API.
  static String? strongPassword(String? value, AppLocalizations l10n) {
    final text = value ?? '';

    if (text.isEmpty) return l10n.errPasswordRequired;

    final hasLetter = RegExp(r'[A-Za-z]').hasMatch(text);
    final hasDigit = RegExp(r'\d').hasMatch(text);

    if (text.length < 8 || !hasLetter || !hasDigit) return l10n.errPasswordWeak;

    return null;
  }

  static String? confirmPassword(String? value, String original, AppLocalizations l10n) {
    if ((value ?? '').isEmpty) return l10n.errPasswordRequired;
    if (value != original) return l10n.errPasswordMismatch;

    return null;
  }

  static String? otpCode(String? value, AppLocalizations l10n) {
    final text = (value ?? '').trim();

    if (text.isEmpty) return l10n.errCodeRequired;
    if (!RegExp(r'^\d{6}$').hasMatch(text)) return l10n.errCodeLength;

    return null;
  }
}