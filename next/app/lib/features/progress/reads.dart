/// Reading an answer of the core for a page: once when it opens, and again when something
/// in the app changed it (a corrected workout, a deleted run, another unit). While it is read again the
/// old answer stays, so nothing jumps.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/state.dart';
import '../../bridge/core.dart';

mixin Reads<T extends Object, W extends StatefulWidget> on State<W> {
  T? answer;
  bool failed = false;
  (int, int)? _version;
  int _asked = 0;

  Future<T> ask(Core core);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final version = (context.app.homeVersion, context.app.bodyVersion);
    if (version == _version) return;
    _version = version;
    read();
  }

  Future<void> read() async {
    final app = context.appRead;
    // Only the last question counts: the lifter may have chosen something else meanwhile.
    final number = ++_asked;
    if (failed) setState(() => failed = false);
    final got = await app.attempt(() => ask(app.core));
    if (!mounted || number != _asked) return;
    setState(() {
      answer = got ?? answer;
      failed = got == null && answer == null;
    });
  }
}
