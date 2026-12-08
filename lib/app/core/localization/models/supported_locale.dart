import 'package:flutter/material.dart';

enum SupportedLocale {
  english(Locale('en'), 'en', 'English'),
  chinese(Locale('zh', 'CN'), 'zh_CN', '简体中文');

  const SupportedLocale(this.locale, this.storageCode, this.nativeLabel);

  final Locale locale;
  final String storageCode;
  final String nativeLabel;

  static SupportedLocale fromCode(String? code) {
    if (code == 'zh' || code == 'zh_CN' || code == 'zh_Hans') {
      return SupportedLocale.chinese;
    }
    return SupportedLocale.english;
  }
}
