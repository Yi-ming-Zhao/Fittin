/// The words of the assistant, in English and Simplified Chinese.
library;

import '../../app/format.dart';
import '../../app/strings.dart';
import '../../bridge/core.dart';
import '../../widgets/exercise_words.dart';

class AgentStrings {
  const AgentStrings(this.s);

  final Strings s;

  String _(String en, String zh) => s.zh ? zh : en;

  String get assistant => _('Assistant', '助手');

  // Before a service is connected.
  String get welcomeTitle => _('Ask your training log', '问问你的训练记录');
  String get welcomeBody => _(
    'An assistant that reads your log and your plan, and helps you change them.',
    '一个能读懂你的记录和计划、也能帮你调整的助手。',
  );
  String sampleQuestion(String lift) =>
      _('Is my ${lift.toLowerCase()} still going up?', '我的$lift还在进步吗？');
  String get in30Days => _('in 30 days', '30 天内');
  String get fromYourLog => _('This is from your own log.', '数据来自你自己的训练记录。');
  List<String> get sampleQuestions => s.zh
      ? const ['我的深蹲还在进步吗？', '下次训练为什么是这个重量？', '周五没空，帮我调整这一周。']
      : const [
          'Is my squat still going up?',
          'Why is my next bench this heavy?',
          'I have no time on Friday. Change my week.',
        ];
  String get pointReads => _('Numbers from your log', '数字都来自你的记录');
  String get pointReadsBody => _('It looks them up. It does not guess.', '它会先查记录，不会凭空猜测。');
  String get pointConfirm => _('You confirm every change', '每次修改都由你确认');
  String get pointConfirmBody =>
      _('You see before and after. Until you confirm, nothing changes.', '先看修改前后的对比，确认之前什么都不会变。');
  String get pointUndo => _('Every change can be undone', '每次修改都能撤销');
  String get pointUndoBody => _('Also later, from one list.', '以后也可以，都在一个列表里。');
  String get connect => _('Connect a model', '连接模型');
  String get connectNeeds => _(
    'You bring your own: any service with an OpenAI-compatible API.',
    '使用你自己的服务：任何兼容 OpenAI 接口的服务都可以。',
  );
  String get privacy => _(
    'Your questions and the training and body data they need go straight from this device to the service you '
        'connect, and nowhere else. Your key stays on this device; your photos, name and account are '
        'never sent.',
    '你的问题和回答所需的训练与身体数据，会从这台设备直接发送到你连接的服务，不会发到别处。密钥只留在这台设备上；照片、姓名和账号永远不会发送。',
  );
  String get enterKeyTitle => _('Enter your key again', '请再次输入密钥');
  String enterKeyBody(String host) => _(
    'This browser forgot the key for $host when the page was closed.',
    '网页关闭后，浏览器不再保留 $host 的密钥。',
  );
  String get enterKey => _('Enter key', '输入密钥');

  // An empty conversation.
  String get askTitle => _('What do you want to know?', '想了解什么？');
  String get tryThis => _('Try this', '试试这样问');
  String get askNext => _('What should I expect in my next workout?', '下一次训练会是什么样？');
  String get askReview => _('What went wrong in my last workouts?', '最近几次训练哪里做得不好？');
  String get askDeload => _('Add a deload week to my plan', '给我的计划加一个减量周');
  String get askMuscles => _('Which muscles get too little work?', '哪些肌群练得太少？');
  String get askPlan => _('Which plan fits three days a week?', '每周三练，适合哪个计划？');
  String get askHint => _('Ask about your training', '问问你的训练');
  String get steerHint => _('Add something for the next step', '补充说明，下一步会读到');
  String get send => _('Send', '发送');
  String get stop => _('Stop', '停止');
  String get steered => _('Read at the next step', '下一步会读到');
  String get chats => _('Conversations', '对话');
  String get newChat => _('New conversation', '新对话');
  String get toLatest => _('Latest', '最新');
  String get stoppedHere => _('Stopped', '已停止');
  String get lengthHere => _('The model stopped here: it may not write more.', '模型在此停止：已达到长度上限。');
  String get shortened =>
      _('This conversation is long. The model no longer sees all of it.', '对话较长，模型已看不到全部内容。');
  String get openLink => _('Open this link?', '打开这个链接？');
  String get openInBrowser => _('Open', '打开');
  String get copyLink => _('Copy', '复制');
  String get linkCopied => _('Link copied', '链接已复制');

