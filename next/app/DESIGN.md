# Fittin 2.0 design

The look of Fittin 1.6, made better. Every screen of the app follows this file; when a
screen needs something this file does not say, decide it in the same spirit and add it
here in the same commit.

Reference: the 1.6.0 app (`git show v1.6.0:lib/src/presentation/...`) and its screenshots
in `~/fittin-ref-shots/`. The 1.6 code is our own: port it, do not redraw it from memory.

## 1. Intent

**An editorial training journal for a serious lifter.** Dark, warm, quiet paper-and-brass
surfaces; numbers set like a magazine sets headlines; one accent that always means "this
is the thing to do now". It should feel calm at 6 a.m. and readable between sets with a
racing heart and chalk on the thumb.

Seven rules:
1. **The number is the hero.** Weights, reps and maxes are set in the palette's number
   font, large, tabular. The unit is small and dim. Labels never compete with numbers.
2. **One accent per screen.** The accent marks the single primary action or the current
   state (the current set, the active tab, the Start button). Everything else is ink,
   dim ink and hairlines.
3. **Quiet chrome.** Hairline borders, no drop shadows on cards, no filled grey boxes.
   Depth comes from the canvas glow and the glass of floating things (tab bar, sheets,
   the set card).
4. **Eyebrow, title, content.** Every screen and card opens with a small letter-spaced
   eyebrow (where am I), a title in the display font (what is this), then content.
5. **Thumb first in the gym.** In the session every action a lifter needs between sets is
   in the lower 55% of the screen and at least 56 px tall. Elsewhere at least 48 px.
6. **Honest states.** Every screen has a designed empty, loading and error state. Nothing
   is ever shown as 0 when it is unknown: unknown is "—" or an invitation ("Enter your
   max"), never a made-up number.
7. **Both languages are first-class.** Every screen is checked in English and Chinese at
   320 and 390 px wide. Chinese is never uppercased and letter-spaced only in eyebrows
   (0.4).

## 2. Tokens

### Colour
Port `FittinTheme` and all eight palettes from 1.6 `theme/fittin_theme.dart` unchanged in
value (Obsidian Brass default, Porcelain Ink the light one), including custom palettes
(`domain/models/custom_theme_palette.dart`). Use the semantic roles only; no raw colours in
screens except the Olympic plate colours and white QR backgrounds.

Role use:
- canvas `bg` / `bgDeep`; cards are line drawings on the canvas (no fill, a `borderHi`
  hairline), a highlighted card fills with `surface`; raised things (sheets, the set card,
  the tab bar) `surfaceSolid`/`surfaceHi` with glass.
- text `fg` (primary), `fgDim` (secondary), `fgMuted` (labels, units, eyebrows), `fgFaint`
  (disabled, placeholders).
- `accent` + `accentInk` for the one primary action; `accentDim` for selected chips and the
  current-set glow; `borderHi` for card hairlines.
- set states: `setCompleted`, `setSkipped`, `setCurrent`, `setUpcoming`; gestures:
  `gestureLog`, `gestureSkip`, `gestureNavigate` (as 1.6).
- `restWithin` and `restOver`: the rest before and after its planned end, nothing else.
- `success` for PRs and "done"; `warning` for "needs your attention"; `danger` only for
  destructive actions and failed sets.

### Canvas
Every root screen sits on the **canvas**: a vertical gradient `bgDeep → bg → mix(bg,
bgDeep, .48)` (1.6 `DashboardPageScaffold`) plus two very soft radial glows that do not
scroll: top-right `accent` at 7% opacity, radius 0.9 × width; bottom-left `chartSeries[1]`
at 4%, radius 0.8 × width. On light palettes the glows are 4% and 2%. The glows are what
make the black feel warm and deep instead of flat; keep them subtle.

### Glass
Floating surfaces (tab bar, bottom sheets, the session set card, the top bar once content
scrolls under it): `surfaceSolid` at the user's glass opacity (Me → Appearance, default
0.72) over a backdrop blur of 24, a hairline `borderHi` at 35%, and a top inner highlight
(linear gradient white 6% → 0 over the first 40% of the height; on light palettes black
3% → 0). The glass-opacity setting from 1.6 must really change this.
Only a surface that floats over content that moves or shows under it blurs (tab bar, toasts,
pinned bars, the rest pill): the phone draws a blur again in every frame. The set card,
header buttons, sheets and dialogs use the same fill mixed with the canvas
(`GlassSurface(frosted: false)`); it looks the same and swiping stays
smooth.

### Shape and space
- Radius: cards 18 (`radius`), inner elements 10 (`radiusSm`), pills 999, the set card 28,
  sheets 28 top corners.
- Hairline: 0.75 px (1 px on devices with pixel ratio < 2).
- Spacing scale (4-pt): 4, 8, 12, 16, 20, 24, 32, 40, 56. Page side padding 20 (16 below
  360 px wide). Card padding 18. Gap between cards 12; between sections 32.
- Content width at most 430 on every screen. From 840 px wide, root screens become two
  columns of at most 430 each with 24 between them (`PageScaffold(wide: true)` with
  `TwoColumns`): the cards keep the width of a phone, and the left column is read before the
  right one. Today: hero left, the rest right. Progress: the lifts left; milestones, other
  lifts and links right. Body: numbers left; photos and log right. Me: you and training
  left; look and data right. Session: the set left, all exercises and the notes right.
  Lists, editors and sheets stay one centred column.

### Type
Families come from the palette (1.6): display, number and UI fonts, with Noto Sans SC as
the Chinese fallback. Bundle the 1.6 fonts (`assets/fonts/`, OFL licences included).

Six text sizes plus three number sizes, nothing else:

| Token | Size / line | Family | Weight | Use |
|---|---|---|---|---|
| `display` | 34 / 38 | display | palette | screen titles |
| `title` | 26 / 30 | display | palette | card titles, sheet titles, workout name in the hero |
| `heading` | 17 / 22 | UI | 600 | section headings, exercise names in lists |
| `body` | 15 / 21 | UI | 400 | text |
| `label` | 13 / 18 | UI | 500 | secondary lines, buttons, chips |
| `eyebrow` | 11 / 14 | UI | 500 | eyebrows (1.6 `eyebrowStyle()`, one size up): written in sentence case, no case change; letter-spacing 1.8 EN, 0.4 ZH (12 / 16) |
| `numHero` | 64 / 64 | number | palette | the weight on the set card, the max in a deep dive |
| `numStat` | 30 / 32 | number | palette | stat cards, summary stats, the rest |
| `numInline` | 17 / 22 | number | 500 | weights and reps in rows and lists |

- One size stands between them: the reps on the set card are 44 (`numberAt`), next to the weight
  at 64. At 30 they looked like a footnote of it, at 64 the line did not fit a phone.
- Display letter-spacing −1 (−0.5 for mono), as 1.6; numbers −1.5 (−0.5 mono) at hero size,
  0 at inline size.
- All numbers use tabular figures (`FontFeature.tabularFigures()`). Fraunces and Instrument
  Serif have no `tnum` feature, so numbers that change in place (`RollingNumber`) set each
  digit in a slot as wide as "0"; static numbers keep the font's own figures.
- Font axes (`typography.dart` `fontAxes`): Fraunces `opsz` = the font size (9–144, so 64 at
  `numHero`; 144 at every size made small numbers too fine) and `SOFT` 50 on every number
  (0 on text), `WONK` at its default; Inter `opsz` = the size (14–32). The weight is never an
  explicit `wght` axis: the engine maps `fontWeight` onto `wght`, and an explicit axis would
  win over a later `copyWith(fontWeight: …)` (old weight, synthetically emboldened).
