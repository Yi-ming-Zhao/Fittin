/// The session's bar: back (the workout stays open), its name and the time since the start,
/// and Finish.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import '../../widgets/seconds.dart';
import 'session_screen.dart';

class SessionTopBar extends StatelessWidget {
  const SessionTopBar({super.key, required this.state, required this.view});

  final SessionState state;
  final WorkoutView? view;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final type = context.type;
    final t = context.tokens;
    final view = this.view;
    final side = Space.side(MediaQuery.sizeOf(context).width);
    return SizedBox(
      height: 56,
      child: Padding(
        padding: EdgeInsets.only(left: side - 6, right: side),
        child: Row(
          children: [
            GlassIconButton(
              icon: Icons.chevron_left_rounded,
              tooltip: s.t('back'),
              onPressed: () => Navigator.of(context).maybePop(),
            ),
            const SizedBox(width: Space.x2),
            Expanded(
              child: view == null
                  ? const SizedBox.shrink()
                  : Semantics(
                      header: true,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            workoutTitle(s, view.title),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: type.label,
                          ),
                          MediaQuery.withClampedTextScaling(
                            maxScaleFactor: 1.15,
                            child: Elapsed(startedAt: view.startedAt),
                          ),
                        ],
                      ),
                    ),
            ),
            if (view != null) ...[
              const SizedBox(width: Space.x1),
              Pressable(
                key: const Key('finish'),
                onTap: state.finish,
                haptic: Haptic.selection,
                overlay: false,
                pressedScale: 0.96,
                semanticLabel: s.t('finish'),
                excludeChildSemantics: true,
                child: SizedBox(
                  height: Targets.min,
                  child: Center(
                    child: Container(
                      height: 40,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(Radii.pill),
                        border: Border.all(color: t.borderHi, width: hairline(context)),
                      ),
                      child: MediaQuery.withClampedTextScaling(
                        maxScaleFactor: 1.15,
                        child: Text(
                          s.t('finish'),
                          style: type.label.copyWith(color: t.fg, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// "12:34" since the workout started; the date when that was more than 12 hours ago.
class Elapsed extends StatelessWidget {
  const Elapsed({super.key, required this.startedAt});

  final double startedAt;

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final s = app.s;
    final type = context.type;
    return EverySecond(
      builder: (context) {
        final ms = app.nowMs() - startedAt;
        final old = ms > 12 * 3600e3;
        return Text(
          old ? s.t('startedOn', {'date': dateText(s, startedAt)}) : clock((ms / 1000).floor()),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: old ? type.label.copyWith(color: context.tokens.fgMuted) : type.numInline,
        );
      },
    );
  }
}