  /// What is going on, one line.
  String phase(ChatPhase phase) => switch (phase) {
    ChatPhaseConnecting() => _('Connecting', '正在连接'),
    ChatPhaseThinking() => _('Thinking', '正在思考'),
    ChatPhaseWriting() => _('Writing', '正在回答'),
    ChatPhaseReading(:final tool) => switch (tool) {
      AgentToolTraining() => _('Reading your plan', '正在查看你的计划'),
      AgentToolPrograms() || AgentToolProgram() => _('Reading a plan', '正在查看计划'),
      AgentToolHistory() || AgentToolWorkout() => _('Reading your workouts', '正在查看训练记录'),
      AgentToolProgress() => _('Reading your progress', '正在查看进展'),
      AgentToolExercises() => _('Looking for exercises', '正在查找动作'),
      AgentToolChart() => _('Drawing a chart', '正在画图'),
      AgentToolProposal() => _('Preparing a change', '正在准备修改'),
      AgentToolVolume() => _('Counting your sets', '正在统计组数'),
      AgentToolBody() => _('Reading your measurements', '正在查看身体数据'),
      _ => _('Reading', '正在读取'),
    },
    _ => '',
  };

  /// What the assistant read, one line: "Workouts with Squat · 8".
  String read(ToolLine line) {
    final (subject, n) = (line.subject, line.count);
    if (line.failed) return _('Looked for something that is not there', '没有找到要查的内容');
    String of(String en, String zh) => subject.isEmpty ? _(en, zh) : '${_(en, zh)} · $subject';
    return switch (line.tool) {
      AgentToolTraining() => of('Your current plan', '当前计划'),
      AgentToolPrograms() => _('$n plans', '$n 个计划'),
      AgentToolProgram() => '$subject · ${_('week $n', '第 $n 周')}',
      AgentToolHistory() =>
        subject.isEmpty
            ? _('$n workout${n == 1 ? '' : 's'}', '$n 次训练')
            : _('$n workout${n == 1 ? '' : 's'} with $subject', '$n 次有$subject的训练'),
      AgentToolWorkout() => of('One workout', '一次训练'),
      AgentToolProgress() => _('$subject over $n weeks', '$subject，最近 $n 周'),
      AgentToolExercises() => _('$n exercise${n == 1 ? '' : 's'}', '$n 个动作'),
      AgentToolSettings() => _('Units and formula', '单位和公式'),
      AgentToolVolume() => _(
        'Sets for each muscle, last ${n == 1 ? 'week' : '$n weeks'}',
        '各肌群的组数，最近 $n 周',
      ),
      AgentToolBody() => _('$n measurement${n == 1 ? '' : 's'}', '$n 次身体测量'),
      _ => _('Your data', '你的数据'),
    };
  }

  String readTogether(int n) => _('Read $n things in your log', '查看了 $n 项记录');

  // A chart.
  String chartTitle(String exercise) => _('$exercise · estimated 1RM', '$exercise · 估算 1RM');
  String overWeeks(int n) => _('in $n weeks', '$n 周内');
  String chartFrom(int n) => _('From $n workouts in your log', '来自你的 $n 次训练记录');
  String chartLabel(ChatChart chart) => _(
    '${chart.exercise.name}, estimated one-rep max over ${chart.weeks} weeks: '
        'now ${weightText(chart.now)}, ${signedWeight(chart.change.value, chart.change.unit)}',
    '${chart.exercise.name}，最近 ${chart.weeks} 周的估算 1RM：现在 ${weightText(chart.now)}，'
        '变化 ${signedWeight(chart.change.value, chart.change.unit)}',
  );

