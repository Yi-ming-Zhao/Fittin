/// The short questions of Me: the name, how sets are logged, what happens when a rest is
/// over.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import 'me_strings.dart';
import 'me_widgets.dart';

// ---- The name ----

Future<void> showNameSheet(BuildContext context) => showFittinSheet<void>(
  context,
  title: context.appRead.s.ms('nameTitle'),
  builder: (_) => const _NameForm(),
);

class _NameForm extends StatefulWidget {
  const _NameForm();

  @override
  State<_NameForm> createState() => _NameFormState();
}

class _NameFormState extends State<_NameForm> {
  late final _name = TextEditingController(text: context.appRead.settings?.displayName ?? '');

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save(String name) async {
    final app = context.appRead;
    final done = await app.change(() => app.core.setDisplayName(name.trim()));
    if (done && mounted) Navigator.of(context).pop();
    // The greeting of the first screen has the name.
    if (done) await app.refreshHome();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final had = context.app.settings?.displayName != null;
    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(s.ms('nameBody'), style: context.type.body.copyWith(color: context.tokens.fgDim)),
          const SizedBox(height: Space.x4),
          TextField(
            key: const Key('name-field'),
            controller: _name,
            autofocus: true,
            maxLength: 40,
            textCapitalization: TextCapitalization.words,
            style: context.type.body,
            decoration: InputDecoration(hintText: s.ms('nameHint'), counterText: ''),
            onSubmitted: _save,
          ),
          const SizedBox(height: Space.x5),
          PrimaryButton(
            key: const Key('name-save'),
            label: s.ms('save'),
            onPressed: () => _save(_name.text),
          ),
          if (had) ...[
            const SizedBox(height: Space.x1),
            Center(
              child: TextAction(label: s.ms('removeName'), onPressed: () => _save('')),
            ),
          ],
        ],
      ),
    );
  }
}

// ---- Logging ----

Future<void> showLoggingSheet(BuildContext context) => showFittinSheet<void>(
  context,
  title: context.appRead.s.ms('logging'),
  builder: (context) {
    final app = context.app;
    final s = app.s;
    void choose(LoggingMode mode) {
      app.setLogging(mode);
      Navigator.of(context).pop();
    }

    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ChoiceTile(
            key: const Key('logging-cards'),
            title: s.ms('cards'),
            sub: s.ms('cardsSub'),
            leading: const _LoggingPicture(list: false),
            selected: !app.logsInList,
            onTap: () => choose(const LoggingModeCards()),
          ),
          const SizedBox(height: Space.cardGap),
          ChoiceTile(
            key: const Key('logging-list'),
            title: s.ms('list'),
            sub: s.ms('listSub'),
            leading: const _LoggingPicture(list: true),
            selected: app.logsInList,
            onTap: () => choose(const LoggingModeList()),
          ),
        ],
      ),
    );
  },
);

/// The session in small: a stack of cards, or rows with a dock.
class _LoggingPicture extends StatelessWidget {
  const _LoggingPicture({required this.list});

  final bool list;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: const Size(48, 72),
    painter: _LoggingPainter(context.tokens, list: list),
  );
}

class _LoggingPainter extends CustomPainter {
  _LoggingPainter(this.t, {required this.list});

  final FittinTheme t;
  final bool list;

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = t.borderHi
      ..style = PaintingStyle.stroke;
    final ink = Paint()..color = t.fgFaint;
    final accent = Paint()..color = t.accent;
    RRect box(double l, double top, double r, double b, double radius) =>
        RRect.fromLTRBR(l, top, r, b, Radius.circular(radius));
    canvas.drawRRect(box(0.5, 0.5, size.width - 0.5, size.height - 0.5, 8), line);
    if (list) {
      for (var row = 0; row < 4; row++) {
        final top = 9.0 + row * 9;
        final paint = row == 1 ? accent : ink;
        canvas
          ..drawRRect(box(7, top, 26, top + 3, 1.5), paint)
          ..drawRRect(box(34, top, 41, top + 3, 1.5), paint);
      }
      canvas
        ..drawLine(Offset(0, size.height - 21), Offset(size.width, size.height - 21), line)
        ..drawRRect(box(7, size.height - 15, 41, size.height - 7, 4), accent);
      return;
    }
    // Two cards behind the current one.
    canvas
      ..drawRRect(box(13, 56, 35, 65, 4), Paint()..color = t.fg.withValues(alpha: 0.08))
      ..drawRRect(box(10, 50, 38, 61, 5), Paint()..color = t.fg.withValues(alpha: 0.12))
      ..drawRRect(box(7, 9, 41, 56, 6), Paint()..color = t.surfaceHi)
      ..drawRRect(box(7, 9, 41, 56, 6), line)
      ..drawRRect(box(14, 17, 34, 25, 2), ink)
      ..drawRRect(box(18, 29, 30, 32, 1.5), ink)
      ..drawRRect(box(12, 42, 36, 50, 4), accent);
  }

  @override
  bool shouldRepaint(_LoggingPainter old) => old.t != t || old.list != list;
}

// ---- The end of a rest ----

/// "Sound and vibration", "Sound", "Vibration" or "Nothing".
String restSignalText(Strings s, Settings? settings) =>
    switch ((settings?.restSound ?? true, settings?.restVibration ?? true)) {
      (true, true) => s.ms('soundAndVibration'),
      (true, false) => s.ms('sound'),
      (false, true) => s.ms('vibration'),
      (false, false) => s.ms('nothing'),
    };

Future<void> showRestSignalSheet(BuildContext context) => showFittinSheet<void>(
  context,
  title: context.appRead.s.ms('restTitle'),
  builder: (context) {
    final app = context.app;
    final s = app.s;
    final sound = app.settings?.restSound ?? true;
    final vibration = app.settings?.restVibration ?? true;
    void set({bool? sounds, bool? vibrates}) {
      // On a tap, so that a browser lets the page make a sound: and the lifter hears it.
      if (sounds ?? false) {
        app.device
          ..unlockSound()
          ..beep();
      }
      if (vibrates ?? false) app.device.vibrate();
      app.change(
        () => app.core.setRestSignal(sound: sounds ?? sound, vibration: vibrates ?? vibration),
      );
    }

    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          RowGroup(
            children: [
              SwitchRow(
                key: const Key('rest-sound'),
                icon: Icons.volume_up_rounded,
                label: s.ms('sound'),
                sub: s.ms('soundSub'),
                value: sound,
                onChanged: (on) => set(sounds: on),
              ),
              SwitchRow(
                key: const Key('rest-vibration'),
                icon: Icons.vibration_rounded,
                label: s.ms('vibration'),
                sub: s.ms('vibrationSub'),
                value: vibration,
                onChanged: (on) => set(vibrates: on),
              ),
            ],
          ),
          const SizedBox(height: Space.x3),
          Text(
            s.ms('restBody'),
            style: context.type.label.copyWith(
              color: context.tokens.fgMuted,
              fontWeight: FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  },
);
