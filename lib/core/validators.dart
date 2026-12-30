/// Use in any TextFormField: validator: Validators.required
class Validators {
  static String? required(String? value) =>
      (value == null || value.trim().isEmpty) ? 'This field is required' : null;

  static String? email(String? value) =>
      RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value?.trim() ?? '')
      ? null
      : 'Enter a valid email';

  static String? Function(String?) maxLength(int max) =>
      (value) =>
          (value?.length ?? 0) > max ? 'Use $max characters or fewer' : null;

  /// Run several validators; the first error wins.
  static String? Function(String?) all(List<String? Function(String?)> list) =>
      (value) {
        for (final validate in list) {
          final error = validate(value);
          if (error != null) return error;
        }
        return null;
      };
}
