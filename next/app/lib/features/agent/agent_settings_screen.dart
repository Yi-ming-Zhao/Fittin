/// The model behind the assistant: its address, name and key, a test, what the assistant
/// knows about the lifter, and what is sent and what it costs.
library;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import '../../platform/secrets.dart';
import 'agent_api.dart';
import 'agent_controller.dart';
import 'agent_strings.dart';
import 'chat_items.dart';

void openAgentSettings(BuildContext context) =>
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const AgentSettingsScreen()));

class AgentSettingsScreen extends StatefulWidget {
  const AgentSettingsScreen({super.key});

  @override
  State<AgentSettingsScreen> createState() => _AgentSettingsScreenState();
}

class _AgentSettingsScreenState extends State<AgentSettingsScreen> {
  late final AgentController _agent = AgentController.of(context.appRead);
  final _address = TextEditingController();
  final _model = TextEditingController();
  final _key = TextEditingController();

  static const _sizes = [8192, 16384, 32768, 65536, 131072, 262144];
  int _context = 32768;
  bool _shown = false;
  bool _remember = false;

  List<AgentSetupProblem> _problems = const [];
  bool _noKey = false;
  AgentTestResult? _result;

  @override
  void initState() {
    super.initState();
    _fill();
    if (_agent.view == null) _agent.load().then((_) => mounted ? setState(_fill) : null);
    secrets.remembers(agentKey).then((remembers) {
      if (mounted) setState(() => _remember = remembers);
    });
  }

  void _fill() {
    final setup = _agent.view?.setup;
    if (setup == null) return;
    _address.text = setup.baseUrl;
    _model.text = setup.model;
    _context = setup.contextTokens;
  }

  @override
  void dispose() {
    _address.dispose();
    _model.dispose();
    _key.dispose();
    super.dispose();
  }

  void _edited() {
    if (_result == null && _problems.isEmpty && !_noKey) return;
    setState(() {
      _result = null;
      _problems = const [];
      _noKey = false;
    });
  }

  Future<void> _save() async {
    if (_agent.testing) return;
    FocusScope.of(context).unfocus();
    final key = _key.text.trim();
    final noKey = key.isEmpty && !_agent.hasKey;
    setState(() {
      _result = null;
      _noKey = noKey;
    });
    final problems = await _agent.save(
      baseUrl: _address.text,
      model: _model.text,
      contextTokens: _context,
      key: key.isEmpty ? null : key,
      remember: _remember,
    );
    if (problems == null || !mounted) return;
    setState(() {
      _problems = problems;
      // A key that was kept is not on screen any more.
      if (problems.isEmpty) {
        _key.clear();
        _shown = false;
        _address.text = _agent.view?.setup?.baseUrl ?? _address.text;
      }
    });
    if (problems.isNotEmpty || noKey) return;
    final result = await _agent.test();
    if (mounted) setState(() => _result = result);
  }

  Future<void> _setRemember(bool on) async {
    setState(() => _remember = on);
    final kept = await secrets.read(agentKey);
    if (kept != null) await secrets.write(agentKey, kept, remember: on);
  }