  /// "850 tokens", "4.5k tokens".
  String tokens(int count) {
    final text = count < 1000 ? '$count' : '${number1(count / 1000)}k';
    return '$text tokens';
  }

  // Proposals.
  String get proposal => _('Suggested change', '建议的修改');
  String kind(AgentChange kind) => switch (kind) {
    AgentChangeWorkingWeight() => _('Working weight', '工作重量'),
    AgentChangeMax() => _('Max', '最大重量'),
    AgentChangeSkipDay() => _('Leave out a day', '跳过一天'),
    AgentChangeCorrection() => _('Correct a workout', '更正训练记录'),
    AgentChangeNewWorkout() => _('Add a workout', '补记训练'),
    AgentChangeDeleteWorkout() => _('Delete a workout', '删除训练记录'),
    AgentChangePreference() => _('Remember this', '记住这一点'),
    AgentChangeNewProgram() => _('New plan', '新计划'),
    AgentChangeProgramChange() => _('Change to a plan', '修改计划'),
    AgentChangeDeleteProgram() => _('Delete a plan', '删除计划'),
    AgentChangeNewExercise() => _('New exercise', '新动作'),
    AgentChangeExerciseChange() => _('Change to an exercise', '修改动作'),
    AgentChangeDeleteExercise() => _('Delete an exercise', '删除动作'),
    AgentChangeNewPalette() => _('New palette', '新配色'),
    AgentChangePaletteChange() => _('Change to a palette', '修改配色'),
    AgentChangeDeletePalette() => _('Delete a palette', '删除配色'),
    AgentChangeNewMeasurement() => _('Add a measurement', '补记身体数据'),
    AgentChangeMeasurementChange() => _('Correct a measurement', '更正身体数据'),
    AgentChangeDeleteMeasurement() => _('Delete a measurement', '删除身体数据'),
    _ => _('Change', '修改'),
  };
  String get confirm => _('Confirm', '确认');
  String get decline => _('Not now', '暂不');
  String get alsoChanges => _('Your plan then changes too', '计划也会随之变化');
  String copy(ProgramCopy copy) => switch (copy) {
    ProgramCopyOfCurrent() => _(
      'It is saved as a new plan. The one you are doing goes on unchanged until you start the new one.',
      '将另存为新计划。在你开始新计划之前，当前计划保持不变。',
    ),
    _ => _(
      'It is saved as a plan of your own. The built-in one stays as it is.',
      '将保存为你自己的计划，内置计划保持不变。',
    ),
  };
  String get confirmed => _('Done', '已完成');
  String get declined => _('Not changed', '未修改');
  String get outdated => _('Not changed: your data was different by then', '未修改：确认时数据已变化');
  String get undone => _('Undone', '已撤销');
  String get undo => _('Undo', '撤销');
  String get undoneToast => _('Undone. Your data is as it was.', '已撤销，数据已恢复。');
  String moreRows(int n) => _('Show $n more', '再显示 $n 项');

