/// Every component in every state, in the chosen palette and language: for design review
/// and screenshots. Reached with `?screen=gallery` on the web (one section with
/// `&section=type|surfaces|actions|numbers|charts|logging|equipment|overlays|states`) and from
/// Me in debug builds. Preview only: it needs no core.
library;

import 'package:fittin_api/fittin_api.dart'
    show Plates, PlateCount, Weight, WeightUnitKg, WeightUnitLbs;
import 'package:material_ui/material_ui.dart';

import '../app/preview.dart';
import '../app/strings.dart';
import '../platform/platform.dart';
import 'design.dart';

/// The gallery as an app of its own (no core, no data).
class GalleryApp extends StatefulWidget {
  const GalleryApp({
    super.key,
    required this.device,
    required this.preview,
    required this.deviceLanguage,
  });

  final Device device;
  final Preview preview;
  final String deviceLanguage;

  @override
  State<GalleryApp> createState() => _GalleryAppState();
}

class _GalleryAppState extends State<GalleryApp> {
  late final _design = DesignController(widget.device, forcedPalette: widget.preview.palette);

  @override
  Widget build(BuildContext context) {
    final language = widget.preview.language ?? widget.deviceLanguage;
    return DesignHost(
      controller: _design,
      language: language,
      child: Builder(
        builder: (context) {
          final design = context.design;
          Widget app = MaterialApp(
            title: 'Fittin · gallery',
            debugShowCheckedModeBanner: false,
            theme: buildMaterialTheme(design.tokens, design.type),
            themeAnimationDuration: Duration.zero,
            builder: (context, child) {
              final scale = widget.preview.textScale;
              final framed = DefaultTextStyle.merge(
                style: TextStyle(locale: design.zh ? const Locale('zh', 'CN') : const Locale('en')),
                child: child!,
              );
              if (scale == null) return framed;
              return MediaQuery(
                data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
                child: framed,
              );
            },
            home: GalleryScreen(section: widget.preview.section),
          );
          return app;
        },
      ),
    );
  }
}

const gallerySections = [
  'type',
  'surfaces',
  'actions',
  'numbers',
  'charts',
  'logging',
  'equipment',
  'overlays',
  'states',
];

class GalleryScreen extends StatelessWidget {
  const GalleryScreen({super.key, this.section});

  /// One of [gallerySections], or null for all.
  final String? section;

  @override
  Widget build(BuildContext context) {
    final design = context.design;
    final s = Strings(design.language);
    final g = _G(design.zh);
    final shown = section == null || !gallerySections.contains(section)
        ? gallerySections
        : [section!];
    final paletteName = design.tokens.customId == null
        ? s.t('palette_${design.tokens.paletteId.storageKey}')
        : design.tokens.key;
    return PageScaffold(
      layout: Navigator.of(context).canPop() ? PageLayout.detail : PageLayout.root,
      children: [
        ScreenHeader(
          eyebrow: g('Fittin 2.0 · design', 'Fittin 2.0 · 设计'),
          title: g('Gallery', '组件库'),
          subtitle:
              '$paletteName · ${design.zh ? '中文' : 'English'}'
              '${section == null ? '' : ' · ${shown.single}'}',
          back: Navigator.of(context).canPop(),
        ),
        for (final (i, name) in shown.indexed)
          ..._closeToHeader(i == 0, switch (name) {
            'type' => _type(context, g),
            'surfaces' => _surfaces(context, g),
            'actions' => _actions(context, g),
            'numbers' => _numbers(context, g),
            'charts' => _charts(context, g),
            'logging' => _logging(context, g),
            'equipment' => _equipment(context, g),
            'overlays' => _overlays(context, g),
            _ => _states(context, g),
          }),
        const SizedBox(height: Space.x8),
        // Where the gallery ends, for the screenshot tool.
        Semantics(
          label: 'gallery-end',
          child: const SizedBox(height: 1, width: double.infinity),
        ),
      ],
    );
  }
}

/// The first section's label right under the header (the header ends with its own gap).
List<Widget> _closeToHeader(bool first, List<Widget> section) {
  final label = section.first;
  if (!first || label is! SectionLabel) return section;
  return [
    SectionLabel(
      label.text,
      link: label.link,
      onLink: label.onLink,
      trailing: label.trailing,
      top: 0,
    ),
    ...section.skip(1),
  ];
}

/// English or Chinese sample text.
class _G {
  const _G(this.zh);

  final bool zh;

  String call(String en, String zhText) => zh ? zhText : en;
}

/// A sample with the name of its component and state above it.
class _Sample extends StatelessWidget {
  const _Sample(this.name, this.child, {this.top = Space.x4});

  final String name;
  final Widget child;
  final double top;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Padding(
      padding: EdgeInsets.only(top: top),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            name,
            style: context.type.label.copyWith(
              fontSize: 11,
              height: 1.3,
              color: t.fgFaint,
              fontFamily: 'JetBrains Mono',
              fontVariations: fontAxes('JetBrains Mono', 11, FontWeight.w500),
              letterSpacing: 0,
            ),
          ),
          const SizedBox(height: Space.x2),
          child,
        ],
      ),
    );
  }
}

Widget _row(List<Widget> children, {double gap = Space.x3, bool even = false}) {
  final row = Row(
    crossAxisAlignment: even ? CrossAxisAlignment.stretch : CrossAxisAlignment.start,
    children: [
      for (var i = 0; i < children.length; i++) ...[
        if (i > 0) SizedBox(width: gap),
        Expanded(child: children[i]),
      ],
    ],
  );
  // Cards side by side are as tall as the taller one.
  return even ? IntrinsicHeight(child: row) : row;
}

Widget _evenRow(List<Widget> children) => _row(children, even: true);

Weight _kg(double value) => Weight(value: value, unit: const WeightUnitKg());
Weight _lb(double value) => Weight(value: value, unit: const WeightUnitLbs());

