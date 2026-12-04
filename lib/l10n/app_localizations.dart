import 'package:flutter/widgets.dart';

final ValueNotifier<bool> bangla = ValueNotifier<bool>(false);

abstract final class AppLocalizations {
  static const supportedLocales = [Locale('en'), Locale('bn')];

  static String text(String english, String bengali) =>
      bangla.value ? bengali : english;
}

String tr(String english, String bengali) =>
    AppLocalizations.text(english, bengali);
