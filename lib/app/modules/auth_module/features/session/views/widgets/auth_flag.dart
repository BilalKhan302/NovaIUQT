import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../models/auth_countries.dart';
import 'auth_assets.dart';

class AuthFlag extends StatelessWidget {
  const AuthFlag({required this.country, this.width = 26, super.key});

  final AuthCountry country;
  final double width;

  @override
  Widget build(BuildContext context) {
    final flagUrl = country.flagUrl;
    if (flagUrl != null && flagUrl.isNotEmpty) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(2),
        child: SvgPicture.network(
          flagUrl,
          width: width,
          height: width * 22 / 33,
          placeholderBuilder: (_) => Text(
            country.flagEmoji,
            style: TextStyle(fontSize: width * 0.85, height: 1),
          ),
          errorBuilder: (_, _, _) => Text(
            country.flagEmoji,
            style: TextStyle(fontSize: width * 0.85, height: 1),
          ),
        ),
      );
    }
    if (country.iso == 'PK') {
      return ClipRRect(
        borderRadius: BorderRadius.circular(2),
        child: SvgPicture.asset(
          AuthAssets.pakFlag,
          width: width,
          height: width * 22 / 33,
        ),
      );
    }
    return Text(
      country.flagEmoji,
      style: TextStyle(fontSize: width * 0.85, height: 1),
    );
  }
}