Plates _plates(Weight bar, List<(double, int)> perSide, {bool bothSides = true}) => Plates(
  bar: bar,
  collarEach: Weight(value: 0, unit: bar.unit),
  bothSides: bothSides,
  perSide: [
    for (final (plate, count) in perSide)
      PlateCount(
        plate: Weight(value: plate, unit: bar.unit),
        count: count,
      ),
  ],
  overSleeve: false,
);

// ---- Type and colour ----

List<Widget> _type(BuildContext context, _G g) {
  final t = context.tokens;
  final type = context.type;
  Widget specimen(String name, TextStyle style, String text) => _Sample(
    '$name · ${style.fontSize!.toStringAsFixed(0)}/${(style.fontSize! * style.height!).round()} · ${style.fontFamily}',
    Text(text, style: style, maxLines: 2),
    top: Space.x3,
  );
  final roles = <(String, Color)>[
    ('bg', t.bg),
    ('bgDeep', t.bgDeep),
    ('surface', t.surface),
    ('surfaceSolid', t.surfaceSolid),
    ('surfaceHi', t.surfaceHi),
    ('fg', t.fg),
    ('fgDim', t.fgDim),
    ('fgMuted', t.fgMuted),
    ('fgFaint', t.fgFaint),
    ('borderHi', t.borderHi),
    ('accent', t.accent),
    ('accentDim', t.accentDim),
    ('success', t.success),
    ('warning', t.warning),
    ('danger', t.danger),
    ('info', t.info),
  ];
  return [
    SectionLabel(g('Type', '字体')),
    FittinCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          specimen('display', type.display, g('Good evening', '晚上好')),
          specimen('title', type.title, g('Bench Focus', '卧推专项')),
          specimen('heading', type.heading, g('Back squat', '杠铃深蹲')),
          specimen(
            'body',
            type.body,
            g('Leave a max blank if you do not know it.', '不知道最大重量时可以留空。'),
          ),
          specimen('label', type.label, g('Week 3 · Day 2 · ≈ 65 min', '第 3 周 · 第 2 天 · 约 65 分钟')),
          _Sample(
            'eyebrow · ${type.eyebrow.fontSize!.round()}',
            Eyebrow(g('Next session · Week 3 · Day 2', '下一次训练 · 第 3 周 · 第 2 天')),
            top: Space.x3,
          ),
          _Sample(
            'numHero · 64',
            const BigNum('142.5', unit: 'kg', size: NumSize.hero),
            top: Space.x3,
          ),
          _Sample('numStat · 30', const BigNum('8.4', unit: 't'), top: Space.x3),
          _Sample(
            'numInline · 17',
            const BigNum('3 × 5  102.5', unit: 'kg', size: NumSize.inline),
            top: Space.x3,
          ),
        ],
      ),
    ),
    SectionLabel(g('Colour roles', '颜色角色')),
    FittinCard(
      child: LayoutBuilder(
        builder: (context, box) => Wrap(
          spacing: Space.x2,
          runSpacing: Space.x3,
          children: [
            for (final (name, color) in roles)
              SizedBox(
                width: ((box.maxWidth - 3 * Space.x2) / 4).floorToDouble(),
                child: Column(
                  children: [
                    Container(
                      height: 36,
                      decoration: BoxDecoration(
                        color: color,
                        borderRadius: BorderRadius.circular(Radii.inner),
                        border: Border.all(color: t.borderSubtle, width: hairline(context)),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: type.label.copyWith(fontSize: 10, color: t.fgMuted, height: 1.2),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    ),
  ];
}

// ---- Surfaces ----

List<Widget> _surfaces(BuildContext context, _G g) {
  final t = context.tokens;
  final type = context.type;
  Widget cardBody(String title, String line) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Eyebrow(g('Card', '卡片')),
      const SizedBox(height: Space.x2),
      Text(title, style: type.title),
      const SizedBox(height: 4),
      Text(line, style: type.label),
    ],
  );
  return [
    SectionLabel(g('Headers', '页头')),
    _Sample(
      'ScreenHeader · root',
      ScreenHeader(
        eyebrow: g('Sunday, 21 December', '12月21日 周日'),
        title: g('Good evening', '晚上好'),
        trailing: [
          GlassIconButton(
            icon: Icons.emoji_events_outlined,
            tooltip: g('Milestones', '里程碑'),
            dot: true,
            onPressed: () {},
          ),
          GlassIconButton(
            icon: Icons.ios_share_rounded,
            tooltip: g('Share', '分享'),
            onPressed: () {},
          ),
        ],
        bottom: 0,
      ),
      top: 0,
    ),
    _Sample(
      'ScreenHeader · detail',
      ScreenHeader(
        eyebrow: g('Built-in', '内置'),
        title: 'GZCLP',
        subtitle: g('4 days a week · 12 weeks', '每周 4 天 · 12 周'),
        back: true,
        onBack: () {},
        trailing: [
          GlassIconButton(
            icon: Icons.more_horiz_rounded,
            tooltip: g('More', '更多'),
            onPressed: () {},
          ),
        ],
        bottom: 0,
      ),
    ),
    SectionLabel(g('Recent', '最近'), link: g('History', '历史'), onLink: () {}),
    _Sample(
      'SectionLabel · trailing',
      SectionLabel(
        g('December 2026', '2026年12月'),
        trailing: g('12 sessions · 96 t', '12 次 · 96 吨'),
        top: 0,
      ),
      top: 0,
    ),
    SectionLabel(g('Cards', '卡片')),
    _Sample(
      'FittinCard · bordered',
      FittinCard(child: cardBody(g('Bench Focus', '卧推专项'), g('Week 3 · Day 2', '第 3 周 · 第 2 天'))),
      top: 0,
    ),
    _Sample(
      'FittinCard · tappable · pressed',
      PressPreview(
        child: FittinCard(onTap: () {}, child: cardBody(g('Squat Day', '深蹲日'), g('Pressed', '按下'))),
      ),
    ),
    _Sample(
      'FittinCard · highlight + glow (hero)',
      FittinCard(
        glow: true,
        child: cardBody(g('Next session', '下一次训练'), g('Week 3 · Day 2', '第 3 周 · 第 2 天')),
      ),
    ),
    _Sample(
      'FittinCard · selected',
      FittinCard(
        selected: true,
        child: cardBody(g('In progress', '进行中'), g('7 of 18 sets', '18 组完成 7 组')),
      ),
    ),
    _Sample(
      'FittinCard · flat',
      FittinCard(
        style: CardStyle.flat,
        child: cardBody(g('Flat', '平面'), g('surfaceSolid, no hairline', 'surfaceSolid，无描边')),
      ),
    ),
    _Sample(
      'FittinCard · glass',
      FittinCard(
        style: CardStyle.glass,
        child: cardBody(
          g('Glass', '磨砂玻璃'),
          g(
            '${(context.design.glassOpacity * 100).round()}% opacity',
            '不透明度 ${(context.design.glassOpacity * 100).round()}%',
          ),
        ),
      ),
    ),
    _Sample(
      'Eyebrow · colours',
      Row(
        children: [
          Eyebrow(g('Muted', '默认')),
          const SizedBox(width: Space.x4),
          Eyebrow(g('In progress', '进行中'), color: t.accent),
          const SizedBox(width: Space.x4),
          Eyebrow(g('Done', '完成'), color: t.success),
        ],
      ),
    ),
  ];
}

// ---- Actions ----

List<Widget> _actions(BuildContext context, _G g) {
  return [
    SectionLabel(g('Buttons', '按钮')),
    _Sample(
      'PrimaryButton · enabled',
      PrimaryButton(
        label: g('Start workout', '开始训练'),
        icon: Icons.play_arrow_rounded,
        onPressed: () {},
      ),
      top: 0,
    ),
    _Sample(
      'PrimaryButton · pressed',
      PressPreview(
        child: PrimaryButton(
          label: g('Start workout', '开始训练'),
          icon: Icons.play_arrow_rounded,
          onPressed: () {},
        ),
      ),
    ),
    _Sample(
      'PrimaryButton · disabled',
      PrimaryButton(label: g('Finish', '完成训练'), icon: Icons.flag_rounded),
    ),
    _Sample(
      'PrimaryButton · loading',
      PrimaryButton(label: g('Saving', '正在保存'), loading: true, onPressed: () {}),
    ),
    _Sample(
      'PrimaryButton · Done 64',
      PrimaryButton(
        label: g('Done', '完成'),
        icon: Icons.check_rounded,
        height: 64,
        onPressed: () {},
      ),
    ),
    _Sample(
      'SecondaryButton · enabled / pressed',
      _row([
        SecondaryButton(label: g('Free training', '自由训练'), onPressed: () {}),
        PressPreview(
          child: SecondaryButton(label: g('Free training', '自由训练'), onPressed: () {}),
        ),
      ]),
    ),
    _Sample(
      'SecondaryButton · disabled / danger',
      _row([
        SecondaryButton(label: g('Share', '分享'), icon: Icons.ios_share_rounded),
        SecondaryButton(label: g('Discard', '放弃'), danger: true, onPressed: () {}),
      ]),
    ),
    _Sample(
      'TextAction · quiet / accent / disabled',
      Row(
        children: [
          TextAction(label: g('Skip', '跳过'), onPressed: () {}),
          TextAction(label: g('Undo', '撤销'), accent: true, onPressed: () {}),
          TextAction(label: g('Clear', '清除')),
        ],
      ),
    ),
    _Sample(
      'GlassIconButton · normal / active / dot / pressed / disabled',
      Wrap(
        spacing: Space.x2,
        children: [
          GlassIconButton(
            icon: Icons.calendar_today_rounded,
            tooltip: g('Calendar', '日历'),
            onPressed: () {},
          ),
          GlassIconButton(
            icon: Icons.filter_list_rounded,
            tooltip: g('Filter', '筛选'),
            active: true,
            onPressed: () {},
          ),
          GlassIconButton(
            icon: Icons.emoji_events_outlined,
            tooltip: g('Milestones', '里程碑'),
            dot: true,
            onPressed: () {},
          ),
          PressPreview(
            child: GlassIconButton(
              icon: Icons.add_rounded,
              tooltip: g('New', '新建'),
              onPressed: () {},
            ),
          ),
          GlassIconButton(icon: Icons.ios_share_rounded, tooltip: g('Share', '分享')),
        ],
      ),
    ),
    SectionLabel(g('Choices', '选择')),
    _Sample(
      'FittinChip · unselected / selected / icon / disabled',
      Wrap(
        spacing: Space.x2,
        children: [
          FittinChip(label: g('Squat', '深蹲'), onTap: () {}),
          FittinChip(label: g('Bench', '卧推'), selected: true, onTap: () {}),
          FittinChip(label: g('Filter', '筛选'), icon: Icons.tune_rounded, onTap: () {}),
          FittinChip(label: g('Deadlift', '硬拉')),
        ],
      ),
      top: 0,
    ),
    _Sample(
      'FittinSegmented · 3 options',
      _SegmentedDemo(
        options: [
          ('all', g('All', '全部')),
          ('built', g('Built-in', '内置')),
          ('custom', g('Custom', '自定义')),
        ],
      ),
    ),
    _Sample(
      'FittinSegmented · 2 options, natural width',
      const _SegmentedDemo(options: [('kg', 'kg'), ('lb', 'lb')], expand: false),
    ),
    _Sample(
      'FittinSegmented · disabled',
      FittinSegmented<String>(
        value: 'a',
        options: [('a', g('Card', '卡片')), ('b', g('Classic', '经典'))],
        onChanged: null,
      ),
    ),
  ];
}

class _SegmentedDemo extends StatefulWidget {
  const _SegmentedDemo({required this.options, this.expand = true});

  final List<(String, String)> options;
  final bool expand;

  @override
  State<_SegmentedDemo> createState() => _SegmentedDemoState();
}

class _SegmentedDemoState extends State<_SegmentedDemo> {
  late String _value = widget.options.first.$1;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerLeft,
    child: FittinSegmented<String>(
      value: _value,
      options: widget.options,
      expand: widget.expand,
      onChanged: (value) => setState(() => _value = value),
    ),
  );
}

// ---- Numbers ----

List<Widget> _numbers(BuildContext context, _G g) {
  final t = context.tokens;
  return [
    SectionLabel(g('Numbers', '数字')),
    _Sample('BigNum · hero', const BigNum('102.5', unit: 'kg', size: NumSize.hero), top: 0),
    _Sample(
      'BigNum · stat / inline / bodyweight / unknown',
      Wrap(
        spacing: Space.x6,
        runSpacing: Space.x3,
        crossAxisAlignment: WrapCrossAlignment.end,
        children: [
          const BigNum('152.5', unit: 'kg', fit: false),
          const BigNum('42', unit: '%', fit: false),
          const BigNum('85 × 5', size: NumSize.inline, fit: false),
          BigNum(g('BW', '自重'), size: NumSize.inline, fit: false),
          BigNum('—', color: t.fgFaint, fit: false),
        ],
      ),
    ),
    _Sample('BigNum · rolling (tap)', const _RollingDemo()),
    SectionLabel(g('Stat cards', '数据卡片')),
    _evenRow([
      StatCard(
        label: g('Cycle', '周期'),
        value: '42',
        unit: '%',
        footer: const ProgressStrip(value: 0.42),
        caption: g('Week 5 of 12', '第 5 周，共 12 周'),
      ),
      StatCard(
        label: g('Squat e1RM', '深蹲 e1RM'),
        value: '152.5',
        unit: 'kg',
        delta: Delta(
          Trend.up,
          '5 kg',
          over: g('in 30 days', '30 天内'),
          overShort: g('30 d', '30 天'),
        ),
      ),
    ]),
    const SizedBox(height: Space.cardGap),
    _evenRow([
      StatCard(
        label: g('Bodyweight', '体重'),
        value: '81.2',
        unit: 'kg',
        delta: Delta(Trend.down, '0.6 kg', over: g('this week', '本周'), neutral: true),
      ),
      StatCard(
        label: g('Volume', '训练量'),
        value: '8.4',
        unit: 't',
        delta: Delta(Trend.flat, '0 t', over: g('vs last', '与上次比')),
      ),
    ]),
    const SizedBox(height: Space.cardGap),
    _evenRow([
      StatCard(
        label: g('Bench e1RM', '卧推 e1RM'),
        value: '—',
        caption: g('Enter your max', '输入你的最大重量'),
      ),
      StatCard(label: g('Sets', '组数'), value: '18 / 18', caption: g('All done', '全部完成')),
    ]),
    SectionLabel(g('Progress strip', '进度条')),
    FittinCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final value in [0.0, 0.42, 1.0]) ...[
            Row(
              children: [
                Expanded(child: ProgressStrip(value: value)),
                const SizedBox(width: Space.x3),
                SizedBox(
                  width: 44,
                  child: Text(
                    '${(value * 100).round()}%',
                    textAlign: TextAlign.right,
                    style: context.type.label.copyWith(fontFeatures: tabular),
                  ),
                ),
              ],
            ),
            if (value < 1) const SizedBox(height: Space.x4),
          ],
        ],
      ),
    ),
    SectionLabel(g('Trend chart', '趋势图')),
    FittinCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TrendLegend(dots: g('Each day', '每天'), line: g('7-day average', '7 日均值')),
          const SizedBox(height: Space.x3),
          TrendChart(
            points: [
              for (final (i, (value, average)) in _trend.indexed)
                TrendPoint(at: i * 259200000.0, value: value, average: average),
            ],
            axisText: (value) => value.toStringAsFixed(0),
            dateText: (at) => g('Day ${at ~/ 86400000 + 1}', '第 ${at ~/ 86400000 + 1} 天'),
            readout: (point) =>
                ('${point.value} kg', g('average ${point.average}', '均值 ${point.average}')),
            semanticsLabel: g('Bodyweight over 28 days', '28 天的体重'),
          ),
        ],
      ),
    ),
  ];
}

