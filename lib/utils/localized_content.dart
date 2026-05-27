import 'package:flutter/widgets.dart';

import '../services/app_localizations.dart';

class LocalizedContent {
  LocalizedContent._();

  static String text(
    BuildContext context,
    Map<String, dynamic> data,
    String field, {
    String fallback = '',
  }) {
    final String localeCode = Localizations.localeOf(context).languageCode;
    final dynamic translations = data['${field}Translations'];

    if (translations is Map) {
      final dynamic localized = translations[localeCode];
      if (localized != null && localized.toString().trim().isNotEmpty) {
        return localized.toString();
      }
    }

    final String value = (data[field] ?? fallback).toString();
    final String translated = context.tr(value);
    return translated == value ? value : translated;
  }

  static String ingredientName(
    BuildContext context,
    Map<String, dynamic> ingredient,
  ) {
    return text(context, ingredient, 'name');
  }

  static String rawName(BuildContext context, String value) {
    final String translated = context.tr(value);
    return translated == value ? value : translated;
  }
}