  Future<void> _pickContext() async {
    final w = AgentStrings(context.appRead.s);
    final picked = await showFittinSheet<int>(
      context,
      title: w.contextTitle,
      builder: (sheet) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(w.contextBody, style: sheet.type.body.copyWith(color: sheet.tokens.fgDim)),
          const SizedBox(height: Space.x4),
          Flexible(
            child: SingleChildScrollView(
              child: RowGroup(
                children: [
                  for (final size in _sizes)
                    SettingsRow(
                      label: w.contextSize(size),
                      trailing: size == _context
                          ? Icon(Icons.check_rounded, size: 22, color: sheet.tokens.accent)
                          : const SizedBox.shrink(),
                      onTap: () => Navigator.of(sheet).pop(size),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
    if (picked == null || !mounted) return;
    _edited();
    setState(() => _context = picked);
  }

  Future<void> _disconnect() async {
    final w = AgentStrings(context.appRead.s);
    final yes = await showFittinDialog<bool>(
      context,
      title: w.disconnectTitle,
      body: w.disconnectBody,
      actions: [
        DialogAction(w.disconnect, true, destructive: true),
        DialogAction(w.s.t('cancel'), false),
      ],
    );
    if (yes != true) return;
    await _agent.disconnect();
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _copyReport() async {
    final app = context.appRead;
    final report = await app.attempt(app.core.agentDiagnostics);
    if (report == null) return;
    await Clipboard.setData(ClipboardData(text: report));
    app.say(AgentStrings(app.s).diagnosticsCopied);
  }

  AgentSetupProblem? _problem(bool Function(AgentSetupProblem problem) of) =>
      _problems.where(of).firstOrNull;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _agent,
    builder: (context, _) {
      final w = AgentStrings(context.s);
      final t = context.tokens;
      final type = context.type;
      final agent = _agent;
      final setup = agent.view?.setup;
      final address = _problem(
        (problem) => switch (problem) {
          AgentSetupProblemNoAddress() ||
          AgentSetupProblemAddress() ||
          AgentSetupProblemNotSecure() => true,
          _ => false,
        },
      );
      final model = _problem(
        (problem) => switch (problem) {
          AgentSetupProblemNoModel() || AgentSetupProblemModel() => true,
          _ => false,
        },
      );
      final works = _result is AgentTestResultTools;
      return PageScaffold(
        layout: PageLayout.detail,
        children: [
          ScreenHeader(
            eyebrow: w.assistant,
            title: w.settingsTitle,
            subtitle: w.settingsBody,
            back: true,
          ),
          _Field(
            label: w.address,
            child: TextField(
              key: const Key('agent-address'),
              controller: _address,
              onChanged: (_) => _edited(),
              keyboardType: TextInputType.url,
              textInputAction: TextInputAction.next,
              autocorrect: false,
              enableSuggestions: false,
              style: type.body,
              decoration: InputDecoration(
                hintText: w.addressHint,
                errorText: address == null ? null : w.problem(address),
                errorMaxLines: 3,
              ),
            ),
          ),
          _Field(
            label: w.model,
            child: TextField(
              key: const Key('agent-model'),
              controller: _model,
              onChanged: (_) => _edited(),
              textInputAction: TextInputAction.next,
              autocorrect: false,
              enableSuggestions: false,
              style: type.body,
              decoration: InputDecoration(
                hintText: w.modelHint,
                errorText: model == null ? null : w.problem(model),
                errorMaxLines: 3,
              ),
            ),
          ),
          _Field(
            label: w.key,
            child: TextField(
              key: const Key('agent-key'),
              controller: _key,
              onChanged: (_) => _edited(),
              onSubmitted: (_) => _save(),
              obscureText: !_shown,
              autocorrect: false,
              enableSuggestions: false,
              style: type.body,
              decoration: InputDecoration(
                hintText: agent.hasKey ? w.keyKept : w.keyHint,
                errorText: _noKey ? w.noKey : null,
                helperText: secrets.safe ? w.keyOnDevice : null,
                helperStyle: type.label.copyWith(color: t.fgMuted, fontWeight: FontWeight.w400),
                helperMaxLines: 2,
                suffixIcon: IconButton(
                  tooltip: _shown ? w.hideKey : w.showKey,
                  onPressed: () => setState(() => _shown = !_shown),
                  icon: Icon(
                    _shown ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                    size: 22,
                  ),
                ),
              ),
            ),
          ),
          RowGroup(
            children: [
              if (!secrets.safe)
                SettingsRow(
                  icon: Icons.key_rounded,
                  label: w.rememberKey,
                  sub: w.rememberKeySub,
                  trailing: Switch(
                    key: const Key('agent-remember-key'),
                    value: _remember,
                    onChanged: _setRemember,
                  ),
                ),
              SettingsRow(
                key: const Key('agent-context'),
                icon: Icons.short_text_rounded,
                label: w.context,
                sub: w.contextSub,
                value: w.contextSize(_context),
                onTap: _pickContext,
              ),
            ],
          ),
          const SizedBox(height: Space.x5),
          if (_result case final result?) ...[
            _TestResult(result: result, onAgain: _save),
            const SizedBox(height: Space.x5),
          ],
          PrimaryButton(
            key: const Key('agent-save'),
            label: works
                ? w.startAsking
                : agent.testing
                ? w.testing
                : w.saveAndTest,
            icon: works ? Icons.forum_rounded : Icons.bolt_rounded,
            loading: agent.testing,
            onPressed: works
                ? () {
                    context.appRead.openTab('ai');
                    Navigator.of(context).popUntil((route) => route.isFirst);
                  }
                : _save,
          ),
          if (!works) ...[
            const SizedBox(height: Space.x3),
            Text(
              w.testNote,
              textAlign: TextAlign.center,
              style: type.label.copyWith(color: t.fgMuted, fontWeight: FontWeight.w400),
            ),
          ],
          SectionLabel(w.remembers),
          _Preferences(agent: agent),
          SectionLabel(w.dataAndCost),
          FittinCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Fact(icon: Icons.lock_outline_rounded, title: w.sentTitle, body: w.privacy),
                const SizedBox(height: Space.x4),
                _Fact(icon: Icons.payments_outlined, title: w.costTitle, body: w.costBody),
              ],
            ),
          ),
          const SizedBox(height: Space.cardGap),
          RowGroup(
            children: [
              SettingsRow(
                key: const Key('agent-report'),
                icon: Icons.content_copy_rounded,
                label: w.diagnostics,
                sub: w.diagnosticsSub,
                chevron: false,
                onTap: _copyReport,
              ),
              if (setup != null)
                SettingsRow(
                  key: const Key('agent-disconnect'),
                  icon: Icons.link_off_rounded,
                  label: w.disconnect,
                  danger: true,
                  chevron: false,
                  onTap: _disconnect,
                ),
            ],
          ),
        ],
      );
    },
  );
}

class _Field extends StatelessWidget {
  const _Field({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: Space.x4),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(label, style: context.type.label.copyWith(color: context.tokens.fgDim)),
        const SizedBox(height: 6),
        // The label belongs to the field for a screen reader too.
        Semantics(label: label, child: child),
      ],
    ),
  );
}

class _Fact extends StatelessWidget {
  const _Fact({required this.icon, required this.title, required this.body});

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final type = context.type;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: t.fgMuted),
        const SizedBox(width: Space.x3),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: type.body.copyWith(fontWeight: FontWeight.w500)),
              const SizedBox(height: 2),
              Text(
                body,
                style: type.label.copyWith(color: t.fgDim, fontWeight: FontWeight.w400),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// What the test found.
class _TestResult extends StatelessWidget {
  const _TestResult({required this.result, required this.onAgain});

  final AgentTestResult result;
  final VoidCallback onAgain;

  @override
  Widget build(BuildContext context) {
    final w = AgentStrings(context.s);
    final t = context.tokens;
    final type = context.type;
    if (result case AgentTestResultFailed(:final value)) return FaultCard(fault: value);
    final tools = result is AgentTestResultTools;
    return Semantics(
      liveRegion: true,
      child: FittinCard(
        key: const Key('agent-tested'),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              tools ? Icons.check_circle_rounded : Icons.info_outline_rounded,
              size: 22,
              color: tools ? t.success : t.warning,
            ),
            const SizedBox(width: Space.x3),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(tools ? w.worksTitle : w.chatOnlyTitle, style: type.heading),
                  const SizedBox(height: Space.x1),
                  Text(
                    tools ? w.worksBody : w.chatOnlyBody,
                    style: type.body.copyWith(color: t.fgDim),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The sentences the assistant is told with every question.
class _Preferences extends StatelessWidget {
  const _Preferences({required this.agent});

  final AgentController agent;

  Future<void> _edit(BuildContext context, AgentPreference? preference) => showFittinSheet<void>(
    context,
    title: preference == null
        ? AgentStrings(context.appRead.s).addPreference
        : AgentStrings(context.appRead.s).editPreference,
    builder: (_) => _PreferenceSheet(agent: agent, preference: preference),
  );

  Future<void> _clear(BuildContext context) async {
    final w = AgentStrings(context.appRead.s);
    final yes = await showFittinDialog<bool>(
      context,
      title: w.clearPreferencesTitle,
      body: w.clearPreferencesBody,
      actions: [
        DialogAction(w.delete, true, destructive: true),
        DialogAction(w.s.t('cancel'), false),
      ],
    );
    if (yes == true) await agent.deletePreference(null);
  }

  @override
  Widget build(BuildContext context) {
    final w = AgentStrings(context.s);
    final view = agent.view;
    if (view == null) return const SkeletonCard();
    final preferences = view.preferences;
    final full = preferences.length >= view.mostPreferences;
    return RowGroup(
      children: [
        SettingsRow(
          icon: Icons.psychology_alt_outlined,
          label: w.remembersSwitch,
          sub: w.remembersSub(preferences.length, view.mostPreferences),
          trailing: Switch(
            key: const Key('agent-remembers'),
            value: view.remembers,
            onChanged: (on) => agent.setRemembers(on),
          ),
        ),
        for (final preference in preferences)
          SettingsRow(
            key: Key('preference-${preference.id}'),
            icon: Icons.format_quote_rounded,
            label: preference.text,
            onTap: () => _edit(context, preference),
          ),
        if (preferences.isEmpty) SettingsRow(label: w.noPreferences),
        if (!full)
          SettingsRow(
            key: const Key('preference-add'),
            icon: Icons.add_rounded,
            label: w.addPreference,
            chevron: false,
            onTap: () => _edit(context, null),
          ),
        if (preferences.length > 1)
          SettingsRow(
            icon: Icons.delete_outline_rounded,
            label: w.clearPreferences,
            danger: true,
            chevron: false,
            onTap: () => _clear(context),
          ),
      ],
    );
  }
}

class _PreferenceSheet extends StatefulWidget {
  const _PreferenceSheet({required this.agent, this.preference});

  final AgentController agent;
  final AgentPreference? preference;

  @override
  State<_PreferenceSheet> createState() => _PreferenceSheetState();
}

class _PreferenceSheetState extends State<_PreferenceSheet> {
  late final _text = TextEditingController(text: widget.preference?.text ?? '');

  @override
  void initState() {
    super.initState();
    _text.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _close(Future<bool> Function() action) async {
    if (await action() && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final w = AgentStrings(context.s);
    final type = context.type;
    final text = _text.text.trim();
    final preference = widget.preference;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          key: const Key('preference-text'),
          controller: _text,
          autofocus: true,
          maxLines: 3,
          minLines: 2,
          maxLength: 200,
          textCapitalization: TextCapitalization.sentences,
          style: type.body,
          decoration: InputDecoration(hintText: w.preferenceHint),
        ),
        const SizedBox(height: Space.x2),
        Text(
          w.preferenceHelp,
          style: type.label.copyWith(color: context.tokens.fgMuted, fontWeight: FontWeight.w400),
        ),
        const SizedBox(height: Space.x5),
        PrimaryButton(
          key: const Key('preference-save'),
          label: w.save,
          onPressed: text.isEmpty
              ? null
              : () => _close(() => widget.agent.savePreference(preference?.id, text)),
        ),
        if (preference != null) ...[
          const SizedBox(height: Space.x2),
          SecondaryButton(
            key: const Key('preference-delete'),
            label: w.delete,
            danger: true,
            onPressed: () => _close(() => widget.agent.deletePreference(preference.id)),
          ),
        ],
      ],
    );
  }
}

/// The assistant's row in Me: whether a model is connected.
class AgentStatusRow extends StatefulWidget {
  const AgentStatusRow({super.key});

  @override
  State<AgentStatusRow> createState() => _AgentStatusRowState();
}

class _AgentStatusRowState extends State<AgentStatusRow> {
  late final AgentController _agent = AgentController.of(context.appRead);

  @override
  void initState() {
    super.initState();
    if (_agent.view == null) _agent.load();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _agent,
    builder: (context, _) {
      final w = AgentStrings(context.s);
      final setup = _agent.view?.setup;
      return SettingsRow(
        key: const Key('me-assistant'),
        icon: Icons.auto_awesome_rounded,
        label: w.assistant,
        sub: setup == null ? null : '${setup.model} · ${setup.host}',
        value: _agent.view == null
            ? null
            : setup == null
            ? w.notConnected
            : !_agent.hasKey
            ? w.needsKey
            : switch (setup.tested?.tools) {
                null => w.notTested,
                true => w.ready,
                false => w.talksOnly,
              },
        onTap: () => openAgentSettings(context),
      );
    },
  );
}
