/// The camera, pointed at a plan code on another phone. What it reads is looked through on
/// the same page as a pasted code.
library;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import '../../platform/scanner.dart';
import 'plan_import_screen.dart';
import 'plans_api.dart';
import 'plans_strings.dart';

class PlanScanScreen extends StatefulWidget {
  const PlanScanScreen({super.key});

  @override
  State<PlanScanScreen> createState() => _PlanScanScreenState();
}

class _PlanScanScreenState extends State<PlanScanScreen> {
  /// The last code that was looked at: it stays in view for many pictures.
  String? _seen;
  CodeProblem? _problem;
  bool _done = false;

  Future<void> _read(String text) async {
    if (_done || text == _seen) return;
    _seen = text;
    final app = context.appRead;
    final read = await app.attempt(() => app.core.readCode(text));
    if (read == null || !mounted || _done || text != _seen) return;
    final (preview, problem) = read;
    if (preview == null) return setState(() => _problem = problem);
    _done = true;
    HapticFeedback.lightImpact();
    _import(text);
  }

  void _import([String code = '']) =>
      Navigator.of(context)
          .pushReplacement(MaterialPageRoute<void>(builder: (_) => PlanImportScreen(code: code)));

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    final problem = _problem;
    return PageScaffold.body(
      layout: PageLayout.detail,
      body: Stack(
        fit: StackFit.expand,
        children: [
          scannerView(
            onText: _read,
            trouble: (context, trouble) => ColoredBox(
              color: t.bg,
              child: Center(
                child: EmptyState(
                  icon: Icons.no_photography_outlined,
                  title: s.ps('scanNoCamera'),
                  body: s.ps(trouble == ScanTrouble.denied ? 'scanDenied' : 'scanFailed'),
                  action: s.ps('pastePlan'),
                  onAction: _import,
                ),
              ),
            ),
          ),
          Positioned(
            left: Space.x4,
            top: Space.x4,
            child: GlassIconButton(
              icon: Icons.arrow_back_rounded,
              tooltip: s.t('back'),
              onPressed: () => Navigator.of(context).maybePop(),
            ),
          ),
          Positioned(
            left: Space.x4,
            right: Space.x4,
            bottom: Space.x6,
            child: GlassSurface(
              floating: true,
              borderRadius: BorderRadius.circular(Radii.card),
              padding: const EdgeInsets.all(Space.x4),
              child: Semantics(
                liveRegion: true,
                child: Text(
                  problem == null ? s.ps('scanHow') : codeProblemText(s, problem, _seen ?? ''),
                  textAlign: TextAlign.center,
                  style: context.type.body.copyWith(color: problem == null ? t.fg : t.warning),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