const _trend = [
  (81.2, 81.2),
  (82.0, 81.6),
  (80.9, 81.4),
  (81.6, 81.5),
  (82.4, 81.8),
  (81.9, 82.0),
  (82.8, 82.2),
  (82.1, 82.3),
  (83.0, 82.6),
  (82.7, 82.8),
];

class _RollingDemo extends StatefulWidget {
  const _RollingDemo();

  @override
  State<_RollingDemo> createState() => _RollingDemoState();
}

class _RollingDemoState extends State<_RollingDemo> {
  double _value = 97.5;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: () => setState(() => _value += 2.5),
    child: BigNum(
      _value == _value.roundToDouble() ? '${_value.round()}' : '$_value',
      unit: 'kg',
      roll: true,
    ),
  );
}

// ---- Charts ----

List<Widget> _charts(BuildContext context, _G g) {
  final days = [
    for (final day in const [1, 5, 9, 12, 19, 24, 30]) DateTime(2026, 11, day),
  ];
  const best = [150.0, 152.5, 151.0, 155.0, 154.0, 158.5, 160.0];
  String date(DateTime day) => g('${day.day} Nov', '11月${day.day}日');
  LineChart line(List<ChartLine> lines, {int points = 7}) => LineChart(
    dates: days.sublist(7 - points),
    lines: lines,
    marks: points > 5 ? const {1, 3, 5} : const {},
    unit: 'kg',
    height: 180,
    dateText: date,
    semanticsLabel: g('A line of $points points', '$points 个点的折线'),
    note: (i) => ChartNote(
      value: '${best[7 - points + i]}',
      unit: 'kg',
      lines: [date(days[7 - points + i])],
      others: [for (final line in lines.skip(1)) '${line.values[i]}'],
    ),
  );
  return [
    SectionLabel(g('Charts', '图表')),
    _Sample('LineChart', FittinCard(child: line(const [ChartLine(values: best)])), top: 0),
    _Sample(
      'LineChart · three lines',
      FittinCard(
        child: line([
          const ChartLine(values: best, label: '1RM'),
          ChartLine(values: [for (final value in best) value - 12], label: '3RM'),
          ChartLine(values: [for (final value in best) value - 22], label: '5RM'),
        ]),
      ),
    ),
    _Sample(
      'LineChart · one point',
      FittinCard(
        child: line(const [
          ChartLine(values: [160.0]),
        ], points: 1),
      ),
    ),
    _Sample(
      'EmptyChart',
      FittinCard(child: EmptyChart(height: 120, text: g('Nothing yet.', '还没有数据。'))),
    ),
    _Sample('Sparkline', const Sparkline(values: best)),
    _Sample('BarChart', const FittinCard(child: _BarsDemo())),
  ];
}