  String label(ChangeLabel label) => switch (label) {
    ChangeLabelWorkingWeight() => _('Working weight', '工作重量'),
    ChangeLabelMax(:final kind) => _capital(kindText(s, kind)),
    ChangeLabelDay(:final number, :final name) =>
      name.isEmpty
          ? _('Day $number', '第 $number 天')
          : _('Day $number · $name', '第 $number 天 · $name'),
    ChangeLabelSet(:final exercise, :final number, :final warmUp) =>
      warmUp
          ? _('$exercise · warm-up $number', '$exercise · 热身第 $number 组')
          : _('$exercise · set $number', '$exercise · 第 $number 组'),
    ChangeLabelExercise(:final name) => name,
    ChangeLabelDate() => _('Date', '日期'),
    ChangeLabelWorkout(:final name) => workoutTitle(s, name),
    ChangeLabelNote() => _('Note', '备注'),
    ChangeLabelProgramName() => _('Name', '名称'),
    ChangeLabelPlanDay(:final weeks, :final number, :final name, :final kind) => [
      _weeks(weeks),
      if (kind is WeekKindDeload) _('deload', '减量周'),
      _('day $number', '第 $number 天'),
      if (name.isNotEmpty) name,
    ].join(' · '),
    ChangeLabelPlanSlot(:final weeks, :final day, :final exercise) =>
      '${_weeks(weeks)} · ${_('day $day', '第 $day 天')} · $exercise',
    ChangeLabelName() => _('Name', '名称'),
    ChangeLabelNameZh() => _('Chinese name', '中文名称'),
    ChangeLabelEquipment() => _('Equipment', '器械'),
    ChangeLabelMuscles() => _('Main muscles', '主要肌肉'),
    ChangeLabelMoreMuscles() => _('Other muscles', '辅助肌肉'),
    ChangeLabelBrightness() => _('Look', '明暗'),
    ChangeLabelColor(:final part) => this.part(part),
    ChangeLabelBodyWeight() => _('Body weight', '体重'),
    ChangeLabelBodyFat() => _('Body fat', '体脂'),
    ChangeLabelWaist() => _('Waist', '腰围'),
    _ => '',
  };

  String part(PalettePart part) => switch (part) {
    PalettePartBackground() => _('Ground', '底色'),
    PalettePartSurface() => _('Cards', '卡片'),
    PalettePartForeground() => _('Text', '文字'),
    PalettePartMutedForeground() => _('Quiet text', '次要文字'),
    PalettePartAccent() => _('Accent', '强调色'),
    PalettePartAccentInk() => _('On accent', '强调文字'),
    PalettePartStrength() => _('Strength', '力量'),
    PalettePartCardio() => _('Cardio', '有氧'),
    PalettePartSuccess() => _('Good', '良好'),
    PalettePartWarning() => _('Attention', '注意'),
    PalettePartDanger() => _('Danger', '危险'),
    _ => '',
  };

  /// "Week 4", "Weeks 1–3", "Weeks 1, 3, 5", and of many scattered ones how many.
  String _weeks(List<int> weeks) {
    if (weeks.length == 1) return _('Week ${weeks.single}', '第 ${weeks.single} 周');
    final (first, last) = (weeks.first, weeks.last);
    if (last - first == weeks.length - 1) return _('Weeks $first–$last', '第 $first–$last 周');
    if (weeks.length > 5) return _('${weeks.length} weeks', '共 ${weeks.length} 周');
    return _('Weeks ${weeks.join(', ')}', '第 ${weeks.join('、')} 周');
  }

  static String _capital(String text) =>
      text.isEmpty ? text : text[0].toUpperCase() + text.substring(1);

  String value(ChangeValue value) => switch (value) {
    ChangeValueWeight(:final value) => weightText(value),
    ChangeValueSet(:final done, :final timed) => timed ? doneText(s, done, timed: true) : set(done),
    ChangeValueSets(:final done) => lastTimeText(s, done),
    ChangeValueNotDone() => _('not done', '未完成'),
    ChangeValueLeftOut() => _('left out', '跳过'),
    ChangeValueTime(:final at) => _time(at),
    ChangeValueText(:final value) => value.isEmpty ? _('sets of its progression', '按进阶规则') : value,
    ChangeValueEquipment(:final value) => s.equipment(value),
    ChangeValueMuscles(:final value) => s.musclesOf(value),
    ChangeValueDark(:final value) => value ? _('Dark', '深色') : _('Light', '浅色'),
    ChangeValueColor(:final value) => value,
    ChangeValuePercent(:final value) => '${number(value)}%',
    ChangeValueLength(:final value) =>
      '${number(value.value)} ${value.unit is LengthUnitCm ? 'cm' : 'in'}',
    _ => '',
  };

