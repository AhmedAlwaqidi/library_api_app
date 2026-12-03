/// Client-side form field validators aligned with backend Swagger & Identity rules.
abstract final class Validators {
  static final RegExp _alphanumericRegex = RegExp(r'^[a-zA-Z0-9]+$');
  static final RegExp _emailRegex = RegExp(
    r'^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$',
  );

  static String? username(String? value, {bool alphanumericOnly = false}) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Username is required.';
    }
    if (trimmed.length < 3) {
      return 'Username must be at least 3 characters.';
    }
    if (alphanumericOnly && !_alphanumericRegex.hasMatch(trimmed)) {
      return 'Username can only contain letters and digits.';
    }
    return null;
  }

  static String? email(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Email is required.';
    }
    if (!_emailRegex.hasMatch(trimmed)) {
      return 'Enter a valid email address.';
    }
    return null;
  }

  static String? password(String? value, {int minLength = 1}) {
    final raw = value ?? '';
    if (raw.isEmpty) {
      return 'Password is required.';
    }
    if (raw.length < minLength) {
      return 'Password must be at least $minLength characters.';
    }
    return null;
  }

  static String? confirmPassword(String? value, String password) {
    final raw = value ?? '';
    if (raw.isEmpty) {
      return 'Please confirm your password.';
    }
    if (raw != password) {
      return 'Passwords do not match.';
    }
    return null;
  }

  static String? bookTitle(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Title is required.';
    }
    if (trimmed.length > 150) {
      return 'Title must be 150 characters or fewer.';
    }
    return null;
  }

  static String? bookAuthor(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Author is required.';
    }
    if (trimmed.length > 100) {
      return 'Author must be 100 characters or fewer.';
    }
    return null;
  }

  static String? publicationYear(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Publication year is required.';
    }
    final year = int.tryParse(trimmed);
    if (year == null) {
      return 'Enter a valid numeric year.';
    }
    final maxYear = DateTime.now().year + 5;
    if (year < 1 || year > maxYear) {
      return 'Enter a year between 1 and $maxYear.';
    }
    return null;
  }
}