class _BarsDemo extends StatefulWidget {
  const _BarsDemo();

  @override
  State<_BarsDemo> createState() => _BarsDemoState();
}

class _BarsDemoState extends State<_BarsDemo> {
  int _chosen = 5;

  @override
  Widget build(BuildContext context) => BarChart(
    chosen: _chosen,
    onChosen: (week) => setState(() => _chosen = week),
    bars: [
      for (final (i, sets) in const [38.0, 41.0, 44.0, 0.0, 46.0, 31.0].indexed)
        ChartBar(value: sets, label: 'W${i + 1}', semanticsLabel: 'W${i + 1}: ${sets.round()}'),
    ],
  );
}

// ---- Logging ----

List<Widget> _logging(BuildContext context, _G g) {
  final s = Strings(context.design.language);
  return [
    SectionLabel(g('Steppers', '步进器')),
    const _StepperDemo(),
    _Sample(
      'FittinStepper · reps, minus pressed · at minimum',
      Column(
        children: [
          PressPreview(
            child: FittinStepper(
              value: '5',
              size: NumSize.stat,
              prefix: '×',
              onMinus: () {},
              onPlus: () {},
              minusLabel: g('One rep fewer', '少一次'),
              plusLabel: g('One rep more', '多一次'),
            ),
          ),
          const SizedBox(height: Space.x3),
          FittinStepper(
            value: '0',
            size: NumSize.stat,
            prefix: '×',
            onPlus: () {},
            minusLabel: g('One rep fewer', '少一次'),
            plusLabel: g('One rep more', '多一次'),
          ),
        ],
      ),
    ),
    _Sample(
      'StepPill · weight and reps, nothing lighter',
      Row(
        children: [
          Expanded(
            child: StepPill(
              label: '± 2.5 kg',
              onPlus: () {},
              minusLabel: g('2.5 kg less', '减 2.5 kg'),
              plusLabel: g('2.5 kg more', '加 2.5 kg'),
            ),
          ),
          const SizedBox(width: Space.x2),
          Expanded(
            child: StepPill(
              label: g('reps', '次'),
              onMinus: () {},
              onPlus: () {},
              minusLabel: g('One rep fewer', '少一次'),
              plusLabel: g('One rep more', '多一次'),
            ),
          ),
        ],
      ),
    ),
    SectionLabel('RPE'),
    const _RulerDemo(),
    _Sample('RpeRuler · below 6', RpeRuler(value: 4.5, onChanged: (_) {}, onMore: () {})),
    const _Sample('RpeRuler · 9.5, disabled', RpeRuler(value: 9.5)),
    SectionLabel(g('Dock', '底栏')),
    _Sample(
      'SessionDock · a set to log',
      SessionDock(
        label: g('Log set', '记录这组'),
        icon: Icons.check_rounded,
        onPressed: () {},
        undoLabel: s.t('undo'),
        onUndo: () {},
        moreLabel: s.t('menu'),
        onMore: () {},
      ),
      top: 0,
    ),
    _Sample(
      'SessionDock · everything done, nothing to undo',
      SessionDock(
        label: g('Finish workout', '结束训练'),
        icon: Icons.done_all_rounded,
        onPressed: () {},
        undoLabel: s.t('undo'),
        moreLabel: s.t('menu'),
        onMore: () {},
      ),
    ),
    _Sample(
      'ActionGrid · one tile with something in it, one that cannot be used',
      ActionGrid(
        tiles: [
          ActionTile(icon: Icons.redo_rounded, label: g('Skip set', '跳过'), onTap: () {}),
          ActionTile(icon: Icons.add_rounded, label: g('Add set', '加一组'), onTap: () {}),
          ActionTile(
            icon: Icons.sticky_note_2_outlined,
            label: g('Note', '备注'),
            active: true,
            onTap: () {},
          ),
          ActionTile(icon: Icons.remove_done_rounded, label: g('Not done', '标为未做')),
        ],
      ),
    ),
    SectionLabel(g('Set rail', '组进度')),
    _Sample(
      'SetRail · warm-up ×2, done, failed, skipped, current, upcoming ×2',
      SetRail(
        semanticsLabel: g('Set 4 of 6', '第 4 组，共 6 组'),
        onSelect: (_) {},
        sets: const [
          RailSet(RailState.done, warmup: true, label: '60 × 5'),
          RailSet(RailState.done, warmup: true, label: '80 × 3'),
          RailSet(RailState.done, label: '102.5 × 5 @8'),
          RailSet(RailState.failed, label: '102.5 × 3 @10'),
          RailSet(RailState.skipped),
          RailSet(RailState.current, label: '102.5 × 5'),
          RailSet(RailState.upcoming, label: '102.5 × 5'),
          RailSet(RailState.upcoming, label: '92.5 × 8'),
        ],
      ),
      top: 0,
    ),
    _Sample(
      'SetRail · 18 sets',
      SetRail(
        onSelect: (_) {},
        sets: [
          for (var i = 0; i < 18; i++)
            RailSet(i < 7 ? RailState.done : (i == 7 ? RailState.current : RailState.upcoming)),
        ],
      ),
    ),
    SectionLabel(g('Number pad', '数字键盘')),
    _Sample(
      'NumberPad · in its sheet',
      ClipRRect(
        borderRadius: BorderRadius.circular(Radii.sheet),
        child: SheetFrame(
          title: g('Weight', '重量'),
          eyebrow: g('Set 4 · work', '第 4 组 · 正式组'),
          onClose: () {},
          child: NumberPad(
            initial: '102.5',
            unit: 'kg',
            units: const ['kg', 'lb'],
            onUnit: (_) {},
            line: g('Aim 102.5 × 5 · last 100 × 5', '目标 102.5 × 5 · 上次 100 × 5'),
            quick: [(g('Last 100', '上次 100'), 100), ('−2.5', 100), ('+2.5', 105)],
            doneLabel: s.t('set'),
            onDone: (_) {},
          ),
        ),
      ),
      top: 0,
    ),
  ];
}

