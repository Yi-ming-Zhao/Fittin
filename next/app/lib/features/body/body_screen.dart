/// The Body tab: two pages under one header, the body and cardio. Which of them is open is
/// kept, so the tab opens where it was left.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/state.dart';
import '../../design/design.dart';
import '../cardio/cardio_screen.dart';
import 'body_strings.dart';
import 'body_page.dart';

class BodyScreen extends StatelessWidget {
  const BodyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final w = BodyStrings(app.s);
    final cardio = app.bodyPage == BodyTabPage.cardio;
    return PageScaffold(
      wide: true,
      key: ValueKey(cardio ? 'cardio-page' : 'body-page'),
      children: [
        ScreenHeader(eyebrow: w.eyebrow, title: cardio ? w.cardio : w.body, bottom: Space.x4),
        OneColumn(
          child: FittinSegmented<BodyTabPage>(
            value: app.bodyPage,
            options: [(BodyTabPage.body, w.body), (BodyTabPage.cardio, w.cardio)],
            onChanged: app.openBodyPage,
          ),
        ),
        const SizedBox(height: Space.x4),
        if (cardio) const CardioPage() else const BodyPage(),
      ],
    );
  }
}