  /// Noon is what the core takes when nobody said a time, so it is left out.
  String _time(double ms) {
    final day = at(ms);
    final date = dateText(s, ms);
    return day.hour == 12 && day.minute == 0 ? date : '$date, ${timeText(ms)}';
  }

  /// "120 kg × 5 @8".
  String set(DoneSet done) {
    final weight = done.weight == null ? _('BW', '自重') : weightText(done.weight!);
    final rpe = done.rpe == null ? '' : ' @${number(done.rpe!)}';
    return '$weight × ${done.reps}$rpe';
  }

  // Changes.
  String get changes => _('Changes', '修改记录');
  String get changesSub => _('Everything you confirmed, newest first.', '你确认过的所有修改，最新的在前。');
  String get changesShort => _('What you confirmed, with Undo', '你确认过的修改，可撤销');
  String get noChanges => _('Nothing changed yet', '还没有修改');
  String get noChangesBody => _(
    'Changes you confirm in a conversation are listed here, each with Undo.',
    '在对话中确认的修改会列在这里，每一项都可以撤销。',
  );

  // Conversations.
  String get noChats => _('No conversations yet', '还没有对话');
  String get noChatsBody =>
      _('Your questions are kept here, on this device only.', '你的问题保存在这里，仅限这台设备。');
  String get deleteChat => _('Delete conversation', '删除对话');
  String deleteChatTitle(String title) => _('Delete “$title”?', '删除“$title”？');
  String get deleteChatBody => _(
    'Its messages are gone for good. Changes you confirmed stay, and can still be undone.',
    '其中的消息将永久删除。你确认过的修改会保留，仍可撤销。',
  );
  String get delete => _('Delete', '删除');
  String get earlier => _('Earlier messages', '更早的消息');
  String get olderChats => _('Older conversations', '更早的对话');

  // Faults.
  String faultTitle(AgentFaultKind kind) => switch (kind) {
    AgentFaultKindNoSetup() => _('No model is connected', '还没有连接模型'),
    AgentFaultKindNoKey() => _('The key is missing', '缺少密钥'),
    AgentFaultKindKey() => _('The service does not accept your key', '服务不接受你的密钥'),
    AgentFaultKindNotFound() => _('The address or the model is not right', '地址或模型不正确'),
    AgentFaultKindLimit() => _('The service wants a pause', '服务要求暂停'),
    AgentFaultKindService() => _('The service has a problem', '服务出现问题'),
    AgentFaultKindRefused() => _('The service refused the question', '服务拒绝了这个请求'),
    AgentFaultKindUnreachable() => _('The service cannot be reached', '无法连接到服务'),
    AgentFaultKindTimedOut() => _('No answer in time', '等待回答超时'),
    AgentFaultKindNotAnAnswer() => _('This is not an answer', '收到的不是有效回答'),
    AgentFaultKindCut() => _('The answer broke off', '回答中断了'),
    AgentFaultKindTooLong() => _('This is too much to read at once', '内容太长，无法一次读完'),
    AgentFaultKindTooManySteps() => _('It did not come to an answer', '没能得出回答'),
    AgentFaultKindInterrupted() => _('The answer was interrupted', '回答被打断了'),
    _ => _('Something went wrong', '出错了'),
  };