class _RulerDemo extends StatefulWidget {
  const _RulerDemo();

  @override
  State<_RulerDemo> createState() => _RulerDemoState();
}

class _RulerDemoState extends State<_RulerDemo> {
  double? _rpe = 8;

  @override
  Widget build(BuildContext context) => _Sample(
    'RpeRuler · tap, drag, tap again to clear',
    RpeRuler(value: _rpe, onChanged: (value) => setState(() => _rpe = value), onMore: () {}),
    top: 0,
  );
}

class _StepperDemo extends StatefulWidget {
  const _StepperDemo();

  @override
  State<_StepperDemo> createState() => _StepperDemoState();
}

class _StepperDemoState extends State<_StepperDemo> {
  double _weight = 102.5;
  int _reps = 5;

  @override
  Widget build(BuildContext context) {
    final g = _G(context.design.zh);
    String text(double v) => v == v.roundToDouble() ? '${v.round()}' : '$v';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Sample(
          'FittinStepper · weight (hero, hold to repeat)',
          FittinStepper(
            value: text(_weight),
            unit: 'kg',
            onMinus: _weight <= 0 ? null : () => setState(() => _weight -= 2.5),
            onPlus: () => setState(() => _weight += 2.5),
            onTapValue: () {},
            minusLabel: g('2.5 kg less', '减 2.5 kg'),
            plusLabel: g('2.5 kg more', '加 2.5 kg'),
            valueLabel: g('Type the weight', '输入重量'),
          ),
          top: 0,
        ),
        _Sample(
          'FittinStepper · reps (stat)',
          FittinStepper(
            value: '$_reps',
            size: NumSize.stat,
            prefix: '×',
            onMinus: _reps <= 0 ? null : () => setState(() => _reps--),
            onPlus: () => setState(() => _reps++),
            minusLabel: g('One rep fewer', '少一次'),
            plusLabel: g('One rep more', '多一次'),
          ),
        ),
      ],
    );
  }
}

