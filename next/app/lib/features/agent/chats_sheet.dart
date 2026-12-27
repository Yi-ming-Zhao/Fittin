/// The conversations on this device, and the ways to the changes and the settings.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import 'agent_api.dart';
import 'agent_controller.dart';
import 'agent_settings_screen.dart';
import 'agent_strings.dart';
import 'changes_screen.dart';

Future<void> showChats(BuildContext context, AgentController agent) => showFittinSheet<void>(
  context,
  title: AgentStrings(context.appRead.s).chats,
  tall: true,
  builder: (_) => _Chats(agent: agent),
);

class _Chats extends StatefulWidget {
  const _Chats({required this.agent});

  final AgentController agent;

  @override
  State<_Chats> createState() => _ChatsState();
}

class _ChatsState extends State<_Chats> {
  static const _page = 30;
  List<ChatCard>? _chats;
  bool _more = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool older = false}) async {
    final app = context.appRead;
    final before = older ? _chats!.last.updatedAt : null;
    final page = await app.attempt(() => app.core.chats(before: before, limit: _page));
    if (page == null || !mounted) return;
    setState(() {
      _chats = [if (older) ...?_chats, ...page];
      _more = page.length == _page;
    });
  }

  void _open(ChatCard chat) {
    Navigator.of(context).pop();
    if (chat.id != widget.agent.chat) widget.agent.open(chat.id);
  }

  Future<void> _delete(ChatCard chat) async {
    final w = AgentStrings(context.appRead.s);
    final yes = await showFittinDialog<bool>(
      context,
      title: w.deleteChatTitle(chat.title),
      body: w.deleteChatBody,
      actions: [
        DialogAction(w.delete, true, destructive: true),
        DialogAction(w.s.t('cancel'), false),
      ],
    );
    if (yes != true) return;
    await widget.agent.delete(chat.id);
    if (mounted) await _load();
  }

  void _go(void Function(BuildContext context) open) {
    final navigator = Navigator.of(context);
    navigator.pop();
    open(navigator.context);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final w = AgentStrings(s);
    final t = context.tokens;
    final type = context.type;
    final chats = _chats;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: chats == null
              ? ListView(
                  children: const [
                    for (var i = 0; i < 5; i++)
                      Padding(
                        padding: EdgeInsets.symmetric(vertical: Space.x4),
                        child: Skeleton(height: 16),
                      ),
                  ],
                )
              : chats.isEmpty
              ? Center(
                  child: SingleChildScrollView(
                    child: EmptyState(
                      icon: Icons.forum_outlined,
                      title: w.noChats,
                      body: w.noChatsBody,
                    ),
                  ),
                )
              : ListView(
                  padding: EdgeInsets.zero,
                  children: [
                    for (final chat in chats)
                      Row(
                        key: Key('chat-${chat.id}'),
                        children: [
                          Expanded(
                            child: Pressable(
                              onTap: () => _open(chat),
                              pressedScale: 1,
                              borderRadius: BorderRadius.circular(Radii.inner),
                              selected: chat.id == widget.agent.chat,
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(minHeight: Targets.gym),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      chat.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: type.body.copyWith(
                                        fontWeight: FontWeight.w500,
                                        color: chat.id == widget.agent.chat ? t.accent : t.fg,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${dateText(s, chat.updatedAt)}, ${timeText(chat.updatedAt)}',
                                      style: type.label.copyWith(
                                        color: t.fgMuted,
                                        fontWeight: FontWeight.w400,
                                        fontFeatures: tabular,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          Pressable(
                            onTap: () => _delete(chat),
                            borderRadius: BorderRadius.circular(Targets.min / 2),
                            semanticLabel: w.deleteChat,
                            child: SizedBox.square(
                              dimension: Targets.min,
                              child: Icon(
                                Icons.delete_outline_rounded,
                                size: 20,
                                color: t.fgFaint,
                              ),
                            ),
                          ),
                        ],
                      ),
                    if (_more)
                      Center(
                        child: TextAction(
                          label: w.olderChats,
                          onPressed: () => _load(older: true),
                        ),
                      ),
                  ],
                ),
        ),
        const SizedBox(height: Space.x3),
        RowGroup(
          children: [
            SettingsRow(
              key: const Key('open-changes'),
              icon: Icons.published_with_changes_rounded,
              label: w.changes,
              sub: w.changesShort,
              onTap: () => _go(openAgentChanges),
            ),
            SettingsRow(
              key: const Key('open-agent-settings'),
              icon: Icons.tune_rounded,
              label: w.settings,
              onTap: () => _go(openAgentSettings),
            ),
          ],
        ),
      ],
    );
  }
}
