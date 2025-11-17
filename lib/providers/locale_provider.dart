// lib/providers/locale_provider.dart
import 'package:flutter/material.dart';
import 'package:final_project/generated/app_localizations.dart';
class LocaleProvider with ChangeNotifier {
  Locale _locale = const Locale('en'); // Ngôn ngữ mặc định là Tiếng Anh

  Locale get locale => _locale;

  void setLocale(Locale locale) {
    // Chỉ chấp nhận các ngôn ngữ được hỗ trợ
    if (!AppLocalizations.supportedLocales.contains(locale)) return;

    _locale = locale;
    notifyListeners();
  }
}