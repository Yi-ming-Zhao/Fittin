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

/// Where the choices are kept for good: the core. The prefs only have a copy, so that the
/// app starts in the right colours before the core has answered.
abstract interface class LookStore {
  void palette(String key);
  void glass(double opacity);
}

/// The appearance settings. A change shows at once and goes to [store].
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
  static const _prefKept = 'lookInCore';

  final Device? _device;
  final String? _forced;
  LookStore? store;
  late String _palette;
  late double _glass;
  late List<CustomThemePalette> _customs;

  /// The stored key: a built-in storage key or a custom palette's id.
  String get paletteKey => _forced ?? _palette;

  /// What the lifter chose, also while a preview shows another one.
  String get chosenKey => _palette;
  double get glassOpacity => _glass;
  List<CustomThemePalette> get customPalettes => List.unmodifiable(_customs);

  /// Whether this device has a choice from before the core kept them (the alpha).
  bool get chosenHere => _device?.prefs[prefPalette] is String && _device?.prefs[_prefKept] != true;

  /// The roles of the chosen palette; the default when it is unknown.
  FittinTheme get theme {
    final builtIn = FittinPaletteRegistry.tryDecode(paletteKey);
    if (builtIn != null) return FittinPaletteRegistry.themeOf(builtIn);
    for (final custom in _customs) {
      if (custom.id == paletteKey) return themeOf(custom);
    }
    return FittinPaletteRegistry.themeOf(FittinPaletteRegistry.defaultId);
  }

  /// The roles of a palette the lifter made: mixed once, so that a screen that is drawn
  /// again does not get a new look every time.
  FittinTheme themeOf(CustomThemePalette palette) =>
      _made[palette] ??= themeFromCustomPalette(palette);
  final _made = Expando<FittinTheme>();

  /// Chooses a palette of the app or of the lifter by its key.
  void setPalette(String key) {
    if (key == _palette) return;
    _palette = key;
    _changed();
    store?.palette(key);
  }

  /// While the slider moves, [done] is false: only the end is kept in the core.
  void setGlassOpacity(double value, {bool done = true}) {
    final clamped = value.clamp(Glass.minOpacity, Glass.maxOpacity).toDouble();
    if (clamped != _glass) {
      _glass = clamped;
      _changed();
    }
    if (done) store?.glass(clamped);
  }

  /// What the core has: after a start, a restore, or a change of the lifter's palettes.
  /// Nothing chosen is the first palette and the usual glass.
  void adopt({String? palette, double? glass, required List<CustomThemePalette> customs}) {
    _palette = palette ?? FittinPaletteRegistry.defaultId.storageKey;
    _glass = (glass ?? Glass.defaultOpacity).clamp(Glass.minOpacity, Glass.maxOpacity).toDouble();
    _customs = customs;
    _device?.prefs[_prefKept] = true;
    _changed();
  }

  void _changed() {
    _device?.prefs[prefPalette] = _palette;
    _device?.prefs[prefGlass] = _glass;
    _device?.prefs[prefCustoms] = [for (final custom in _customs) custom.toJson()];
    _device?.savePrefs();
    notifyListeners();
  }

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
