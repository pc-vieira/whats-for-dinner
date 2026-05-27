import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/locale_provider.dart';
import '../services/app_localizations.dart';

class LanguagePickerScreen extends StatelessWidget {
  const LanguagePickerScreen({super.key});

  static const List<Language> languages = <Language>[
    Language('en', '🇬🇧', 'English', 'English'),
    Language('pt', '🇵🇹', 'Português', 'Português'),
    Language('uk', '🇺🇦', 'Українська', 'Українська'),
  ];

  @override
  Widget build(BuildContext context) {
    final LocaleProvider localeProvider = context.watch<LocaleProvider>();
    final String currentCode = localeProvider.locale.languageCode;

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('language'))),
      body: ListView.separated(
        padding: const EdgeInsets.all(20),
        itemCount: languages.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (BuildContext context, int index) {
          final Language lang = languages[index];
          final bool selected = lang.code == currentCode;

          return Material(
            color: selected
                ? Theme.of(context).colorScheme.primary.withAlpha(20)
                : Theme.of(context).cardTheme.color,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () {
                localeProvider.setLocale(lang.code);
                Navigator.pop(context);
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                child: Row(
                  children: <Widget>[
                    Text(lang.flag, style: const TextStyle(fontSize: 28)),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            lang.nativeName,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            lang.name,
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (selected)
                      Icon(
                        Icons.check_circle,
                        color: Theme.of(context).colorScheme.primary,
                        size: 24,
                      ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class Language {
  const Language(this.code, this.flag, this.name, this.nativeName);

  final String code;
  final String flag;
  final String name;
  final String nativeName;
}