// ---- Equipment ----

List<Widget> _equipment(BuildContext context, _G g) {
  Widget bar(
    String name,
    double bar,
    List<(double, int)> plates, {
    bool lb = false,
    bool compact = false,
    bool stage = false,
    bool bothSides = true,
  }) => _Sample(
    name,
    FittinCard(
      child: PlateBar(
        plates: _plates(lb ? _lb(bar) : _kg(bar), plates, bothSides: bothSides),
        compact: compact,
        stage: stage,
      ),
    ),
  );
  return [
    SectionLabel(g('The stage, kg', '大图（公斤）')),
    bar('PlateBar.stage · 20 kg, empty bar', 20, const [], stage: true),
    bar('PlateBar.stage · 102.5 kg', 20, const [(25, 1), (15, 1), (1.25, 1)], stage: true),
    bar('PlateBar.stage · 60 kg', 20, const [(20, 1)], stage: true),
    bar('PlateBar.stage · 40 kg', 20, const [(10, 1)], stage: true),
    bar('PlateBar.stage · one of each, 147.5 kg', 20, const [
      (25, 1),
      (20, 1),
      (10, 1),
      (5, 1),
      (2.5, 1),
      (1.25, 1),
    ], stage: true),
    bar('PlateBar.stage · 365 kg', 20, const [(25, 6), (20, 1), (2.5, 1)], stage: true),
    bar('PlateBar.stage · fractional plates, 63.5 kg', 20, const [
      (20, 1),
      (1, 1),
      (0.5, 1),
      (0.25, 1),
    ], stage: true),
    bar('PlateBar.stage · plates nobody renders', 20, const [(12.5, 1), (2, 1)], stage: true),
    const _PlateDemo(),
    SectionLabel(g('The stage, lb', '大图（磅）')),
    bar('PlateBar.stage · 135 lb', 45, const [(45, 1)], lb: true, stage: true),
    bar(
      'PlateBar.stage · 320 lb',
      45,
      const [(45, 2), (35, 1), (10, 1), (2.5, 1)],
      lb: true,
      stage: true,
    ),
    SectionLabel(g('In cards', '卡片里')),
    bar('PlateBar · 142.5 kg', 20, const [(25, 2), (10, 1), (1.25, 1)]),
    bar('PlateBar · 47.5 kg, small plates', 20, const [(10, 1), (2.5, 1), (1.25, 1)]),
    bar('PlateBar · one side (landmine), 25 kg', 0, const [(25, 1)], bothSides: false),
    bar('PlateBar · 185 lb', 45, const [(45, 1), (25, 1)], lb: true),
    SectionLabel(g('In lists', '列表里')),
    bar('PlateBar.compact · empty bar', 20, const [], compact: true),
    bar('PlateBar.compact · 142.5 kg', 20, const [(25, 2), (10, 1), (1.25, 1)], compact: true),
    bar('PlateBar.compact · 365 kg', 20, const [(25, 6), (20, 1), (2.5, 1)], compact: true),
    bar('PlateBar.compact · one side', 0, const [(20, 2)], bothSides: false, compact: true),
    bar('PlateBar.compact · 315 lb', 45, const [(45, 3)], lb: true, compact: true),
    SectionLabel(g('Dumbbells', '哑铃')),
    for (final (name, weight, unit, pair) in const [
      ('per hand, 22.5 kg', '22.5', 'kg', true),
      ('per hand, 6 kg', '6', 'kg', true),
      ('one, 40 kg', '40', 'kg', false),
      ('per hand, 100 lb', '100', 'lb', true),
    ])
      _Sample(
        'DumbbellGlyph.stage · $name',
        FittinCard(
          child: Center(
            child: DumbbellGlyph(weight: weight, unit: unit, perHand: pair, stage: true),
          ),
        ),
      ),
    _Sample(
      'DumbbellGlyph.large · 32 kg',
      const FittinCard(
        child: Center(
          child: DumbbellGlyph(weight: '32', unit: 'kg', large: true),
        ),
      ),
    ),
    SectionLabel(g('Small, and body weight', '小图和自重')),
    _row([
      FittinCard(
        child: DumbbellGlyph(weight: '22.5', unit: 'kg'),
      ),
      FittinCard(child: BodyweightGlyph()),
    ]),
    const SizedBox(height: Space.cardGap),
    _row([
      FittinCard(
        child: DumbbellGlyph(weight: '50', unit: 'lb', perHand: false),
      ),
      FittinCard(child: BodyweightGlyph(added: '10')),
    ]),
  ];
}

