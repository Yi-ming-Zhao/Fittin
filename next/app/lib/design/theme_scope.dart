/// What the look of the app depends on: the palette (built-in or custom), the glass
/// opacity and the language. Kept in the device prefs of `lib/platform`, applied at once
/// when changed, and given to every widget below [DesignHost].
library;

import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import '../platform/platform.dart';
import 'palettes.dart';
import 'tokens.dart';
import 'typography.dart';

/// The appearance settings, persisted in [Device.prefs].
class DesignController extends ChangeNotifier {
  /// [forcedPalette] (a preview build's `?palette=`) is shown but never saved.
  DesignController(this._device, {String? forcedPalette}) : _forced = forcedPalette {
    final prefs = _device?.prefs ?? const {};
    final stored = prefs[prefPalette];
    // The alpha kept only light or dark: light becomes the light palette.
    _palette = stored is String
        ? stored
        : (prefs['theme'] == 'light'
              ? FittinPaletteId.porcelainInk.storageKey
              : FittinPaletteRegistry.defaultId.storageKey);
    final glass = prefs[prefGlass];
    _glass = glass is num
        ? glass.toDouble().clamp(Glass.minOpacity, Glass.maxOpacity)
        : Glass.defaultOpacity;
    _customs = _readCustoms(prefs[prefCustoms]);
  }

  static const prefPalette = 'palette';
  static const prefGlass = 'glassOpacity';
  static const prefCustoms = 'customPalettes';

  final Device? _device;
  final String? _forced;
  late String _palette;
  late double _glass;
  late List<CustomThemePalette> _customs;

  /// The stored key: a built-in storage key or a custom palette's id.
  String get paletteKey => _forced ?? _palette;
  double get glassOpacity => _glass;
  List<CustomThemePalette> get customPalettes => List.unmodifiable(_customs);

  /// The roles of the chosen palette; the default when it is unknown or broken.
  FittinTheme get theme => resolve(paletteKey, _customs);

  static FittinTheme resolve(String key, List<CustomThemePalette> customs) {
    final builtIn = FittinPaletteRegistry.tryDecode(key);
    if (builtIn != null) return FittinPaletteRegistry.themeOf(builtIn);
    for (final custom in customs) {
      if (custom.id == key) {
        try {
          return themeFromCustomPalette(custom);
        } on FormatException {
          break;
        }
      }
    }
    return FittinPaletteRegistry.themeOf(FittinPaletteRegistry.defaultId);
  }

  void setPalette(FittinPaletteId id) => _setKey(id.storageKey);

  /// Adds or replaces [palette] and chooses it.
  void setCustomPalette(CustomThemePalette palette) {
    _customs = [
      for (final custom in _customs)
        if (custom.id != palette.id) custom,
      palette,
    ];
    _device?.prefs[prefCustoms] = [for (final custom in _customs) custom.toJson()];
    _setKey(palette.id);
  }

  void removeCustomPalette(String id) {
    _customs = [
      for (final custom in _customs)
        if (custom.id != id) custom,
    ];
    _device?.prefs[prefCustoms] = [for (final custom in _customs) custom.toJson()];
    if (_palette == id) {
      _setKey(FittinPaletteRegistry.defaultId.storageKey);
    } else {
      _save();
      notifyListeners();
    }
  }

  void setGlassOpacity(double value) {
    final clamped = value.clamp(Glass.minOpacity, Glass.maxOpacity).toDouble();
    if (clamped == _glass) return;
    _glass = clamped;
    _device?.prefs[prefGlass] = clamped;
    _save();
    notifyListeners();
  }

  void _setKey(String key) {
    _palette = key;
    _device?.prefs[prefPalette] = key;
    _save();
    notifyListeners();
  }

  void _save() => _device?.savePrefs();

  static List<CustomThemePalette> _readCustoms(Object? stored) {
    final list = stored is String ? _tryJson(stored) : stored;
    if (list is! List) return [];
    final customs = <CustomThemePalette>[];
    for (final entry in list) {
      if (entry is! Map) continue;
      try {
        customs.add(CustomThemePalette.fromJson(entry.cast<String, dynamic>()));
      } on Object {
        // A broken palette is left out; the others stay.
      }
    }
    return customs;
  }

  static Object? _tryJson(String text) {
    try {
      return jsonDecode(text);
    } on FormatException {
      return null;
    }
  }
}

/// Everything a component reads: roles, type, glass and language.
@immutable
class DesignData {
  DesignData({
    required this.tokens,
    required this.language,
    this.glassOpacity = Glass.defaultOpacity,
    this.controller,
  }) : type = FittinType.of(tokens, language: language);

  final FittinTheme tokens;
  final FittinType type;
  final String language;
  final double glassOpacity;
  final DesignController? controller;

  bool get zh => language == 'zh';

  static final fallback = DesignData(
    tokens: FittinPaletteRegistry.themeOf(FittinPaletteRegistry.defaultId),
    language: 'en',
  );

  @override
  bool operator ==(Object other) =>
      other is DesignData &&
      identical(other.tokens, tokens) &&
      other.language == language &&
      other.glassOpacity == glassOpacity &&
      identical(other.controller, controller);

  @override
  int get hashCode => Object.hash(tokens, language, glassOpacity, controller);
}

class DesignScope extends InheritedWidget {
  const DesignScope({super.key, required this.data, required super.child});

  final DesignData data;

  static DesignData of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<DesignScope>()?.data ?? DesignData.fallback;

  @override
  bool updateShouldNotify(DesignScope oldWidget) => oldWidget.data != data;
}

/// Listens to [controller] and puts the design of [language] above [child].
class DesignHost extends StatelessWidget {
  const DesignHost({
    super.key,
    required this.controller,
    required this.language,
    required this.child,
  });

  final DesignController controller;
  final String language;
  final Widget child;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, child) => DesignScope(
      data: DesignData(
        tokens: controller.theme,
        language: language,
        glassOpacity: controller.glassOpacity,
        controller: controller,
      ),
      child: child!,
    ),
    child: child,
  );
}

extension DesignOf on BuildContext {
  DesignData get design => DesignScope.of(this);
  FittinTheme get tokens => DesignScope.of(this).tokens;
  FittinType get type => DesignScope.of(this).type;
}
