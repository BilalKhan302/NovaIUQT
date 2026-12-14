import 'package:phone_numbers_parser/phone_numbers_parser.dart';

import '../../../../../../core/utils/json_parse.dart';
import '../../../../../../core/utils/validators.dart';

/// Temporary country catalog for the phone field.
/// Swap this list for a country API later without changing the picker UI.
/// Submitted values stay a dial code plus [Validators.normalizePhone].
class AuthCountry {
  const AuthCountry({
    required this.iso,
    required this.name,
    required this.dialCode,
    this.flagUrl,
    this.minLength = 7,
    this.maxLength = 15,
  });

  final String iso;
  final String name;
  final String dialCode;
  final String? flagUrl;
  final int minLength;
  final int maxLength;

  factory AuthCountry.fromJson(Map<String, dynamic> json) {
    return AuthCountry(
      iso: jsonString(json['country_code']) ?? '',
      name: jsonString(json['country_name']) ?? '',
      dialCode: jsonString(json['phone_code']) ?? '',
      flagUrl: jsonString(json['flag']),
    );
  }

  String get flagEmoji {
    if (iso.length != 2) return '🌐';
    return String.fromCharCodes(
      iso.toUpperCase().codeUnits.map((unit) => unit + 127397),
    );
  }
}

abstract final class AuthCountries {
  static const pakistan = AuthCountry(
    iso: 'PK',
    name: 'Pakistan',
    dialCode: '+92',
    minLength: 10,
    maxLength: 10,
  );