- Units sit on the number's baseline at 0.42 × its size (min 11), `fgMuted`, one space
  before: `102.5 kg` (the bundled fonts have no thin space U+2009/U+202F, so it is a normal
  space at the unit's smaller size). Bodyweight sets show "BW" or "自重", never "0 kg".
  A percent sign in running text has no space before it, in both languages: "85% of your
  5RM", "Back-off −10%". Only a `BigNum` sets it as a unit (63 with a small %).
  Delta triangles ▲ ▼ are painted, not typed (only Inter and JetBrains Mono have them).
- Chinese: the bundled `NotoSansSC-AppSubset.ttf` (≈ 345 KB, every Han character the app's
  sources, plans and the 1.6 subset use; made by `tool/subset_cjk_font.py`, rerun after
  adding Chinese text, a test checks it) is the fallback of every style, so Chinese never
  waits for a platform font; user-typed characters outside it fall back to the platform's
  CJK font. The full Noto Sans SC (≈ 10 MB) is too big for the web bundle; all fonts
  together are ≈ 2 MB. Chinese eyebrows are 12/16 (Han at 11 px loses strokes); display,
  title and heading tracking is 0 in Chinese.
- Eyebrows are sentence case as 1.6 wrote them ("Next session", "Cycle", "Squat e1RM",
  "Built-in"); no style upper-cases them. Short all-caps stay only where 1.6 had them on
  purpose and are written so in the strings: the tab labels (TODAY, PLANS, PR…), the
  session's "SET 1 / 4" pill.
- Weights: no trailing ".0" (100 kg, 102.5 kg); lb the same.
- Estimated maxes and their changes are shown to the nearest 0.5 kg or 1 lb everywhere
  (`estimateText`, `estimateNumber`, `roundEstimate` in `app/format.dart`): the estimate is
  not better than that. Weights really lifted stay exact.
- Durations: clocks that run (session, rest) `m:ss`, from an hour on `h:mm:ss`; a finished
  workout is always in minutes ("67 min", "67 分钟", `durationText`), in lists and on the
  summary.
- Dates: EN "Sun 21 Dec", ZH "12月21日 周日"; the full date (Today's eyebrow,
  history rows' detail) EN "Sunday, 21 December", ZH "12月21日 周日".
- Text scale up to 1.3 must not overflow anywhere; numbers shrink to fit their box before
  anything wraps.

### Icons
Material rounded icons (`Icons.*_rounded`), 22 px in lists and bars, 20 in chips, stroke
colour `fgDim` unless active. No emoji.

### Motion
- Durations: 120 ms (press), 220 ms (small state), 320 ms (cards, sheets), 450 ms (route).
- Curves: `easeOutQuart` for entering, `easeInCubic` for leaving, a spring (stiffness 520,
  damping 32) for the set card returning after a cancelled swipe.
- Route into the session: 1.6's slide 0.15 + fade over 450 ms. Other routes: fade-through
  320 ms.
- Numbers that change (weight stepper, rest countdown, cycle %) roll vertically digit by
  digit over 220 ms.
- Plates slide onto the bar from the sleeve end when the weight changes (as 1.6's splash).
- A screen at rest schedules no frames; clocks tick once a second. Nothing loops except the
  shimmer while something loads: the dot of an open workout pulses twice when its card
  appears, then stays still. What ticks (the rest pill) is a `RepaintBoundary`.
- `MediaQuery.disableAnimations` turns every one of these into an instant change.
- Haptics: light impact on Done/Log, selection click on steppers and chips, medium impact
  when a rest ends.

## 3. Components (`lib/design/components/`)

Port from 1.6 where named; each component lives in its own file and appears in the
gallery screen. The gallery opens with `?screen=gallery` on the web (one part with
`&section=type|surfaces|actions|numbers|logging|equipment|overlays|states`) and from Me in
debug builds; it needs no core. Web builds also take `lang=en|zh`, `palette=<id>`,
`textScale=<0.8–2>` and `tab=<id>` in the address, shown but never saved (for previews and
`tool/shots.py`). Names that clash with Flutter's get a `Fittin` prefix (`FittinCard`,
`FittinChip`, `FittinSegmented`, `FittinStepper`, `FittinTabBar`, `FittinDialog`,
`FittinCanvas`, `showFittinSheet`).

- `Canvas` — the background above; wraps every root screen.
- `PageScaffold` — canvas + safe area + 430 column + side padding (1.6
  `DashboardPageScaffold`); variants `root` and `detail`.
- `ScreenHeader` — eyebrow, display title, optional subtitle, optional trailing actions
  (1.6 `DashboardScreenHeader`). Detail screens get a 44 px round glass back button left of
  the eyebrow (1.6 `DashboardBackButton`). Root actions sit right of the title, centred on
  its first line, only when both fit on one line; otherwise (and on headers narrower than
  320 px) they move up to a 48 px line with the eyebrow and the title keeps the full width.
  A title never wraps because of buttons.
- `Eyebrow`, `SectionLabel` (eyebrow with 32 px space above and a right-aligned optional
  link "View all ›").
- `Card` (`FittinCard`) — 1.6 `DashboardSurfaceCard`: a line drawing on the canvas, no
  fill, a hairline of `borderHi` at full strength (0.75 px), radius 18, padding 18.
  `highlight` (the hero of Today, a selected card) fills with `surface` at 0.6 × the glass
  opacity (clamped 0.35–1), without 1.6's blur, so the glass slider also moves these
  cards; `glow` adds a faint `accent` radial glow in the top-right corner over that fill;
  `selected` = highlight + an `accent` hairline at 60%. Cards never blur. `flat` (solid, no line)
  and `glass` are for sheets and overlays. `onTap` shows a `pressedOverlay` and scales to
  0.985 over 120 ms. Hairlines elsewhere: 1 px controls (stepper buttons, secondary and
  outlined buttons) use `border` as 1.6; card-like frames (glyph discs, tags) `borderHi`.
- `StatCard` — eyebrow, `numStat` value + unit, optional delta (`FittinDelta`: ▲ success,
  ▼ danger, = fgMuted) and a caption. The delta is one line: when "▲ 5 kg in 30 days" does
  not fit, it takes its short form "▲ 5 kg · 30 d" / "▲ 5 kg · 30 天" (`overShort`), and
  failing that the measure goes whole to a line of its own (`FirstFit`) — never a ragged
  wrap, never an ellipsis. A bodyweight change is neither good nor bad: `neutral`,
  arrow and number in `fgDim`; green and red are for e1RM and volume.
- `BigNum` — number + unit on one baseline (1.6 `FittinBigNum`), sizes `numHero`,
  `numStat`, `numInline`.
- `Chip`, `Segmented` (1.6 `FittinChip`, `FittinSegmented`): pill, 36 px tall, selected =
  `accentDim` fill + `accent` text. Their touch areas are 48 px tall around the visible pill;
  the segmented control is a 40 px hairline track with a sliding `accentDim` thumb, equal
  segments.
- `PrimaryButton` — accent pill, 56 px tall, label 15/600 `accentInk`, a soft accent glow
  (blur 32, 22%) under it (1.6 `PremiumPrimaryButton`); `SecondaryButton` — hairline pill;
  `GlassIconButton` — 44 px round glass inside a 48 px target (1.6 `GlassActionButton`),
  optional `active` (accent icon) and unread dot; `TextAction` — 48 px tall text button,
  `fgDim` (or `accent`). Pressed = `accentPressed` fill (primary) or the card press
  overlay; disabled = `inkFill` (`fg` at 7%, 6% on light palettes; `surfaceHi` is white
  on Porcelain Ink and looked live) + `fgFaint`, no glow; skeletons use the same ink;
  loading = a spinner before the label.
- `Stepper` — round 56 px −/+ buttons around a `BigNum`; long press repeats (every 90 ms
  after 400 ms). `StepPill` — the same buttons at the ends of one 56 px pill with what they
  change between them ("± 2.5 kg", "reps"); the number itself stands elsewhere.
- `NumberPad` sheet — 3×4 keys 64 px, decimal key, backspace, a unit toggle and a row of
  quick values (last time, aim, ±2.5); the value shows in `numHero` at the top.
- `NumberKeys` — the keys without a sheet, docked under a form and typing into its active
  field: 1–9, point and 0 on the left; delete and one tall accent key (Next) on the right.
- `RpeRuler` — one 56 px pill with ticks from 6 to 10 in halves and the whole numbers over
  theirs; the thumb is a 46 px ring in `accent`. Tap, drag, or tap the thumb to clear; the first
  stop "<6" opens the picker. Nothing is chosen at first. What a value means ("2 reps left",
  `rpeMeaning`) stands over it, written by the screen.
- `SessionDock` — undo, one `PrimaryButton` of 64 px (`shrink`: its words get smaller before they
  are cut) and more, at the bottom of a screen that is used with one hand.
- `ActionTile` / `ActionGrid` — an icon over a word or two, four in a row; `active` when there is
  something behind it already (a note), dimmed when it cannot be used now.
- `ProgressStrip` — 2–3 px rounded bar (`accent` on `borderSubtle`).
- `SetRail` — one segment per set, 6 px tall, 3 px gaps, states coloured by role; the current
  set has a 2 px `setCurrent` ring and is 10 px tall; tap selects; long press shows
  "102.5 × 5 @8". Warm-up segments are narrower (6 : 10); upcoming sets are `setUpcoming`
  at 34% (warm-ups 22%). The rail is one 48 px tall touch target; screen readers hear
  "set 4 of 6" and can step through it.
- `PlateBar` — the loaded bar, put together from parts rendered in Blender (`tool/models`,
  measured after the bar, the calibrated plates and the 2.5 kg collars of IPF meets; no maker's
  name). It draws what the core's `Plates` says, never computes its own. Colours for kg are the
  rule book's (25 red, 20 blue, 15 yellow, 10 green, 5 white, 2.5 black, 1.25 and less chrome);
  lb plates are grey iron. White letters, black ones on yellow and white. Sizes:
  - `stage` 170 px (session card): one sleeve close up, 40° from the end of the bar and 11° from
    above; the shaft fades out on the left. The plate faces show their weight.
  - default 96 px (cards, sheets): the same view, smaller.
  - `compact` 64 px (lists): the whole 2.2 m bar from the front in its true proportions.
  Plates keep their true thickness, so they can be counted; a load that does not fit the sleeve is
  squeezed, never cut off. A weight nobody makes gets a blank iron plate with its number. When the
  load changes, plates that stay do not move, the others slide off, the new ones on (320 ms, or
  450 ms for both; none with reduced motion). Caption "Per side 20 · 15 · 2.5".
- `DumbbellGlyph` — rendered the same way: rubber heads with twelve flats, a knurled steel handle
  and the weight engraved on a steel plate. 13 sizes from 1 to 100 kg; two of them side by side when
  the weight is per hand, one when it is the total. 150 px on the `stage`, 90 `large`, 64 in lists.
  Letters on equipment are Inter 700 in every palette, like the rendered ones.
- `BodyweightGlyph`.
- `TabBar` — 1.6 `glass_bottom_nav.dart`: floating glass pill, 64 px tall here (52 in 1.6
  was too small for gym hands), max width 398, 12 px above the safe area; six tabs Today,
  Plans, AI, PR, Body, Me with the 1.6 icons; the active tab is an `accent` capsule with
  `accentInk` icon and label; inactive labels hidden below 400 px width. Labels are 1.6's
  capitals in English (TODAY, PLANS, AI, PR, BODY, ME; 10 px, 600, tracking 0.4; screen
  readers get the word, not the capitals) and 今天 计划 … at 11 px; large text shrinks to
  fit the tab rather than being cut. The capsule fills its
  sixth of the bar and slides to the new tab over 320 ms with a soft accent shadow. Below
  360 px wide the bar keeps 12 px (not 16) from the screen's sides, so each tab is still
  48 px wide on a 320 px phone.
- `Sheet` — glass, radius 28 top, grab handle 38 × 4, title in `title`, max 0.9 height.
- `Dialog` — glass card, title `title`, body `body`, actions right-aligned; destructive
  action in `danger`.
- `Toast` — glass pill above the tab bar, 3 s, optional action (replaces Material snackbars:
  `AppState.say` shows a toast).
- `SettingsRow` / `RowGroup` — 56 px rows (icon, label, optional sub line, value, chevron) in
  a card with hairlines inset to the label (12 px above and below a row with a sub line);
  `danger` rows in `danger`. A value too long for the line goes
  under its label.
- `PaletteTile` (`PalettePicker` in the gallery, a grid of two on Me → Appearance) — a small
  canvas of its palette with "Aa" in its display font, "142.5" in its number font and four
  swatches; the chosen one has an `accent` border and a check. The glass goes from 0.35 to
  1.0, default 0.72 (1.6's default 0.3 made text over content hard to read).
- `PlatePicture` — one rendered plate (the parts of `PlateBar`) standing on the floor, its
  weight in numbers under it; a size the gym does not have is there as a shade (20%). Small
  plates are drawn larger than they are, so a 0.25 can still be seen. `EquipmentGlyph` — one line drawing for each
  kind of equipment (barbell, dumbbell, kettlebell, cable, machine, bodyweight, band, other).
- `TrendChart` — values over days: every value a muted dot of 5 px (3 px for a year), and one smooth `accent` line
  (their average) with a soft fall-off below, that never swings past a day; three or four
  hairlines with round values; first, middle and last day under them. A finger on it shows a
  day, its value and its average beside the point. `TrendLegend` names dot and line.
- `Skeleton` — hairline cards with a slow shimmer of `surfaceHi` (1.2 s); same size as the
  loaded content so nothing jumps.
- `LineChart`, `BarChart`, `Sparkline` (`charts/`) — values over time on hairlines, the unit
  over the axis, dates in words under it. A line is 2 px, smooth, and never swings past its
  points; more than one line is named at its end. A tap or a drag chooses a point: a
  hairline, a ring, and a glass card with the number, its set and its day, which opens the
  workout. Bars are thin, from zero, the chosen one in the `accent`. One point stands alone
  with its value; without any, `EmptyChart` says what is missing. For a screen reader the
  chart is one value that goes up and down through its points.
- `EmptyState` — a fine-line illustration (32 px stroke icon in a 72 px hairline circle),
  `heading`, one `body` line, one action.
- `ErrorState` — same shape with `warning` icon, what failed in plain words, Try again.

### Shell and app-wide decisions (made while building the design system)
- Six tabs over an `IndexedStack`, so each tab keeps its scroll and state. Tabs not built yet
  show an `EmptyState` with a "Coming in 2.0" tag.
- Content clears the tab bar through `ShellInsets` (bar 64 + 12 gap + the safe area); toasts
  sit above it.
- The core keeps the palette, the glass and the lifter's palettes (they are part of a backup).
  The prefs `palette`, `glassOpacity` and `customPalettes` are a copy for the first frame. An
  alpha user with the light theme starts on Porcelain Ink. The web page
  paints the palette's `bg` before the first frame (`web/index.html`) and uses
  `viewport-fit=cover` as 1.6 did.
- Screens whose body does not scroll (the session) get a compact 56 px bar: round glass
  back, title in `heading`, actions right; scrolling screens get the full `ScreenHeader` as
  their first item. A bottom action bar sits on a fade of the canvas, not a hard edge.
- Floating glass (tab bar, toasts, dialogs) has one soft shadow; sheets rise from the edge
  without one; cards never have one.

## 4. Key screens

These five are built first and checked by the user next to 1.6 before anything else.

### 4.1 Today (tab 1)
Scroll view on the canvas. Top to bottom:
1. **Header row**: eyebrow = the date ("Sunday, 21 December" / "12月21日 周日"); below it the
   greeting in `display`: "Good evening" or "Good evening, Yiming" when a display name is set
   (1.6 computed it but never showed it). Right side: the milestone trophy `GlassIconButton`
   only when there are unread milestones (1.6), and the share button when a plan is active.
2. **Hero card** (1.6 `today_workout_hero_card`, made richer). A highlighted `Card`
   (the `surface` fill) with a faint accent glow in its top-right corner:
   - eyebrow "Next session · Week 3 · Day 2" with an `accent` dot + "In progress"
     when a workout is open; calendar `GlassIconButton` top-right ("Choose today's workout").
   - On a narrow screen the eyebrow leaves out the day ("Next session · Week 3"; the strip
     below has it) rather than touch the button.
   - workout name in `title`, here at 30/34 as the one big thing on the screen (e.g. "Bench Focus"), plan name in `label` `fgDim`.
   - The week as a strip of equal segments, one per training day (done, today, to come),
     with "Day 2 of 4" right-aligned in `label`. How far the whole program is stands in the
     Cycle card, so the hero does not say it twice.
   - **The day's work** (new in 2.0): one row per exercise, at least 54 px, hairlines
     between: name in `heading` with the scheme under it in `label` ("3 × 5", AMRAP
     "4 × 3+", a range "3 × 8–12"), the weight right in `numInline`; unknown weights as
     "Enter max" or "Your choice" ("自选") in `fgMuted`. Sets of as many reps as
     possible without a least number are "4 × max" ("力竭"), but "5/3/1+" after fixed sets
     (`repsText`, shared by every screen). No T1/T2/T3 tag: the core does not send a
     tier. A tap on a weight opens "Why this weight". At most 5 rows, then
     "+ 2 more" (the whole day with every set in a sheet). While the core works the weights
     out they are skeletons beside the names, which are there at once; when they cannot be
     read the names keep a "—" and a last row says so with Try again.
   - footer: "≈ 65 min · 4 exercises" in `label`, and the `PrimaryButton` "Start workout" /
     "Resume · 7 of 18 sets".
   - An open workout shows what was done under each name, grouped by weight as History
     writes sets ("97.5 × 3, 3, 3, 4", `shortSets`), and "3 / 5" or a check on the right.
     While its rest runs the pill floats right above the tab bar and the page ends that
     much lower, so its last rows are never stuck under it.
   - The calendar button opens "Choose today's workout": the days of this week, the next
     one marked, done ones checked. Above them days of earlier weeks that were given
     back ("From week 2": Train it now, Leave it out), below them "Skip Day 2 this week",
     which asks once: nothing is recorded and no weight moves.
   - **No plan**: the same card with eyebrow "No active plan", title "Choose a training
     plan", body line, buttons Browse plans (primary), Free training, Record cardio (1.6).
3. **Two stat cards side by side** (1.6): Cycle — eyebrow "Cycle", `numStat` "42%",
   `ProgressStrip`, "week 5 of 12"; e1RM — a pager over the milestone lifts: eyebrow
   "Squat e1RM", `numStat` "152.5 kg", delta "▲ 5 kg in 30 days" ("▲ 5 kg · 30 d" when
   narrow), dots. Hidden when there is
   no data (never zeros).
   A program of one repeating week shows "This week" and "Round 3 · Week 1"; while a program
   of several blocks is read the Cycle card is a skeleton of its size, so nothing jumps.
4. **Recent sessions**: `SectionLabel` "Recent" + "History ›"; the last 3 finished workouts
   in one card, as the rows of History (4.5) with the month ("Dec") under the day → record
   detail. Without a finished workout there is no History link, only one quiet line; if
   only discarded workouts exist the link is "Put away ›".
5. **Quick actions**: two tiles, Free training and Record cardio (1.6; until cardio is built
   the tile is quieter and says "Coming in 2.0"). Not shown without a plan: the hero has
   both.
6. **Your maxes**: one row, with how many are still to enter ("2 to enter"), opening the
   sheet where they are changed.
Bottom padding clears the tab bar.

### 4.2 Plans (tab 2)
**Library**: `ScreenHeader` eyebrow "Programs", title "Training plans", trailing glass
buttons: + (new), paste, scan. `Segmented` All / Built-in / Custom. The active plan first,
as a larger card: eyebrow "Active · Week 5 of 12", name in `title`, `ProgressStrip`,
"Next: Bench Focus". Then plan cards: eyebrow "Built-in" / "Custom", name in `title`,
description 2 lines `fgDim`, tags (first three day names as hairline chips), a stats row of
three mini stats (eyebrow + `numInline`): Days/week, Weeks, Exercises.
**Detail**: back + eyebrow Built-in, name in `display`, description (4 lines, "Read all");
stat row; `SectionLabel` "Weekly schedule" with week chips when weeks differ (equal weeks in
a row share a chip: "Weeks 1–12"); day cards (D1 in the number font, name, "4 exercises · ≈ 60
min"; per exercise its sets in `numInline` and where the weight comes from in words) → the
day set by set (rest, warm-ups, notes). "How the weights move": lifts that move the same way
are one group: names (more than 4 fold, a tap opens them), the ladder "3 × 5+ › 4 × 3+", one
sentence per rule with ↗ (up), → (next step) or ↺ (restart). Shares are whole percents, or .5
when the plan has it. "Your maxes": the kind explained and the lifts on one line; rows with
values only for the active plan. Bottom: a floating glass pill with Edit and Share icon
buttons and `PrimaryButton` "Start plan", or an accent outlined "Active" that opens Go to
today, Restart, Stop (a dialog asks first).
**Start flow**: one sheet for all maxes. Eyebrow = the plan, title = the kind ("Your five-rep
maxes"), one line of help. A 56 px row per lift: name left, value right in `numStat` or "—";
the active row has an accent hairline and, while empty, "I don't know". `NumberKeys` are
docked under the rows; "Next" goes to the next lift and is "Review loads" on the last. Maxes
that only help to suggest accessory weights are folded behind "13 accessory maxes
(optional)". Then the review, a page: per day each exercise, its sets, the source of its
first weight, and the weight right in `numInline`. Without a weight a row has its sets and
"—"; one line under the intro says once that a dash is chosen in the first workout (the only
line when no exercise has a weight). A lift whose max was left out says "5RM not entered". Back returns to the maxes as typed; "Start plan" → Today.
A weight in the review that is not a share of a max sits in a hairline box: a tap opens the
weight pad, with the plan's or the suggested weight one tap away. Weights from the lifter's
own sets are used as they stand and say why ("From 80 kg × 8 on 3 Dec, 10% lighter"); one line
at the top says they are light on purpose. Plans that take five-rep maxes have a 5RM / 1RM
switch over the rows.
**With a plan**: ⋯ in the header holds Make a copy, Rename and Delete (the last two only for
the lifter's own; the plan that is running says "Stop the plan first"). A plan that was stopped
has a card at the top: "Stopped in week 2 of 12", its workouts and date, "Go on in week 2".
**Share**: a sheet with the QR code, always black on white with its margin, one line on how to
read it, and "Copy as text" as the only button. Too large for a code: the sheet says so and
text is the way. **Paste**: one field, checked as it changes; under it the plan (stats, days,
what is different here) and "Add to my plans". **Scan**: the camera over the whole page, on
phones only; a plan code leads to the same preview, any other says what is wrong and scanning
goes on.

### 4.2b The plan editor
Plan → day → exercise → sets, one level per page, with the path at the top ("My plan ›
Day 1"); a tap on a part of it goes there. Nothing has its own Save: Save on the first page
keeps the whole plan, and a line under the name says when that makes a copy (a built-in plan,
or the one that is running). Every change is kept on the device at once; coming back says
"Your changes are still here" with "Start over".
- **Weeks** are chips; equal weeks in a row are one chip ("1–12"). A change goes to all of
  them; "Change one week alone" splits it off.
- **Cards** (days, exercises) have one grip: drag it to move the card, tap it for Copy,
  Replace and Delete. Delete has no question, only Undo.
- **Sets** are a table (sets × reps, weight, RPE) with number keys docked under it, or text
  ("wu 1x5 50%, 1x1 @8, 4x3 -10%"). The text is checked while typing: a line under it says what
  is wrong and the place is underlined; what was typed stays. What follows a set without a rest
  is a line under its row ("then 8 at −25%"); it is set in the options of the row.
- **How the weight moves** is one sentence and a choice of patterns (stays, add when done, reps
  first, steps as in GZCLP, by RPE, with the max). "Own rules" opens the full rules, a page
  further in.
- **Problems** are one quiet line over the dock; a tap goes to the place. They are not shown
  for a plan that was just begun, until Save is pressed.
- **Undo** is a round button beside ⋯ once something was changed; its toast has Redo. ⋯ has
  "Changes", every step since the plan was opened, in words; a tap goes to it.
- **A plan saved elsewhere** never loses to a draft, nor a draft to it: a sheet says both, place
  by place ("Yours", "Saved"), and the lifter keeps the draft as a copy or uses the saved plan.
- **After a top set** sets can follow its rating: a line under their row, "90%, or 88% after RPE 9
  or more", from the options of the row. Its sheet has one switch, the two shares, and what counts
  without a rating.
- **A block** is copied whole from the options of a week, with working weights of its own.

**From outside** (Plans › the arrow): scan, paste, or **a table**. The table is on one page: a
file, pasted cells or an empty one; then the cells, and below them what they become. A tap on a
cell opens its line at the bottom; "Range" and a second tap take more cells, which get one
value, are filled down or pasted over. The numbers of the rows stay when it goes sideways. What cannot be read is marked in the cell and listed; a tap goes
there. Nothing is saved before "Make the plan". In a day the same page adds its exercises.
**To outside**: "Print or save as a page" in ⋯ of a plan; the calendar button of a day asks for
the date and gives the event to the phone.

### 4.2c Free training
From Today. Opens on the exercise finder ("What do you train today?", the ones done lately
first); then a card per exercise: name, last time, and sets × reps and weight already filled
in from it; each is a cell that opens its pad. One primary button, "Start training". The list is kept until it is started. A free workout that is open is gone on with
instead. The plan does not move.

### 4.3 Session
Full screen, no tab bar, on the canvas. In the gym it is touched a hundred times: one tap logs a
set, the next one is there at once, and nothing on the screen moves that does not have to. Layout
from the top (4.3b says how the bottom, the ruler and the rest work and why):
1. **Top bar**: back chevron (keeps the workout open), the workout's name in `label` over the
   elapsed time in tabular figures, and "Finish" as a hairline pill. Nothing else.
2. **Exercise header**: eyebrow "Exercise 1 of 4" (in a superset "A1 · Exercise 1 of 4"; "T1"
   first once the core sends a tier); the exercise name in `title` with a ▾ that opens the
   exercise list (all exercises with done/total; a tap jumps, the handle at the right end moves an
   exercise, ⋯ has the rest: add a set, note, last time, replace, skip); the `SetRail` below it.
3. **The set card** (1.6 card logger, the heart of the app): glass with 1.6's slope of light,
   a full `borderHi` hairline, radius 28; it fills the room down to the dock. Behind it the edges
   of the next two set cards peek out 8 and 16 px below (1.6 stack). Inside, top to bottom:
   - **the head** (48 px): on the left always the pill in caps "SET 1 / 4" or "WARM-UP 2 / 3",
     with a tick when the set is done; on the right the rest, once there is one. Beside the pill in
     sentence case only what it does not say ("Back-off −10%", "Top set", "AMRAP"), where it fits.
     Before the first set the swipe hint may stand on the right.
     **A set is counted one way everywhere** (card, pad, sheets, classic, summary): work sets
     among the work sets, whatever their kind, warm-ups among the warm-ups.
   - **plan and last time** on one line of 48 px: "Plan 97.5 × 3 ⓘ" (tap → "Why this weight"; in
     `accent` only when the numbers below differ from it) and at the right end "Last 95 × 3 @7"
     (tap → last time; "Last, other day" when it was not the same day of the plan).
   - **the stage**: the equipment in all the room that is left. A machine has no drawing: the
     numbers get the room.
   - **the numbers** on one line, "102.5 kg × 3": the weight in `numHero`, the reps at 44 px, on
     one baseline; a tap on either opens its `NumberPad`. A weight nobody knows is "—" and the
     button says "Enter weight", never a 0; bodyweight is "BW", and + adds load ("+10 kg"). "5+"
     and "8–12" stand there dimmed until a number is chosen.
   - **the steppers**: one row with two `StepPill`s of 56 px, "− ± 2.5 kg +" and "− reps +". The
     step is the way to the next weight the gym can load. The sign belongs there: without it
     a new lifter reads the step as the weight.
   - **the RPE ruler** with a line over it: which set it is about, and what the answer means.
     Warm-ups have none.
   - **A low card** (e.g. 320 × 640) draws the whole bar small; under 330 px of height there is no
     drawing and the card scrolls.
   - **Changing the weight** offers "Also change the 3 sets left?" where the ruler is, which keeps
     its room, so nothing moves.
   - **Gestures** (1.6, same thresholds: lock after 18 px, axis 1.15×, commit at 56 px or
     700 px/s, fly-out 140 ms): up = log (same as the button), down = skip, left = next set,
     right = previous. While dragging, the stamp LOG / SKIP / NEXT / PREVIOUS fades in ON the
     card a third down from the top (1.6 had it under the card, where the next
     cards hid it), and the hairline tints toward the gesture colour. A swipe that is not
     possible springs back. "↑ log · ↓ skip · ← → sets" shows for the first three workouts.
     A swipe may begin anywhere on the card; on the ruler only a sideways one is the ruler's.
     Screen readers get the same four as custom actions.
   - after a set is logged the card flies up as it was, the rail segment fills, and the next card,
     already current, rises into place (320 ms) — never wait on screen for the core.
   - with nothing left to do the card says so, still asks about the last set, and the button of
     the dock is "Finish workout".
4. **Classic mode** (1.6 traditional logger, chosen in Me or the set sheet): a list of the
   exercise's sets as 56 px rows (1, 2 … and W1, W2 for warm-ups | aim | done "102.5 × 5 @8" | ✓),
   the current one tinted; its lower end fades out under a low set card with the head, the numbers,
   the steppers and the ruler of the current set. The same dock is under it. The numbers stand
   always at the same place under the thumb (as in the 2.0 alpha, whose speed was liked), not
   inside the list, where they would move with every set. A long press on a row opens its sheet.
5. **Discard / finish**: Finish opens a confirm sheet showing what is not done ("3 sets are
   still open. They will count as missed.", per exercise "2 / 5"), then the summary. Discard is
   the last thing of the set sheet, on a card of its own; it asks first, and a toast has Undo.
   Warm-ups never count as "not done".
6. **Toasts** in the session stand under the top bar, never over the lower half.

### 4.3b Session: the dock, the ruler and the rest (the user's review of 2026-12-27)
The user liked the recording speed and asked for three things: a real 3D barbell and dumbbells, a
rest timer that counts **up**, and a bottom of the screen that is not cluttered. In the first round
the resting card had sixteen buttons under the numbers. Now it has a ruler, two steppers and a dock.

**The dock** (`SessionDock`; card and classic list alike) stands at the bottom, always at the same
place: three things, nothing else. `[ ⟲ ]  [ ✓ Log set ]  [ ⋯ ]`
- Undo: a 56 px round button, dimmed when there is nothing to undo.
- The one primary button, 64 px high, takes the rest of the width and says what it does now:
  "Log set", "Enter reps" (an open rep count; it opens the pad, whose key logs the set), "Enter
  weight" (nobody knows it yet; it only fills in the weight, so that it can be looked at), "Next
  set" (on a done set), "Finish workout" (all sets done or skipped).
- More (⋯), a 56 px round button, opens the **set sheet**: a grid of 4 × 2 `ActionTile`s (icon over
  label, 76 px): Skip set, Add set, Note, Not done / Remove set, Last time, Why this weight, Replace,
  Exercises. A tile that cannot be used is dimmed, not hidden, so that every tile keeps its place.
  A set the lifter added has no plan to explain: its sixth tile is "Make it a warm-up" / "Make it
  a work set". Under the grid: Add exercise, Workout note and
  Kilograms and pounds (Me's converter, whose answer the set can take over), then Card or List, and
  apart from them, last, Discard workout.
- Once a work set is done, two more rows stand under the grid, for the set on the card or else for
  the one just done, and they say what is there: **Drops** (a weight and reps for each, or "As
  planned") and **How it went** (what happened, to standard or not, reps left, machine or setup;
  a second tap takes a choice away). Neither is asked for: logging stays one tap. When the plan has
  drops, the plan line says "then 40 × 8" and the message after logging takes them with one tap.
  The correction of a finished workout has the same two rows.
- In the sheet of a warm-up: whether this exercise gets warm-ups at all (also on its own page), and
  "Leave out the open warm-ups today".
- Below Card or List, three switches for how the lifter trains on this phone: Automatic rest, Keep
  the screen on, and Rate before seeing the target.
- "Skip" is no button of its own any more: swipe down, or the first tile.

**RPE** is one 56 px ruler (`RpeRuler`) instead of ten chips: ticks from 6 to 10 in halves, whole
numbers written; tap or drag; the thumb shows the value, a tap on it clears it. The first stop,
"<6", opens the picker from 1 to 10 ("≤5.5" was wider and ran into the 6).
- It asks about the set just done, whose card has flown away: "Set 1 · 102.5 × 3" and "How hard was
  it?". It can be changed until the planned rest is over; then it belongs to the set on the card.
- For a set that is not logged yet it says "Rate it after the set"; a value chosen before is logged
  with the set.
- A chosen value is explained in words: "2 reps left".
- With "Rate before seeing the target" the plan says "@—" until the set has a value; then the line over
  the ruler has both: "You 8, planned 7".

**Help at the bar**, each there only when it has something to say:
- **"Same as last set: 102.5 kg × 5"** is a chip over the drawing. One tap fills the card and logs
  nothing. It is there when this set has no weight yet, or when the lifter lifted something else
  than the plan the set before; never only because the plan goes up from set to set.
- **A slip of the finger** is caught in the number pad: a typed weight over 1.3 times the heaviest of
  the last sets and at least 10 kg above it is asked about, in the line over the number: "1025 kg
  is 10.3 times your last 100 kg." The button gives way to two: "Keep 1025 kg" and "Use 102.5 kg" (or 225 lb;
  "Change it" when neither is near the last set). Never for the planned weight, nor when logging.
- **A tap on the bar** opens its plates: the bar, the sum, and "Per side: take off 15, add 20" since
  the set before (what comes off first, as the hands do it).
- A set for which the program has no weight because its result decides (a new five-rep max, a new
  start) says so under the exercise.

**Rest counts up.** From the moment a set is logged, until the next one is logged. The core keeps
its start with the set (`WorkoutView.rest`), so it is right after the app was closed.
- It stands at the right end of the card's head, beside the pill and not instead of it: "Rest", the
  time since the last set (`numStat`, the largest thing up there; it is read from the bar) and, dimmed,
  the planned rest ("of 3:00"). The ring around the card grows from the middle of its top edge down
  both sides. Both move once a second, in layers of their own: nothing else is drawn again.
- **Two colours, two states:** `restWithin` until the planned rest is over, then `restOver`: the
  time, the ring (now closed, and a pixel wider) and the pill outside the session all change, and "+0:25"
  stands beside the time. Never colour alone: the words differ too. In every palette the two differ
  from each other and from the accent by at least 0.095 in OKLab (a light palette's "over" is a clear orange, and a red
  accent may be as near as 0.07), and both can be read as
  small text; `design_palettes_test.dart` proves it. A custom palette gets its `success` and
  `warning`, or the next colour that is far enough from its accent.
- At the planned rest: one haptic and one sound (both can be turned off), nothing blocks, nothing
  must be closed. There is no "Skip rest" and no "+30 s": logging the next set ends the rest. An app
  that comes back late does not make up for a sound it has missed.
- Tap the time → the **rest sheet**: the planned rest of this exercise (± 15 s, and 1:00 1:30 2:00
  3:00 4:00 5:00) for this workout, "Always for this exercise", sound, vibration, "On the lock
  screen". Under the time three buttons: Pause / Go on, Start again, End rest. They are only here.
- A rest that was ended, or with "Automatic rest" off, leaves "Start rest" at the same place in the
  card's head.
- **On the lock screen** (off until it is turned on, and only then the phone asks): the same time
  counting up, "Next: 100 kg × 5", and the other colour and words after the planned rest. On Android
  one silent notification, on an iPhone a Live Activity; both are counted by the system, so they
  are right while the app sleeps. Gone when the rest is paused or ended, or the workout is over.
- An exercise without a planned rest just counts, in `fgDim`, without a ring. After a warm-up of a
  planned exercise the rest is a minute at most.
- Outside the session it goes on in a small glass pill above the tab bar, in the same colours; a tap
  goes back. After an hour it is put away.

**The stage** shows the bar as a loader sees it: one sleeve, close, from the front and a little from
the side, rendered in Blender after the calibrated plates and the bar of IPF meets; the caption says
"Per side 25 · 15 · 1.25". A change of weight slides plates on and off. Dumbbells are rendered the
same way, two of them when the weight is per hand. Card and stage share the room: the drawing is as
high as the card allows (102 to 190 px, a pair of dumbbells to 160). In lists and on cards with
less room than that the whole bar is drawn from the front, small.

**Choosing an exercise** is a page with the finder of the exercise library (`ExerciseFinder`): the
search in both languages, equipment and muscle. Before a search, for a swap the exercises like the
one replaced stand first ("Like this one"), then those done lately, then all by name. A name no
exercise has can be added as the lifter's own.

### 4.4 Workout summary (after Finish, and from any history record)
Detail screen on the canvas, entering with a gentle rise:
- eyebrow "Workout complete" (or the date for an old one), name in `display`, "Sun 21 Dec
  · 1:12 · Week 3 Day 2" in `label`.
- **Stat row**: one highlighted card with Volume "8.4 t", Sets "18 / 18", Top e1RM "152.5 kg"
  side by side, and the best set named under them ("Best set · Squat 120 × 5 @8"). Three
  separate cards were too narrow for the numbers at 320 px. What was left out is one quiet
  line below.
- **New records** (only when there are any): a card with a line for each, a cup in `success`, the
  exercise, the set, and what it beats: "Highest e1RM: 118.5 kg, before 116 kg", "Most weight for 3
  reps, before 100 kg". The set has the same cup in its table instead of the dot.
- **What the program does with this** (2.0, the part the user likes): per lift a row
  "Squat — next time 105 kg (+2.5)" with an arrow glyph; questions about maxes as cards with
  Yes / Not now.
- **Exercises**: per exercise a card: name, then a compact set table — # | weight × reps |
  RPE | e1RM; work sets are 1, 2 …, warm-ups W1, W2 …; warm-ups in `fgMuted`; skipped sets struck through `setSkipped`; the best set
  marked with a small accent dot.
- Tapping a set corrects it in a sheet ("This would change" → Apply / Keep current loads).
- Bottom: `PrimaryButton` "Done" (to Today). Undo in the
  header takes the finish back. The record from History has ⋯ (continue, delete) instead.

- **Share** (header, after Finish and from History): a sheet with the picture as it will be sent,
  "Share the picture" ("Save the picture" on the web) and "Copy as text". The picture (`ShareCard`)
  is 1080 × 1440 in the lifter's palette, always the same whatever phone it is made on: day and
  length, volume, sets and top e1RM, and the best set of up to seven exercises, records with a
  cup. Nothing about the lifter is on it.

### 4.5 History and record detail
**History** (from Today "History ›" and the PR tab "Training log"): `ScreenHeader` eyebrow
"Training log", title "History"; a month `SectionLabel` per month ("December 2026", with
"12 sessions · 96 t" right). Each month is **one** card (`WorkoutGroup`) with hairlines
between its rows, inset to the names; a row (`WorkoutRow`) is 64 px and highlights when
pressed: a date block (26 px day "21" over "Sun" eyebrow), name in `heading`, the two best
sets in `label` ("Squat 120 × 5 · Bench 85 × 5"), duration and volume right in `numInline`
14 px `fgDim`, 12 px from the text, which ends in an ellipsis. The best sets stay on one
line and a set never breaks inside (non-breaking spaces): when both do not fit only the
first is shown. Infinite scroll with skeleton rows inside the last month's card; while the
first page is read, a skeleton of a month; empty state "Your finished workouts appear here". Discarded workouts are
reached from the ⋯ menu ("Put away"), with days left and Restore.
**Record detail** = the summary screen (4.4) for that workout, plus: a tap on a set corrects it
("This would change" preview → Apply / Keep current loads). The ⋯ menu has Continue, Change
date and time (a month and two steppers; the workout keeps its length), and Delete. Delete
asks in a sheet with two cards that say what each does to the program: "Delete and train it
again" (with what would change) and "Delete only". A free workout has one button there.

### 4.6 Progress (tab 4) and its pages
Everything here answers one of four questions: how strong am I, how did it get there, what
was new, how much work is it. **Every number opens what it is made of**: an estimate its set
and the sum made with it, a week its exercises and those their sets, a day its workouts.

**Records** (the tab): eyebrow "Progress", title "Records", the calendar button right. Then
- `Segmented` "Estimated 1RM | Lifted 1RM", and under it the total of squat, bench and
  deadlift in `numHero` without a card: the number of the page. It is left out when one of
  the three has no number; nothing is guessed.
- three cards for the first three milestone lifts (short name, number, change in 30 days);
  the chosen one has the `accent` hairline and its line stands in the chart card below. A
  swipe on that card shows the next lift, dots under it, so a drag does not scrub here: a
  tap on the line chooses a point. "From 150 × 3 @9 on 23 Dec ⓘ" opens the sum.
- a note for each lift that is stuck or was left alone, always with its reason.
- the newest three milestones (day, what, what it beat, by how much), new ones with an
  `accent` dot, and "View all".
- the other lifts: five rows with a sparkline, "All n lifts".
- "Your training": Volume, Muscles, Calendar, Training log, each row with its number of now.

**One lift**: the estimate in `numHero` with its change and its source line; best single, best
set and workouts in one card; the chart with 1RM, 3RM and 5RM named at the line ends, rings
on workouts with a milestone, 3 months / 1 year / all when they differ; rep records 1–10
(heaviest, day, and what would go now; a record is grey when as much was lifted for more
reps); the workouts with it; the formula.

**Volume**: weeks or weeks of the program; chips for all, squat, bench, deadlift, other; one
card with hard sets and tonnage of the chosen week, and the one that is chosen as thin bars
over the weeks; below, the exercises it is made of. **Muscles**: 7 or 28 days; the 1.6 body from the
front, the back and the side (a tap on a name shows one large), the load as one hue from
pale to full with its legend, then all muscles with bars, since a colour alone is no
number. **Calendar**: a month (colour by tonnage, today outlined, the chosen day ringed),
8 weeks, or the weeks of the program; the workouts of the chosen day or week below. A day
is 48 px high and a seventh of the card wide, so on a 320 px phone it is 40 px wide: the one
exception to the 48 px rule. **Milestones**: by kind, lift and time, under their months.

A change of the last 30 days is always the difference of the numbers as they are shown.

### 4.6 Me (tab 6)
**Hub.** A hub says what is set, so most rows never have to be opened. Four groups, not one
long list: *you* (monogram, name, "33 workouts since 25 Oct", and the two settings everything
is written in, unit and language, as switches on the card), *Training* (the gym as its loaded
bar, two number cards for the exercise library and the milestone lifts, then logging, rest,
converter and guide), *Look* (the palettes as dots, one tap each) and *Your data*. Every row
has its current value at the right. "Account and sync" has no chevron until it can be opened.
**Gyms and plates.** The first card tries a weight: the bar as it is loaded, the weight with
− and + to the next one that can be loaded, "next step +2.5 kg · heaviest 775 kg". It changes
with every plate that is changed below, so the page explains itself. Bars are rows (one of
them can be for some lifts), plates stand in a grid of `PlatePicture`s, dumbbells and kettlebells
are rows "from, to, every". Of two ways with as many plates the heavier plates go on: 25 + 25 +
10, not 20 + 20 + 20.
**Exercise library.** Search and three filter chips stay on top; the groups are "Done lately"
and "All by name", a search has one list. An exercise's page starts with what it trains, then
two facts in a row, the last time, and the plans that use it. Any exercise can be copied; the
editor asks for the name, the equipment, the movement and the muscles (one tap: main muscle, two
taps: helps), and keeps the rest behind "More details".
**Appearance.** Every palette side by side, the lifter's own under them, the glass over a piece
of the app with real glass on it. The palette editor wears the palette that is being made. What
cannot be read is named in a sentence with the nearest colour that can and a Fix button; Save
waits until nothing is wrong.
**Data.** A restore says first which workouts would be gone, and is itself undone with one tap.
A file read back in shows what is in it and what of that is new, before anything changes.
Adding is the main button; replacing asks once more, and in a browser it offers to save a file
first. In an empty app there is one button only.
"Delete everything" asks twice, in numbers.
**The start.** The web page draws the bare bar, the app draws the same bar in the same place and
slides the plates on. The app never waits for the drawing; "Opening your training" is there only
after 1.2 seconds.

### 4.8 Body and cardio (tab 5)
One tab, two pages behind a `FittinSegmented` "Body | Cardio" under the title; the app opens
on the page that was open last. "Record cardio" on Today opens the cardio page. No coach, no
meet, no weight-class advice: these pages say what was measured and leave the rest to the
lifter. Changes of body weight are never green or red, because the app does not know which
way is good.

**Body.** One highlighted card: the last weigh-in as the hero number with its day, the change
since the one before, then the 7-day average and the change against the week before, the chart
(`TrendChart`: raw weigh-ins as muted dots, the 7-day average as the one accent line, axis
labels and units, a finger on it reads a day), the range chips and the one primary button
"Weigh in". kg or lb here is its own setting (someone may train in pounds and weigh in
kilograms); the waist follows it (cm or in). Under it body fat and waist as two equal cards
that open their chart, then progress photos, then the last five entries of the log.
- **Weigh in** is a sheet with the number pad and, as quick keys, the weights around the last
  one: a normal morning is two taps. Body fat, waist, note and date are one tap further, in a
  sheet of rows over one number pad (`FormNumberRow`).
- **Deleting** an entry shows Undo. A photo has no undo (its file goes), so it asks first.
- **The private check-in** is one row with a lock under body fat and waist; it says nothing of
  what is inside. Its page is one day: scales that save as they are tapped (a second tap takes
  one back), three numbers with where they are from, and four private entries that show only
  "Recorded". A new private entry asks for an adult's yes each time. "Clear this day" deletes
  at once, after a question, without Undo: a way back would mean it is still there.
- **Photos** are files of the app on this device and nowhere else, which the empty state
  says. Two photos make a comparison with a handle to drag; any two days can be picked.

**Cardio.** Order: what is unfinished (it can be lost, so it comes first), start (the four
last used activities as tiles, "All activities"), this week in three numbers, recent
records, then import and the routes on this device as rows.
- **Before the start** the screen says what it is waiting for. The location is asked for only
  after a tap on the button, with one sentence on what it is for; Start waits until the
  position is good to 50 m. Entering by hand is always one tap away.
- **While recording** the moving time is the hero (88 px), distance and pace under it, then the
  route as a line drawing and the laps. The controls are one dock at the bottom: Lap, Pause
  (large, the only accent), Lock. Paused: Resume and Finish. Locked: one button to hold; back
  does nothing. Auto-pause and Discard are in the ⋯ menu.
- **Pace belongs to the sport**: min/km on foot, km/h on a bike, /500 m on a rower, /100 m in
  water. What was not measured is not shown, never 0.
- **Routes** are drawn by the app itself, start as a ring and end as a dot, with kilometre
  marks; gaps in the track stay gaps. An online map is a second step that says what it sends (one
  point, the middle) and is loaded only after a yes.
- **Import** shows what is in the file before anything is saved; what is already here is
  marked and not ticked.
### 4.9 The video of a set (`lib/features/video/`)

- One video for a set. The row "Video" stands with the drops and "How it went": in the sheet of
  the set just done, and in the correction of a finished workout. Without a video it says that
  one stays on this device; with one it shows a still (44 px) and its length.
- The record of a workout shows the still (64 × 48) under the set; nothing without one.
- The player: the picture as large as it goes, a tap plays or stops. Below it the bar (the part to
  play thick, its marks in the accent, the rest faint, a dot over it for each note), one picture
  back, play (64 px), one picture on; at the ends of that row the speed (a tap goes from 1× to ½×
  and ¼×) and the scissors. Then one line of tools: Note, Draw, Compare. The scissors put "Start here" / "End here" / "Whole video" in that line. Marks
  only: the file is never changed.
- Note and Draw belong to the moment where the video stands. Two points make a line, three an
  angle in whole degrees; a point can be dragged. While drawing, only "Remove last point",
  "Cancel" and "Save drawing" are there, so the picture gets the room. Lines are accent on a dark
  edge, to be seen on any picture. Notes are chips with their time over the bar: one tap goes
  there, a second one changes or deletes it. Words stand on the lower edge of the picture.
- Compare: this set and another video side by side, each with its own bar. Play, the pictures and
  the speed are for both. The other one is silent and not kept.
- Share, "Back up this video" and delete are behind ⋯ and ask once more; the first two say that
  the original and all of it goes with it.
- Data & privacy has the row "Videos of sets": all of them in one file, and back from it. Each
  goes to its own set; what is there already is left alone, and a message counts both.
- The camera is asked for only after "Record a video". Refused: a message that says where to
  change it. A file that cannot be played is not kept. A file that is gone says so, and can be
  deleted.

### 4.10 The assistant (AI tab, `lib/features/agent/`)
Four states of one tab, with one primary action each:
- **No model**: eyebrow "Assistant", title "Ask your training log". A glowing card shows a
  question in a bubble and, under it, the lifter's own estimated 1RM with its change, so the
  promise is shown with real numbers (without a log: three questions). Then three points
  (numbers from your log, you confirm every change, every change can be undone), and beside a
  lock, in two sentences, what is sent where. "Connect a model" is pinned above the tab bar.
- **An empty conversation**: "What do you want to know?", a dot with the model's name, and
  three or four questions about the lifter's own lifts, muscles and plan, each its own card.
- **A conversation**: a 56 px line with its title, Conversations and New. Questions are
  bubbles on the right (`surfaceHi`); answers are plain text on the canvas, not boxes.
  What was looked up is one quiet line ("Read 3 things in your log") that opens. A chart is
  drawn by the app from the log, never by the model. The list stays at the newest message
  until the lifter scrolls away; "Latest" brings it back.
- **The browser forgot the key**: the conversation can be read, and in the composer's place
  stands "Enter key".

The **composer** is a glass pill above the tab bar or the keyboard. Its one round button sends;
while the assistant works and nothing is typed it stops, and what is typed then goes along
with the next step.

A **proposal** is the only card with buttons in a conversation: "Suggested change", what it is
about, before → after (one weight as `numStat`, otherwise rows), why, in `warningSubtle` what
the plan does differently because of it, then "Not now" and the primary "Confirm". Decided, it
is one line: a check or a dash, before → after, Undo. **Changes** lists all confirmed ones.
The colours of a palette are discs, not codes; one that changes shows its old colour on the left
half. A confirmed palette is put on at once, and Undo puts the old one back. A changed plan says
where it goes: a new plan, while the current one goes on. Under the last answer stands what the
service counted for it ("4.5k tokens"), when it tells.

**Old workouts from a table** (Me, data): files or pasted cells first, one card each. Under
its name stands what the core could not know, as a question with the answers beside it (order
of the dates, kg or lb, which column), then the rows that cannot be read, by their number in
the file. When nothing is open, three numbers (new, here already, left as is), the button, and
the newest workouts that would come. A question stays after its answer, so it can be changed.

## 5. Everything else

Every other screen is built in step T–X from the same components, following the 1.6
structure in `~/fittin-ref-shots/` and the inventory in `next/PARITY.md`. Rules:
- root screens: `PageScaffold.root` + `ScreenHeader` (eyebrow, display title);
- detail screens: back button + `ScreenHeader`;
- settings lists: grouped `Card`s with 56 px rows (icon, label, value, chevron);
- charts: the components of `charts/` (§3), always with axis labels and units;
- forms: labels above fields, fields are hairline-boxed `surface` 52 px, errors in
  `danger` under the field.

## 6. How a screen is checked

For each screen before it is called done:
- screenshots at 320 × 640 and 390 × 844, English and Chinese, Obsidian Brass and Porcelain
  Ink (and one more dark palette for the key screens), with real sample data, plus its
  empty, loading and error states;
- text scale 1.3 at 320 px: no overflow (a widget test fails on any overflow);
- every touch target ≥ 48 px (≥ 56 in the session), checked by a test;
- palette contrast checks from 1.6 pass;
- compared side by side with the 1.6 screenshot of the same screen.
