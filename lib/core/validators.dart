/// Form validators returning an error message, or null when valid.
abstract final class Validators {
  static final _email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]{2,}$');

  static String? required(String? value) =>
      value == null || value.trim().isEmpty ? 'Required' : null;

  static String? email(String? value) =>
      _email.hasMatch(value?.trim() ?? '') ? null : 'Enter a valid email';

  static String? password(String? value) =>
      (value?.length ?? 0) >= 8 ? null : 'Use at least 8 characters';

  static String? Function(String?) number({num? min, num? max}) => (value) {
    final parsed = num.tryParse(value?.trim().replaceAll(',', '') ?? '');
    if (parsed == null || !parsed.isFinite) return 'Enter a number';
    if (min != null && parsed < min) return 'Must be at least $min';
    if (max != null && parsed > max) return 'Must be at most $max';
    return null;
  };
}
