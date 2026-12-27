/// The words of cardio, in English and Simplified Chinese.
library;

import '../../app/format.dart';
import '../../app/strings.dart';
import '../../bridge/core.dart';

class CardioStrings {
  const CardioStrings(this.s);

  final Strings s;

  String _(String en, String zh) => s.zh ? zh : en;

  String get cardio => _('Cardio', '有氧');
  String get errorTitle => _('Cardio could not be read', '无法读取有氧记录');
  String get errorBody => _('Nothing is lost. Try again.', '数据没有丢失，请重试。');

  // ---- The first page ----

  String get start => _('Start', '开始');
  String get allActivities => _('All activities', '全部项目');
  String get thisWeek => _('This week', '本周');
  String get activities => _('Activities', '次数');
  String get time => _('Time', '时间');
  String get distance => _('Distance', '距离');
  String get recent => _('Recent', '最近');
  String get all => _('All', '全部');
  String get noneTitle => _('No cardio yet', '还没有有氧记录');
  String get noneBody => _(
    'Start an activity above, or bring in what you recorded elsewhere.',
    '从上面开始一项活动，或导入你在别处的记录。',
  );
  String get import => _('Import a file', '导入文件');
  String get importSub => _('GPX, TCX, FIT or CSV', 'GPX、TCX、FIT 或 CSV');
  String get routes => _('Routes on this device', '本机路线');
  String get routesSub => _('Fittin uploads a route only when you say so', '只有你点了上传，路线才会上传');
  String never() => _('Not yet', '还没做过');
  String ago(double ms) {
    final days = _days(ms);
    if (days <= 0) return _('Today', '今天');
    if (days == 1) return _('Yesterday', '昨天');
    if (days < 14) return _('$days days ago', '$days 天前');
    return shortDateText(s, at(ms));
  }

  static int _days(double ms) {
    final day = at(ms), now = DateTime.now();
    return DateTime.utc(
      now.year,
      now.month,
      now.day,
    ).difference(DateTime.utc(day.year, day.month, day.day)).inDays;
  }

  // ---- What goes on ----

  String phase(RecordingPhase phase) => switch (phase) {
    RecordingPhaseRecording() => _('Recording', '记录中'),
    RecordingPhaseAutoPaused() => _('Paused while you stand', '静止中，已自动暂停'),
    RecordingPhasePaused() => _('Paused', '已暂停'),
    RecordingPhaseInterrupted() => _('Interrupted', '已中断'),
    _ => _('Not saved yet', '尚未保存'),
  };
  String get resume => _('Continue', '继续');
  String get review => _('Look and save', '查看并保存');

  // ---- Activities ----

  String get activitiesTitle => _('Activities', '有氧项目');
  String get yours => _('Yours', '我的项目');
  String get withRoute => _('With a route', '记录路线');
  String get byClock => _('By the clock', '只计时');
  String get newActivity => _('New activity', '新建项目');
  String get byHand => _('Enter by hand', '手动输入');
  String get startNow => _('Record now', '现在记录');
  String get copy => _('Copy as your own', '复制为我的项目');
  String get edit => _('Edit', '编辑');
  String get delete => _('Delete', '删除');
  String get deleted => _('Deleted', '已删除');
  String get options => _('Options', '选项');
  String optionsOf(String name) => _('Options for $name', '$name 的选项');
  String needs(List<String> names) => _('Needs ${_list(names)}', '必填：${names.join('、')}');
  static String _list(List<String> names) => names.length < 2
      ? names.join()
      : '${names.sublist(0, names.length - 1).join(', ')} and ${names.last}';

  String get nameEn => _('Name in English', '英文名称');
  String get nameZh => _('Name in Chinese', '中文名称');
  String get nameHelp => _('One of the two is enough.', '填写其中一个即可。');
  String get icon => _('Icon', '图标');
  String get gps => _('Record the route', '记录路线');
  String get gpsSub => _('With the position of your phone', '使用手机定位');
  String get fields => _('What it asks for', '要填写的内容');
  String get fieldsHelp => _('Tap to change: not asked, optional, required.', '点按切换：不填、选填、必填。');
  String get off => _('Not asked', '不填');
  String get optional => _('Optional', '选填');
  String get required => _('Required', '必填');
  String get save => _('Save', '保存');
  String activityProblem(CardioActivityProblem problem) => switch (problem) {
    CardioActivityProblemNoName() => _('Give it a name.', '请填写名称。'),
    _ => _('A name has at most 80 characters.', '名称最多 80 个字符。'),
  };
  String iconName(CardioIcon icon) => switch (icon) {
    CardioIconRun() => _('Running', '跑步'),
    CardioIconIncline() => _('Uphill', '爬坡'),
    CardioIconBike() => _('Bike', '自行车'),
    CardioIconRow() => _('Rowing', '划船'),
    CardioIconStairs() => _('Stairs', '楼梯'),
    CardioIconSwim() => _('Swimming', '游泳'),
    CardioIconElliptical() => _('Elliptical', '椭圆机'),
    _ => _('Heart', '心形'),
  };