/// Plates that slide on and off: tap to cycle.
class _PlateDemo extends StatefulWidget {
  const _PlateDemo();

  @override
  State<_PlateDemo> createState() => _PlateDemoState();
}

class _PlateDemoState extends State<_PlateDemo> {
  static const _steps = [
    <(double, int)>[(20, 1)],
    <(double, int)>[(20, 1), (2.5, 1)],
    <(double, int)>[(25, 1), (5, 1)],
    <(double, int)>[(25, 1), (10, 1), (1.25, 1)],
    <(double, int)>[(25, 2), (20, 1), (5, 1)],
    <(double, int)>[],
  ];
  int _step = 0;

  @override
  Widget build(BuildContext context) => _Sample(
    'PlateBar · tap to change (plates slide on)',
    FittinCard(
      onTap: () => setState(() => _step = (_step + 1) % _steps.length),
      child: PlateBar(plates: _plates(_kg(20), _steps[_step]), stage: true),
    ),
  );
}

// ---- Overlays ----

List<Widget> _overlays(BuildContext context, _G g) {
  final t = context.tokens;
  final s = Strings(context.design.language);
  final width = MediaQuery.sizeOf(context).width;
  return [
    SectionLabel(g('Tab bar', '标签栏')),
    _Sample(
      'FittinTabBar · ${width < 400 ? 'under 400 px: inactive labels hidden' : 'wide: all labels'}',
      _FullBleed(
        height: 216,
        child: _Backdrop(
          height: 216,
          child: MediaQuery.removePadding(
            context: context,
            removeBottom: true,
            child: _TabBarDemo(
              labels: [
                s.t('tabToday'),
                s.t('tabPlans'),
                s.t('tabAi'),
                s.t('tabPr'),
                s.t('tabBody'),
                s.t('tabMe'),
              ],
            ),
          ),
        ),
      ),
      top: 0,
    ),
    SectionLabel(g('Sheet', '底部面板')),
    _Sample(
      'SheetFrame',
      _Backdrop(
        alignment: Alignment.bottomCenter,
        child: SheetFrame(
          eyebrow: g('Exercise 1 of 4', '第 1 个动作，共 4 个'),
          title: g('Back squat', '杠铃深蹲'),
          onClose: () {},
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SettingsRow(
                icon: Icons.swap_horiz_rounded,
                label: g('Replace exercise', '替换动作'),
                onTap: () {},
              ),
              SettingsRow(icon: Icons.notes_rounded, label: g('Add a note', '添加备注'), onTap: () {}),
              SettingsRow(
                icon: Icons.skip_next_rounded,
                label: g('Skip the rest', '跳过剩余组'),
                danger: true,
                onTap: () {},
              ),
            ],
          ),
        ),
      ),
      top: 0,
    ),
    SectionLabel(g('Dialog', '对话框')),
    _Sample(
      'FittinDialog · destructive',
      _Backdrop(
        alignment: Alignment.center,
        scrim: true,
        child: FittinDialog(
          title: g('Discard this workout?', '放弃这次训练？'),
          body: g('7 sets are done. You can bring it back for 30 days.', '已完成 7 组。30 天内可以恢复。'),
          actions: [
            TextAction(label: g('Keep', '保留'), onPressed: () {}),
            TextButton(
              onPressed: () {},
              style: TextButton.styleFrom(foregroundColor: t.danger),
              child: Text(g('Discard', '放弃')),
            ),
          ],
        ),
      ),
      top: 0,
    ),
    SectionLabel(g('Toast', '提示')),
    _Sample(
      'Toast · with action / plain',
      _Backdrop(
        alignment: Alignment.center,
        content: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Toast(
              message: ToastMessage(g('Workout discarded', '训练已放弃'), action: s.t('undo')),
              onAction: () {},
            ),
            const SizedBox(height: Space.x3),
            Toast(message: ToastMessage(g('Backup made.', '已创建备份。'))),
          ],
        ),
      ),
      top: 0,
    ),
  ];
}

class _TabBarDemo extends StatefulWidget {
  const _TabBarDemo({required this.labels});

  final List<String> labels;

  @override
  State<_TabBarDemo> createState() => _TabBarDemoState();
}

class _TabBarDemoState extends State<_TabBarDemo> {
  int _index = 0;
  static const _icons = [
    Icons.play_arrow_rounded,
    Icons.layers_rounded,
    Icons.auto_awesome_rounded,
    Icons.trending_up_rounded,
    Icons.accessibility_new_rounded,
    Icons.person_outline_rounded,
  ];
  static const _ids = ['today', 'plans', 'ai', 'pr', 'body', 'me'];

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: Space.x3),
    child: FittinTabBar(
      items: [
        for (var i = 0; i < 6; i++) TabItem(id: _ids[i], label: widget.labels[i], icon: _icons[i]),
      ],
      index: _index,
      onChanged: (index) => setState(() => _index = index),
    ),
  );
}

/// [child] as wide as the screen, out of the page's side padding: the tab bar is laid out
/// for the screen's width, not the column's.
class _FullBleed extends StatelessWidget {
  const _FullBleed({required this.height, required this.child});

