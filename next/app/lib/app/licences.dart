/// The licences of the bundled fonts, next to those of the packages (Me > About).
library;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;

const _fonts = {
  'Fraunces': 'OFL-Fraunces.txt',
  'Inter': 'OFL-Inter.txt',
  'Instrument Sans': 'OFL-InstrumentSans.txt',
  'Instrument Serif': 'OFL-InstrumentSerif.txt',
  'JetBrains Mono': 'OFL-JetBrainsMono.txt',
  'Noto Sans SC': 'OFL-NotoSansSC.txt',
};

void addFontLicences() => LicenseRegistry.addLicense(() async* {
  for (final MapEntry(key: name, value: file) in _fonts.entries) {
    yield LicenseEntryWithLineBreaks([name], await rootBundle.loadString('assets/fonts/$file'));
  }
});