  String faultBody(AgentFaultKind kind, {required bool web}) => switch (kind) {
    AgentFaultKindNoSetup() => _('Connect one in the settings.', '请在设置中连接。'),
    AgentFaultKindNoKey() => _('Enter it again in the settings.', '请在设置中重新输入。'),
    AgentFaultKindKey() => _('Check that it is complete and still valid.', '请检查密钥是否完整、是否仍然有效。'),
    AgentFaultKindNotFound() => _(
      'Many addresses end in /v1. The model has to be written exactly as the service names it.',
      '许多地址以 /v1 结尾。模型名称必须与服务中的写法完全一致。',
    ),
    AgentFaultKindLimit() => _(
      'Too many questions in a short time, or no credit left.',
      '短时间内请求过多，或余额不足。',
    ),
    AgentFaultKindService() => _('It is on their side. Try again in a moment.', '问题在服务一方，请稍后再试。'),
    AgentFaultKindRefused() => _('This is what it said:', '服务的说明：'),
    AgentFaultKindUnreachable() =>
      web
          ? _(
              'Check the address and your connection. Some services do not let web pages ask them; '
                  'the phone app has no such limit.',
              '请检查地址和网络。有些服务不允许网页直接访问，手机应用没有这个限制。',
            )
          : _('Check the address and your connection.', '请检查地址和网络。'),
    AgentFaultKindTimedOut() => _('The service took too long.', '服务响应时间过长。'),
    AgentFaultKindNotAnAnswer() => _(
      'Something answered, but not like an OpenAI-compatible service. Check the address.',
      '有响应，但不像兼容 OpenAI 接口的服务。请检查地址。',
    ),
    AgentFaultKindCut() => _('What had arrived is above.', '上面是已收到的部分。'),
    AgentFaultKindTooLong() => _(
      'Ask something shorter in a new conversation, or let it read more at once in the settings.',
      '请在新对话中简短提问，或在设置中提高一次可读取的长度。',
    ),
    AgentFaultKindTooManySteps() => _(
      'Ask for something smaller, or go on from here.',
      '请缩小问题范围，或从这里继续。',
    ),
    AgentFaultKindInterrupted() => _('The app was closed before it was finished.', '回答完成之前应用已关闭。'),
    _ => '',
  };

  String get goOn => _('Go on', '继续');
  String get openSettings => _('Open settings', '打开设置');

  /// The lifter has to change something in the settings first.
  static bool needsSettings(AgentFaultKind kind) => switch (kind) {
    AgentFaultKindNoSetup() ||
    AgentFaultKindNoKey() ||
    AgentFaultKindKey() ||
    AgentFaultKindNotFound() ||
    AgentFaultKindNotAnAnswer() => true,
    _ => false,
  };

  // Settings.
  String get settings => _('Assistant settings', '助手设置');
  String get settingsTitle => _('Your model', '你的模型');
  String get settingsBody => _(
    'Any service with an OpenAI-compatible API, or a server at home.',
    '任何兼容 OpenAI 接口的服务，也可以是家里的服务器。',
  );
  String get address => _('Address', '地址');
  String get addressHint => 'https://…/v1';
  String get model => _('Model', '模型');
  String get modelHint => _('As the service names it', '按服务中的名称填写');
  String get key => _('Key', '密钥');
  String get keyHint => _('Paste the API key', '粘贴 API 密钥');
  String get keyKept => _('Saved. Paste a new one to replace it.', '已保存。粘贴新密钥可替换。');
  String get showKey => _('Show key', '显示密钥');
  String get hideKey => _('Hide key', '隐藏密钥');
  String get keyOnDevice => _('Kept in the secure storage of this device.', '保存在这台设备的安全存储中。');
  String get rememberKey => _('Remember on this device', '在这台设备上记住');
  String get rememberKeySub => _(
    'Off: the key is forgotten when you close this page. A browser cannot keep it as safely as a phone.',
    '关闭时，离开网页后密钥即被清除。浏览器的保存方式不如手机安全。',
  );
  String get context => _('Reads at once', '一次读取');
  String get contextSub => _('More for long questions, if the model can', '模型支持时，可处理更长的问题');
  String get contextTitle => _('How much it reads at once', '一次读取多少');
  String get contextBody => _(
    'Not more than the context window of your model. More can cost more.',
    '不要超过模型的上下文长度。读得越多，费用可能越高。',
  );
  String contextSize(int tokens) => '${tokens ~/ 1024}k tokens';
  String get saveAndTest => _('Save and test', '保存并测试');
  String get testing => _('Testing', '正在测试');
  String get testNote =>
      _('The test sends two short sentences and none of your data.', '测试只发送两句短文本，不包含你的数据。');
  String get worksTitle => _('It works', '连接成功');
  String get worksBody => _('It can read your log and suggest changes.', '可以读取你的记录并提出修改建议。');
  String get chatOnlyTitle => _('It only talks', '只能聊天');
  String get chatOnlyBody => _(
    'This model cannot use tools, so it does not see your log. Another model of the service may.',
    '这个模型不能使用工具，因此看不到你的记录。可以换该服务的其他模型。',
  );
  String get startAsking => _('Start asking', '开始提问');
  String get notTested => _('Not tested yet', '尚未测试');
  String get ready => _('Ready', '已就绪');
  String get talksOnly => _('Only talks', '只能聊天');
  String get notConnected => _('Not connected', '未连接');
  String get needsKey => _('Needs the key', '需要密钥');

