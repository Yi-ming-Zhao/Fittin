/// No program is running: the programs to choose from.
library;

import 'package:material_ui/material_ui.dart';

import '../app/state.dart';
import '../app/theme.dart';
import '../bridge/core.dart';
import '../widgets/common.dart';
import 'setup_screen.dart';
import 'shared.dart';

class StartScreen extends StatefulWidget {
  const StartScreen({super.key});

  @override
  State<StartScreen> createState() => _StartScreenState();
}

class _StartScreenState extends State<StartScreen> {
  final _starter = WorkoutStarter();
  List<ProgramCard>? _programs;
  int _version = -1;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final app = context.app;
    if (app.homeVersion != _version) {
      _version = app.homeVersion;
      _load();
    }
  }

  Future<void> _load() async {
    final app = context.appRead;
    final programs = await app.attempt(app.core.programs, retry: again(_load));
    if (programs != null && mounted) setState(() => _programs = programs);
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final s = app.s;
    final programs = _programs;
    return Screen(
      title: s.t('chooseProgram'),
      subtitle: Text(s.t('chooseProgramSub')),
      back: false,
      actions: const [SettingsButton()],
      body: Scroll(
        children: [
          for (final card in app.home?.open ?? const <WorkoutCard>[]) OpenWorkoutBanner(card: card),
          if (programs == null)
            const Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: CircularProgressIndicator()),
            )
          else
            for (final program in programs) ProgramTile(program: program),
          HomeLinks(starter: _starter),
        ],
      ),
    );
  }
}

class ProgramTile extends StatelessWidget {
  const ProgramTile({super.key, required this.program, this.onTap, this.showChevron = true});

  final ProgramCard program;
  final VoidCallback? onTap;
  final bool showChevron;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final p = context.palette;
    return Panel(
      onTap: !showChevron
          ? null
          : onTap ??
                () => Navigator.of(
                  context,
                ).push(MaterialPageRoute<void>(builder: (_) => SetupScreen(program: program.id))),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  program.name,
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Muted(
                  s.t('programFacts', {
                    'blocks': s.n('blocks', program.blocks),
                    'weeks': program.weeks,
                    'days': program.daysAWeek,
                  }),
                ),
                if (program.description.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    program.description,
                    maxLines: showChevron ? 3 : null,
                    overflow: showChevron ? TextOverflow.ellipsis : null,
                    style: TextStyle(fontSize: 14, color: p.tx2, height: 1.35),
                  ),
                ],
                const SizedBox(height: 4),
                Muted(s.t(program.ends ? 'ends' : 'repeats'), size: 12.5),
              ],
            ),
          ),
          if (showChevron) Icon(Icons.chevron_right_rounded, color: p.tx3),
        ],
      ),
    );
  }
}