  final double height;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final side = Space.side(MediaQuery.sizeOf(context).width);
    return LayoutBuilder(
      builder: (context, box) {
        final width = box.maxWidth + 2 * side;
        return SizedBox(
          height: height,
          child: OverflowBox(minWidth: width, maxWidth: width, child: child),
        );
      },
    );
  }
}

/// A piece of a screen behind a floating thing: some content to blur, on the canvas.
class _Backdrop extends StatelessWidget {
  const _Backdrop({
    this.height,
    required this.child,
    this.alignment = Alignment.bottomCenter,
    this.scrim = false,
    this.content = true,
  });

  /// Null: as tall as [child] with room around it.
  final double? height;
  final Widget child;
  final Alignment alignment;
  final bool scrim;

  /// Rows of text under the glass, so the blur shows.
  final bool content;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final type = context.type;
    final g = _G(context.design.zh);
    return ClipRRect(
      borderRadius: BorderRadius.circular(Radii.card),
      child: SizedBox(
        height: height,
        child: Stack(
          children: [
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [t.bgDeep, t.bg],
                  ),
                  border: Border.all(color: t.borderSubtle, width: hairline(context)),
                  borderRadius: BorderRadius.circular(Radii.card),
                ),
              ),
            ),
            // Content under the glass, so the blur shows.
            if (content)
              Positioned(
                left: Space.x4,
                right: Space.x4,
                top: Space.x4,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Eyebrow(g('Recent', '最近')),
                    const SizedBox(height: Space.x2),
                    for (final (name, set) in [
                      (g('Squat', '深蹲'), '120 × 5'),
                      (g('Bench press', '卧推'), '85 × 5'),
                      (g('Deadlift', '硬拉'), '160 × 3'),
                      (g('Overhead press', '推举'), '55 × 6'),
                    ])
                      Padding(
                        padding: const EdgeInsets.only(bottom: Space.x2),
                        child: Row(
                          children: [
                            Expanded(child: Text(name, style: type.heading)),
                            BigNum(set, unit: 'kg', size: NumSize.inline, fit: false),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            if (scrim)
              Positioned.fill(
                child: ColoredBox(color: t.scrim.withValues(alpha: t.isDark ? 0.62 : 0.4)),
              ),
            if (height != null)
              Positioned.fill(
                child: Align(alignment: alignment, child: child),
              )
            else
              Padding(
                padding: EdgeInsets.only(
                  top: Space.x14,
                  bottom: alignment == Alignment.bottomCenter ? 0 : Space.x8,
                ),
                child: Align(alignment: alignment, heightFactor: 1, child: child),
              ),
          ],
        ),
      ),
    );
  }
}

// ---- States ----

List<Widget> _states(BuildContext context, _G g) {
  final s = Strings(context.design.language);
  return [
    SectionLabel(g('Empty', '空状态')),
    FittinCard(
      child: EmptyState(
        icon: Icons.history_rounded,
        title: g('No workouts yet', '还没有训练记录'),
        body: g('Your finished workouts appear here.', '完成的训练会出现在这里。'),
        action: g('Start a workout', '开始训练'),
        onAction: () {},
      ),
    ),
    const SizedBox(height: Space.cardGap),
    FittinCard(
      child: EmptyState(
        icon: Icons.layers_rounded,
        tag: s.t('comingTag'),
        title: s.t('comingPlansTitle'),
        body: s.t('comingPlansBody'),
      ),
    ),
    SectionLabel(g('Error', '出错')),
    FittinCard(
      child: ErrorState(
        title: g('Could not load your history', '无法读取训练历史'),
        body: g('Nothing was lost. Check the connection and try again.', '没有丢失任何数据。请检查连接后重试。'),
        onRetry: () {},
      ),
    ),
    SectionLabel(g('Loading', '加载中')),
    const SkeletonCard(leading: true),
    const SizedBox(height: Space.cardGap),
    const SkeletonCard(lines: [0.3, 0.7]),
    const SizedBox(height: Space.cardGap),
    Row(
      children: const [
        Expanded(child: SkeletonCard(lines: [0.5, 0.8, 0.4], height: 132)),
        SizedBox(width: Space.cardGap),
        Expanded(child: SkeletonCard(lines: [0.5, 0.8, 0.4], height: 132)),
      ],
    ),
    SectionLabel(g('Settings rows', '设置列表')),
    RowGroup(
      children: [
        SettingsRow(icon: Icons.straighten_rounded, label: s.t('unit'), value: 'kg', onTap: () {}),
        SettingsRow(
          icon: Icons.translate_rounded,
          label: s.t('language'),
          value: g('English', '中文'),
          onTap: () {},
        ),
        SettingsRow(
          icon: Icons.view_agenda_outlined,
          label: g('Logging', '记录方式'),
          sub: g('Card logger: swipe up to log', '卡片记录：上滑记录'),
          onTap: () {},
        ),
        SettingsRow(
          icon: Icons.delete_outline_rounded,
          label: g('Delete all data', '删除全部数据'),
          danger: true,
          onTap: () {},
        ),
      ],
    ),
    SectionLabel(s.t('appearance')),
    const PalettePicker(),
    const SizedBox(height: Space.x4),
    const _GlassSlider(),
  ];
}

class _GlassSlider extends StatelessWidget {
  const _GlassSlider();

  @override
  Widget build(BuildContext context) {
    final design = context.design;
    final s = Strings(design.language);
    return FittinCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(s.t('glassOpacity'), style: context.type.heading)),
              BigNum(
                '${(design.glassOpacity * 100).round()}',
                unit: '%',
                size: NumSize.inline,
                fit: false,
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            s.t('glassOpacitySub'),
            style: context.type.label.copyWith(color: design.tokens.fgMuted),
          ),
          Slider(
            value: design.glassOpacity,
            min: Glass.minOpacity,
            max: Glass.maxOpacity,
            onChanged: design.controller?.setGlassOpacity,
          ),
        ],
      ),
    );
  }
}
