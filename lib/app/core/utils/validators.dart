abstract final class Validators {
  static final _countryCode = RegExp(r'^\+\d{1,4}$');
  static final _username = RegExp(r'^[a-z0-9_]{3,30}$');
  static final _email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  static final _cloudinary = RegExp(
    r'^https://([a-z0-9-]+\.)?cloudinary\.com/.+',
    caseSensitive: false,
  );

  static String normalizePhone(String raw) {
    final digits = raw.replaceAll(RegExp(r'\D'), '');
    return digits.replaceFirst(RegExp(r'^0+'), '');
  }

  static bool isPhone(String raw) {
    final phone = normalizePhone(raw);
    return phone.length >= 7 && phone.length <= 15;
  }

  static bool isCountryCode(String raw) {
    return _countryCode.hasMatch(raw.trim());
  }

  static bool isOtp(String raw) => RegExp(r'^\d{6}$').hasMatch(raw.trim());

  static bool isUsername(String raw) => _username.hasMatch(raw.trim());

  static bool isEmail(String raw) => _email.hasMatch(raw.trim());

  static bool isProfileImageUrl(String raw) {
    final value = raw.trim();
    if (value.isEmpty) return true;
    return _cloudinary.hasMatch(value);
  }

  static bool isMessageContent(String raw) {
    final value = raw.trim();
    return value.isNotEmpty && value.length <= 5000;
  }
}
