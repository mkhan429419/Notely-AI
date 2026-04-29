/// Shared auth-related form validation (keeps rules aligned with the API).
class AuthValidators {
  AuthValidators._();

  static String? email(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Enter your email';
    final emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
    if (!emailRegex.hasMatch(v)) return 'Enter a valid email';
    return null;
  }

  static String? password(String? value) {
    final v = value ?? '';
    if (v.isEmpty) return 'Enter your password';
    if (v.length < 8 || v.length > 128) {
      return 'Password must be 8–128 characters';
    }
    if (!RegExp(r'[A-Za-z]').hasMatch(v)) {
      return 'Include at least one letter';
    }
    if (!RegExp(r'[0-9]').hasMatch(v)) {
      return 'Include at least one number';
    }
    return null;
  }

  static String? nameOptional(String? value) {
    final v = value?.trim() ?? '';
    if (v.length > 120) return 'Name is too long';
    return null;
  }

  static String? confirmPassword(String? password, String? confirm) {
    if (confirm == null || confirm.isEmpty) return 'Confirm your password';
    if (password != confirm) return 'Passwords do not match';
    return null;
  }
}
