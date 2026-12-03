import 'package:cobrago_driver/core/l10n/generated/app_localizations.dart';
import 'package:flutter/widgets.dart';

/// Every user-visible string comes from the ARB (`ARCHITECTURE.md` section 6).
extension AppLocalizationsX on BuildContext {
  /// The generated localizations for the current locale.
  AppLocalizations get l10n => AppLocalizations.of(this);
}