  String metric(CardioMetric metric) => switch (metric) {
    CardioMetricDuration() => _('Time', '时间'),
    CardioMetricDistance() => _('Distance', '距离'),
    CardioMetricSpeed() => _('Speed', '速度'),
    CardioMetricPace() => _('Pace', '配速'),
    CardioMetricIncline() => _('Incline', '坡度'),
    CardioMetricHeartRate() => _('Heart rate', '平均心率'),
    CardioMetricMaxHeartRate() => _('Highest heart rate', '最高心率'),
    CardioMetricCadence() => _('Cadence', '频率'),
    CardioMetricAscent() => _('Climb', '爬升'),
    CardioMetricCalories() => _('Energy', '热量'),
    CardioMetricSteps() => _('Steps', '步数'),
    CardioMetricStrokes() => _('Strokes', '划频'),
    CardioMetricPoolLength() => _('Pool length', '泳池长度'),
    CardioMetricResistance() => _('Resistance', '阻力'),
    _ => _('Power', '功率'),
  };

  // ---- Recording ----

  String get movingTime => _('Moving time', '运动时间');
  String get avgPace => _('Pace', '平均配速');
  String get avgSpeed => _('Speed', '平均速度');
  String get now => _('Now', '当前');
  String get withPauses => _('With pauses', '总时间');
  String get laps => _('Laps', '分段');
  String get lap => _('Lap', '计圈');
  String get pause => _('Pause', '暂停');
  String get finish => _('Finish', '结束');
  String get startButton => _('Start', '开始');
  String get lock => _('Lock the screen', '锁定屏幕');
  String get unlock => _('Hold to unlock', '长按解锁');
  String get autoPause => _('Auto-pause', '自动暂停');
  String get autoPauseSub => _('The clock stops while you stand for 10 seconds', '静止 10 秒后停止计时');
  String get discard => _('Discard activity', '放弃活动');
  String get discardTitle => _('Discard this activity?', '放弃这次活动？');
  String get discardBody =>
      _('Its time and route are deleted and cannot be brought back.', '时间和路线会被删除，无法恢复。');
  String get searching => _('Looking for a signal', '正在定位');
  String get searchingBody => _('Open sky helps. This takes a few seconds.', '在空旷处更快，通常只需几秒。');
  String ready(int metres) => _('Location ready, ± $metres m', '定位就绪，± $metres 米');
  String get noSignal => _('No signal', '没有信号');
  String accuracy(int metres) => _('± $metres m', '± $metres 米');
  String get allowTitle => _('Your position makes the route', '用定位记录路线');
  String get allowBody => _(
    'It is used only while you record, and Fittin does not upload the route.',
    '只在记录期间使用，Fittin 不会上传路线。',
  );
  String get allow => _('Use my location', '使用定位');
  String get tryAgain => s.t('retry');
  String get openSettings => _('Open settings', '打开设置');
  String locationProblem(Object problem) => switch ('$problem'.split('.').last) {
    'off' => _('Location is turned off on this device.', '这台设备的定位已关闭。'),
    'denied' => _('Fittin may not use your location.', 'Fittin 没有定位权限。'),
    'deniedForever' => _(
      'Fittin may not use your location. You can allow it in the system settings.',
      'Fittin 没有定位权限，你可以在系统设置中允许。',
    ),
    'weak' => _(
      'No good signal within 30 seconds. Go outside and try again.',
      '30 秒内没有足够好的信号，请到室外重试。',
    ),
    _ => _('This device has no location.', '这台设备不支持定位。'),
  };
  String get clockTitle => _('Only the clock runs', '只记录时间');
  String get clockBody => _(
    'It goes on when you leave the app or lock the screen. Add distance or heart rate afterwards.',
    '离开应用或锁屏后仍会继续计时。距离和心率可以之后再填。',
  );
  String get webNote => _(
    'In a browser the route is recorded only while this page is open and the screen is on.',
    '在浏览器中，只有本页打开且屏幕亮着时才能记录路线。',
  );
  String get background => _('In the background', '后台记录');
  String get backgroundGood => _('Recording goes on with the screen off', '熄屏后继续记录');
  String get backgroundNotice =>
      _('Notifications are off, so you will not see that it runs', '通知已关闭，你将看不到记录状态');
  String get backgroundBattery => _('Android may stop it to save battery', '系统可能为省电而停止记录');
  String get backgroundSaver => _('Battery saver is on and may stop it', '省电模式已开启，可能中断记录');
  String get interruptedBody => _(
    'What happened meanwhile is not made up: the route has a gap there.',
    '中断期间的数据不会被编造：路线在那里留有缺口。',
  );
  String get finishFirst => _('Finish the one that is open first', '请先结束正在进行的活动');
  String noticeText() => _(
    'Location is used only for this activity. Open Fittin to pause or finish.',
    '定位仅用于本次活动。打开 Fittin 可暂停或结束。',
  );
  String get noticeTitle => _('Fittin is recording', 'Fittin 正在记录');
  String get noticeChannel => _('Activity recording', '活动记录');