  String problem(AgentSetupProblem problem) => switch (problem) {
    AgentSetupProblemNoAddress() => _('Enter the address', '请填写地址'),
    AgentSetupProblemAddress() => _(
      'This is not an address such as https://…/v1',
      '地址格式应类似 https://…/v1',
    ),
    AgentSetupProblemNotSecure() => _(
      'Use https. http is only for a server at home.',
      '请使用 https。http 仅限家里的服务器。',
    ),
    AgentSetupProblemNoModel() => _('Enter the model', '请填写模型'),
    AgentSetupProblemModel() => _('This name is too long', '名称过长'),
    _ => _('Not possible', '无法使用'),
  };
  String get noKey => _('Enter the key', '请填写密钥');

  String get remembers => _('What it knows about you', '它对你的了解');
  String get remembersSwitch => _('Tell it my preferences', '告诉它我的偏好');
  String remembersSub(int n, int most) => _('$n of $most, on this device only', '$n/$most，仅限这台设备');
  String get noPreferences =>
      _('Nothing yet. For example: “I train 3 days a week.”', '还没有。例如：“我每周训练 3 天。”');
  String get addPreference => _('Add a preference', '添加偏好');
  String get editPreference => _('Change preference', '修改偏好');
  String get preferenceHint => _('I train at home with dumbbells', '我在家用哑铃训练');
  String get preferenceHelp => _(
    'One sentence about days, time, equipment or exercises. It is sent with every question.',
    '用一句话说明训练日、时间、器械或动作。每次提问都会一起发送。',
  );
  String get save => _('Save', '保存');
  String get clearPreferences => _('Delete all', '全部删除');
  String get clearPreferencesTitle => _('Delete all preferences?', '删除全部偏好？');
  String get clearPreferencesBody => _('The assistant forgets them at once.', '助手会立即忘记这些内容。');

  String get dataAndCost => _('Data and cost', '数据与费用');
  String get sentTitle => _('What is sent', '会发送什么');
  String get costTitle => _('What it costs', '费用');
  String get costBody => _(
    'Your service charges you for what it reads and writes. Fittin takes nothing.',
    '费用由你的服务按读写量收取，Fittin 不收费。',
  );
  String get diagnostics => _('Copy a report', '复制诊断报告');
  String get diagnosticsSub =>
      _('Times and errors only. No words, numbers, address or key.', '只包含时间和错误，不含文字、数据、地址或密钥。');
  String get diagnosticsCopied => _('Report copied', '报告已复制');
  String get disconnect => _('Disconnect', '断开连接');
  String get disconnectTitle => _('Disconnect the model?', '断开模型连接？');
  String get disconnectBody => _(
    'The address and the key are deleted from this device. Conversations and changes stay.',
    '地址和密钥会从这台设备删除，对话和修改记录会保留。',
  );
  String get errLoad => _('The assistant cannot be opened', '无法打开助手');
}
