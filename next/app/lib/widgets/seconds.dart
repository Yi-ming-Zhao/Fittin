/// One tick a second for everything that counts on the screen. All of it is drawn in the
/// same frame, so a screen with two clocks still draws once a second.
library;

import 'dart:async';

import 'package:flutter/widgets.dart';

class _Seconds extends ChangeNotifier {
  Timer? _timer;

  @override
  void addListener(VoidCallback listener) {
    super.addListener(listener);
    if (_timer == null) _next();
  }

  @override
  void removeListener(VoidCallback listener) {
    super.removeListener(listener);
    if (hasListeners) return;
    _timer?.cancel();
    _timer = null;
  }

  /// To the next whole second of the clock, and a little past it: a timer may come a
  /// moment early.
  void _next() {
    final left = 1000 - DateTime.now().millisecondsSinceEpoch % 1000;
    _timer = Timer(Duration(milliseconds: left + 10), () {
      _next();
      notifyListeners();
    });
  }
}

final _seconds = _Seconds();

/// Builds again on every whole second, in a layer of its own: nothing around it is drawn
/// again.
class EverySecond extends StatelessWidget {
  const EverySecond({super.key, required this.builder});

  final WidgetBuilder builder;

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: ListenableBuilder(listenable: _seconds, builder: (context, _) => builder(context)),
  );
}