  // ---- A record ----

  String source(CardioSource source) => switch (source) {
    CardioSourceManual() => _('Entered by hand', '手动输入'),
    CardioSourceDevice() => _('Recorded with location', '定位记录'),
    CardioSourceTimer() => _('Recorded with the clock', '计时记录'),
    CardioSourceGpx() => _('From a GPX file', '来自 GPX 文件'),
    CardioSourceTcx() => _('From a TCX file', '来自 TCX 文件'),
    CardioSourceFit() => _('From a FIT file', '来自 FIT 文件'),
    _ => _('From a CSV file', '来自 CSV 文件'),
  };
  String get newRecord => _('New record', '新记录');
  String get saveActivity => _('Save activity', '保存活动');
  String get saved => _('Saved', '已保存');
  String get exportGpx => _('Export route as GPX', '导出路线 GPX');
  String get exportTitle => _('Export the route?', '导出路线？');
  String get exportBody => _(
    'The file shows exactly where and when you were. Give it only to people you trust.',
    '文件包含你的确切位置和时间。请只交给你信任的人。',
  );
  String get export => _('Export', '导出');
  String get deleteRoute => _('Delete route and laps', '删除路线和分段');
  String get deleteRouteTitle => _('Delete the route?', '删除路线？');
  String get deleteRouteBody => _(
    'Time and distance stay. The route and the laps cannot be brought back.',
    '时间和距离会保留。路线和分段删除后无法恢复。',
  );
  String get deleteRecord => _('Delete record', '删除记录');
  String get note => _('Note', '备注');
  String get noteHint => _('Weather, how it felt…', '天气、感受……');
  String get when => _('Started', '开始时间');
  String get activity => _('Activity', '项目');
  String get next => _('Next', '下一项');
  String get recordsTitle => _('Cardio records', '有氧记录');
  String count(int n) => _('$n activit${n == 1 ? 'y' : 'ies'}', '$n 次');
  String get noRoute => _('No route', '没有路线');

  String problem(CardioProblem problem, String Function(CardioMetric metric) range) =>
      switch (problem) {
        CardioProblemMissing() => _('Needed for this activity', '此项目必填'),
        CardioProblemRange(:final metric) => range(metric),
        CardioProblemHeartRates() => _('Lower than the average', '低于平均心率'),
        CardioProblemElapsed() => _('Shorter than the time without pauses', '短于运动时间'),
        CardioProblemNote() => _('A note has at most 500 characters.', '备注最多 500 个字符。'),
        _ => _('That time has not come yet.', '这个时间还没有到。'),
      };
  String range(String least, String most) => _('From $least to $most', '应在 $least 到 $most 之间');

  // ---- Import ----

