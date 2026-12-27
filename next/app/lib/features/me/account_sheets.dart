/// The questions of the account page: another device, deleting the account, the lifter's own
/// server.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/account.dart';
import '../../app/account_strings.dart';
import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import 'me_strings.dart';
import 'sign_in_form.dart';

/// The sentence and the one action of a sheet; with a field when it needs one.
class _Ask extends StatefulWidget {
  const _Ask({required this.body, required this.action, required this.onAction});

  final String body, action;

  /// Null when it worked; the sheet closes then.
  final Future<String?> Function() onAction;

  @override
  State<_Ask> createState() => _AskState();
}

class _AskState extends State<_Ask> {
  bool _busy = false;
  String? _error;

  Future<void> _go() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final error = await widget.onAction();
    if (!mounted) return;
    if (error == null) return Navigator.of(context).pop();
    setState(() {
      _busy = false;
      _error = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final type = context.type;
    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(widget.body, style: type.body.copyWith(color: t.fgDim)),
          const SizedBox(height: Space.x5),
          if (_error case final error?) ...[
            Text(error, style: type.label.copyWith(color: t.danger)),
            const SizedBox(height: Space.x3),
          ],
          SecondaryButton(
            key: const Key('sheet-yes'),
            label: widget.action,
            danger: true,
            onPressed: _busy ? null : _go,
          ),
        ],
      ),
    );
  }
}

Future<void> showDeviceSheet(BuildContext context, AccountDevice device) {
  final app = context.appRead;
  final s = app.s;
  return showFittinSheet<void>(
    context,
    title: device.name,
    builder: (_) => _Ask(
      body: s.ac('deviceOutBody'),
      action: s.ac('signOut'),
      onAction: () async {
        final trouble = await app.account.signOutDevice(device.id);
        if (trouble != null) return accountTroubleText(s, trouble);
        app.say(s.ac('deviceOutDone', {'name': device.name}));
        return null;
      },
    ),
  );
}

Future<void> showDeleteAccountSheet(BuildContext context) => showFittinSheet<void>(
  context,
  title: context.appRead.s.ac('deleteAccount'),
  builder: (_) => const _DeleteAccount(),
);

class _DeleteAccount extends StatefulWidget {
  const _DeleteAccount();

  @override
  State<_DeleteAccount> createState() => _DeleteAccountState();
}

class _DeleteAccountState extends State<_DeleteAccount> {
  final _password = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _delete() async {
    if (_busy) return;
    final app = context.appRead;
    if (_password.text.isEmpty) {
      setState(() => _error = app.s.ac('needPassword'));
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final trouble = await app.account.deleteAccount(_password.text);
    if (!mounted) return;
    if (trouble == null) {
      Navigator.of(context).pop();
      app.say(app.s.ac('accountDeleted'));
      return;
    }
    setState(() {
      _busy = false;
      _error = trouble == AccountTrouble.wrongPassword
          ? app.s.ac('errWrongOnly')
          : accountTroubleText(app.s, trouble);
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            s.ac('deleteAccountBody', {'email': context.app.account.user?.email ?? ''}),
            style: context.type.body.copyWith(color: context.tokens.fgDim),
          ),
          const SizedBox(height: Space.x5),
          FieldLabel(s.ac('deleteAccountAsk')),
          PasswordField(
            key: const Key('delete-password'),
            controller: _password,
            enabled: !_busy,
            error: _error,
            onSubmitted: _delete,
          ),
          const SizedBox(height: Space.x5),
          SecondaryButton(
            key: const Key('delete-account-yes'),
            label: s.ac('deleteAccount'),
            danger: true,
            onPressed: _busy ? null : _delete,
          ),
        ],
      ),
    );
  }
}

Future<void> showOwnServerSheet(BuildContext context) => showFittinSheet<void>(
  context,
  title: context.appRead.s.ac('ownServer'),
  builder: (_) => const _OwnServer(),
);

class _OwnServer extends StatefulWidget {
  const _OwnServer();

  @override
  State<_OwnServer> createState() => _OwnServerState();
}

class _OwnServerState extends State<_OwnServer> {
  late final _address = TextEditingController(text: context.appRead.account.ownAddress ?? '');
  String? _error;

  @override
  void dispose() {
    _address.dispose();
    super.dispose();
  }

  void _save(String address) {
    final app = context.appRead;
    if (app.account.setAddress(address)) return Navigator.of(context).pop();
    setState(() => _error = app.s.ac('ownServerBad'));
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final had = context.app.account.ownAddress != null;
    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            s.ac('ownServerBody'),
            style: context.type.body.copyWith(color: context.tokens.fgDim),
          ),
          const SizedBox(height: Space.x4),
          TextField(
            key: const Key('server-field'),
            controller: _address,
            autofocus: true,
            autocorrect: false,
            keyboardType: TextInputType.url,
            style: context.type.body,
            decoration: InputDecoration(hintText: 'https://fittin.example.com', errorText: _error),
            onSubmitted: _save,
          ),
          const SizedBox(height: Space.x5),
          PrimaryButton(
            key: const Key('server-save'),
            label: s.ms('save'),
            onPressed: () => _save(_address.text),
          ),
          if (had) ...[
            const SizedBox(height: Space.x1),
            Center(
              child: TextAction(label: s.ac('ownServerBack'), onPressed: () => _save('')),
            ),
          ],
        ],
      ),
    );
  }
}