  static const all = <AuthCountry>[
    pakistan,
    AuthCountry(
      iso: 'CN',
      name: 'China',
      dialCode: '+86',
      minLength: 11,
      maxLength: 11,
    ),
    AuthCountry(
      iso: 'US',
      name: 'United States',
      dialCode: '+1',
      minLength: 10,
      maxLength: 10,
    ),
    AuthCountry(
      iso: 'CA',
      name: 'Canada',
      dialCode: '+1',
      minLength: 10,
      maxLength: 10,
    ),
    AuthCountry(
      iso: 'GB',
      name: 'United Kingdom',
      dialCode: '+44',
      minLength: 10,
      maxLength: 10,
    ),
    AuthCountry(
      iso: 'IN',
      name: 'India',
      dialCode: '+91',
      minLength: 10,
      maxLength: 10,
    ),
    AuthCountry(
      iso: 'AE',
      name: 'United Arab Emirates',
      dialCode: '+971',
      minLength: 9,
      maxLength: 9,
    ),
    AuthCountry(
      iso: 'SA',
      name: 'Saudi Arabia',
      dialCode: '+966',
      minLength: 9,
      maxLength: 9,
    ),
    AuthCountry(
      iso: 'AU',
      name: 'Australia',
      dialCode: '+61',
      minLength: 9,
      maxLength: 9,
    ),
    AuthCountry(
      iso: 'DE',
      name: 'Germany',
      dialCode: '+49',
      minLength: 10,
      maxLength: 11,
    ),
    AuthCountry(
      iso: 'FR',
      name: 'France',
      dialCode: '+33',
      minLength: 9,
      maxLength: 9,
    ),
    AuthCountry(
      iso: 'TR',
      name: 'Turkey',
      dialCode: '+90',
      minLength: 10,
      maxLength: 10,
    ),
    AuthCountry(
      iso: 'MY',
      name: 'Malaysia',
      dialCode: '+60',
      minLength: 9,
      maxLength: 10,
    ),
    AuthCountry(
      iso: 'ID',
      name: 'Indonesia',
      dialCode: '+62',
      minLength: 9,
      maxLength: 12,
    ),
    AuthCountry(
      iso: 'BD',
      name: 'Bangladesh',
      dialCode: '+880',
      minLength: 10,
      maxLength: 10,
    ),
    AuthCountry(
      iso: 'NG',
      name: 'Nigeria',
      dialCode: '+234',
      minLength: 10,
      maxLength: 10,
    ),
    AuthCountry(
      iso: 'ZA',
      name: 'South Africa',
      dialCode: '+27',
      minLength: 9,
      maxLength: 9,
    ),
    AuthCountry(
      iso: 'BR',
      name: 'Brazil',
      dialCode: '+55',
      minLength: 10,
      maxLength: 11,
    ),
    AuthCountry(
      iso: 'JP',
      name: 'Japan',
      dialCode: '+81',
      minLength: 10,
      maxLength: 10,
    ),
    AuthCountry(
      iso: 'KR',
      name: 'South Korea',
      dialCode: '+82',
      minLength: 9,
      maxLength: 10,
    ),
    AuthCountry(
      iso: 'SG',
      name: 'Singapore',
      dialCode: '+65',
      minLength: 8,
      maxLength: 8,
    ),
    AuthCountry(
      iso: 'QA',
      name: 'Qatar',
      dialCode: '+974',
      minLength: 8,
      maxLength: 8,
    ),
    AuthCountry(
      iso: 'KW',
      name: 'Kuwait',
      dialCode: '+965',
      minLength: 8,
      maxLength: 8,
    ),
    AuthCountry(
      iso: 'OM',
      name: 'Oman',
      dialCode: '+968',
      minLength: 8,
      maxLength: 8,
    ),
    AuthCountry(
      iso: 'EG',
      name: 'Egypt',
      dialCode: '+20',
      minLength: 10,
      maxLength: 10,
    ),
    AuthCountry(
      iso: 'PH',
      name: 'Philippines',
      dialCode: '+63',
      minLength: 10,
      maxLength: 10,
    ),
    AuthCountry(
      iso: 'TH',
      name: 'Thailand',
      dialCode: '+66',
      minLength: 9,
      maxLength: 9,
    ),
    AuthCountry(
      iso: 'VN',
      name: 'Vietnam',
      dialCode: '+84',
      minLength: 9,
      maxLength: 9,
    ),
    AuthCountry(
      iso: 'RU',
      name: 'Russia',
      dialCode: '+7',
      minLength: 10,
      maxLength: 10,
    ),
    AuthCountry(
      iso: 'IT',
      name: 'Italy',
      dialCode: '+39',
      minLength: 9,
      maxLength: 10,
    ),
    AuthCountry(
      iso: 'ES',
      name: 'Spain',
      dialCode: '+34',
      minLength: 9,
      maxLength: 9,
    ),
    AuthCountry(
      iso: 'NL',
      name: 'Netherlands',
      dialCode: '+31',
      minLength: 9,
      maxLength: 9,
    ),
    AuthCountry(
      iso: 'MX',
      name: 'Mexico',
      dialCode: '+52',
      minLength: 10,
      maxLength: 10,
    ),
  ];

  static AuthCountry resolve(String dialCode) {
    final code = dialCode.trim();
    for (final country in all) {
      if (country.dialCode == code) return country;
    }
    return AuthCountry(
      iso: '',
      name: code,
      dialCode: code,
      minLength: 7,
      maxLength: 15,
    );
  }

  static AuthCountry match(List<AuthCountry> countries, AuthCountry current) {
    for (final country in countries) {
      if (country.iso.isNotEmpty && country.iso == current.iso) return country;
    }
    for (final country in countries) {
      if (country.dialCode == current.dialCode) return country;
    }
    return current;
  }

  static bool isValidNumber(AuthCountry country, String raw) {
    final phone = Validators.normalizePhone(raw);
    if (!Validators.isPhone(phone)) return false;
    try {
      final iso = IsoCode.fromJson(country.iso);
      return PhoneNumber.parse(phone, destinationCountry: iso).isValid();
    } on Object {
      return phone.length >= country.minLength &&
          phone.length <= country.maxLength;
    }
  }
}