  String get importTitle => _('Import', '导入');
  String get importIntro => _('Bring in what you recorded elsewhere', '导入你在别处的记录');
  String get importBody => _(
    'Export a GPX, TCX, FIT or CSV file from your watch or app. It is read on this device, and nothing is saved before you say so.',
    '从手表或其他应用导出 GPX、TCX、FIT 或 CSV 文件。文件只在本机读取，确认前不会保存。',
  );
  String get choose => _('Choose a file', '选择文件');
  String get chooseOther => _('Another file', '换一个文件');
  String get reading => _('Reading the file…', '正在读取文件……');
  String found(int n) => _('$n activit${n == 1 ? 'y' : 'ies'} found', '找到 $n 项活动');
  String get noColumns => _('Say which columns are the start and the time.', '请指定哪一列是开始时间，哪一列是时长。');
  String get columns => _('Columns', '列对应');
  String get none => _('None', '无');
  String get unitOfTime => _('A plain number in the time is', '时长中的纯数字表示');
  String get minutes => _('minutes', '分钟');
  String get secondsWord => _('seconds', '秒');
  String field(ImportField field) => switch (field) {
    ImportFieldStart() => _('Start', '开始时间'),
    ImportFieldDuration() => _('Time', '时长'),
    ImportFieldDistance() => _('Distance', '距离'),
    ImportFieldActivity() => _('Activity', '项目'),
    ImportFieldPace() => _('Pace', '配速'),
    ImportFieldSpeed() => _('Speed', '速度'),
    ImportFieldHeartRate() => _('Heart rate', '平均心率'),
    ImportFieldMaxHeartRate() => _('Highest heart rate', '最高心率'),
    ImportFieldCadence() => _('Cadence', '频率'),
    ImportFieldAscent() => _('Climb', '爬升'),
    ImportFieldCalories() => _('Energy', '热量'),
    _ => _('Incline', '坡度'),
  };
  String state(ImportState state) => switch (state) {
    ImportStateImported() => _('Already here', '已导入'),
    ImportStateDeleted() => _('You deleted it', '你删除过它'),
    ImportStateSimilar() => _('Like one you have', '与已有记录相似'),
    _ => _('New', '新'),
  };
  String importN(int n) => n == 0
      ? _('Nothing chosen', '未选择')
      : _('Import $n activit${n == 1 ? 'y' : 'ies'}', '导入 $n 项活动');
  String imported(int n) => _('$n imported', '已导入 $n 项');
  String importNote(FileNote note) => switch (note) {
    FileNoteIncomplete() => _(
      'An activity without a time or enough points was left out.',
      '有一项活动缺少时间或定位点不足，已略过。',
    ),
    FileNoteLine(:final line) => _(
      'Line $line was left out: no start or no time.',
      '第 $line 行缺少开始时间或时长，已略过。',
    ),
    FileNoteSomeHeartRates() => _(
      'Only some points have a heart rate; the average is of those.',
      '只有部分定位点有心率，平均值按这些点计算。',
    ),
    FileNoteSomeLaps(metric: final value) => _(
      '${metric(value)} is missing in some laps, so there is none for the whole activity.',
      '部分分段缺少${metric(value)}，因此没有整体数值。',
    ),
    _ => _('The file does not tell pauses apart: the time is with pauses.', '文件没有区分暂停，时间包含暂停。'),
  };
  String moreNotes(int n) => _('and $n more', '还有 $n 条');
  String importProblem(ImportProblem problem) => switch (problem) {
    ImportProblemEmpty() => _('The file is empty.', '文件是空的。'),
    ImportProblemTooLarge() => _('The file is larger than 20 MB.', '文件超过 20 MB。'),
    ImportProblemUnknown() => _(
      'Only GPX, TCX, FIT and CSV files can be read.',
      '只能读取 GPX、TCX、FIT 和 CSV 文件。',
    ),
    ImportProblemDamaged() => _('The file is damaged or incomplete.', '文件损坏或不完整。'),
    _ => _('There is no activity in this file.', '文件中没有活动。'),
  };
  String get importFailed => _('This file cannot be imported', '无法导入此文件');

  // ---- Routes and the map ----

  String get routesEmpty => _('No routes on this device', '本机没有路线');
  String get routesEmptyBody =>
      _('Routes of recorded and imported activities appear here.', '记录或导入的活动路线会显示在这里。');
  String routesTotal(String size) => _('$size on this device', '本机共 $size');
  String get showMap => _('Show on a map', '在地图上查看');
  String get mapTitle => _('Load a map of this area?', '加载这一区域的地图？');
  String get mapBody => _(
    'One point, the middle of the route, is sent through Fittin to AMap to get a picture. The route itself is not sent.',
    '为获取地图图片，会通过 Fittin 向高德发送路线中心的一个点。不会发送路线本身。',
  );
  String get mapLoad => _('Load map', '加载地图');
  String get mapClose => _('Close map', '关闭地图');
  String get mapFit => _('Whole route', '显示全程');
  String get zoomIn => _('Zoom in', '放大');
  String get zoomOut => _('Zoom out', '缩小');
  String get mapSignIn => _(
    'The map needs a Fittin account. The drawing of your route works without one.',
    '地图需要登录 Fittin 账号。不登录也能查看路线图。',
  );
  String get mapFailed => _('The map could not be loaded.', '无法加载地图。');
  String get mapCredit => _('Map © AMap', '地图 © 高德');
}
