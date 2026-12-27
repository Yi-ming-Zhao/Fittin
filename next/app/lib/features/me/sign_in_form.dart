/// Signing in, or making an account: an e-mail address, a password, one button. What is
/// wrong is said under the field it is about.
library;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/account.dart';
import '../../app/account_strings.dart';
import '../../app/state.dart';
import '../../design/design.dart';

const _leastPassword = 10;

/// What went wrong, in the words of the lifter.
String accountTroubleText(Strings s, AccountTrouble trouble) => s.ac(switch (trouble) {
  AccountTrouble.offline => 'errOffline',
  AccountTrouble.server => 'errServer',
  AccountTrouble.signedOut => 'errOutNow',
  AccountTrouble.wrongPassword => 'errWrong',
  AccountTrouble.emailTaken => 'errTaken',
  AccountTrouble.emailInvalid => 'needEmail',
  AccountTrouble.passwordLength => 'needLonger',
  AccountTrouble.tooOften => 'errOften',
});

class SignInForm extends StatefulWidget {
  const SignInForm({super.key, this.email = '', this.again = false});

  final String email;

  /// This device was signed in before, so there is no account to make.
  final bool again;

  @override
  State<SignInForm> createState() => _SignInFormState();
}

class _SignInFormState extends State<SignInForm> {
  late final _email = TextEditingController(text: widget.email);
  final _password = TextEditingController();
  final _passwordFocus = FocusNode();
  bool _create = false;
  bool _busy = false;
  String? _emailError, _passwordError, _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_busy) return;
    final app = context.appRead;
    final s = app.s;
    final email = _email.text.trim(), password = _password.text;
    setState(() {
      _error = null;
      _emailError = RegExp(r'^\S+@\S+$').hasMatch(email) ? null : s.ac('needEmail');
      _passwordError = password.isEmpty
          ? s.ac('needPassword')
          : _create && password.length < _leastPassword
          ? s.ac('needLonger')
          : null;
    });
    if (_emailError != null || _passwordError != null) return;
    setState(() => _busy = true);
    final trouble = await app.account.signIn(email, password, create: _create);
    if (trouble == null) TextInput.finishAutofillContext();
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (trouble == null) return;
      final text = accountTroubleText(s, trouble);
      switch (trouble) {
        case AccountTrouble.wrongPassword || AccountTrouble.passwordLength:
          _passwordError = text;
        case AccountTrouble.emailTaken || AccountTrouble.emailInvalid:
          _emailError = text;
        default:
          _error = text;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    final type = context.type;
    return AutofillGroup(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!widget.again) ...[
            FittinSegmented<bool>(
              key: const Key('sign-in-or-create'),
              value: _create,
              options: [(false, s.ac('signIn')), (true, s.ac('create'))],
              onChanged: (create) => setState(() {
                _create = create;
                _emailError = _passwordError = _error = null;
              }),
            ),
            const SizedBox(height: Space.x5),
          ],
          FieldLabel(s.ac('email')),
          TextField(
            key: const Key('email-field'),
            controller: _email,
            enabled: !_busy,
            style: type.body,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            autocorrect: false,
            enableSuggestions: false,
            autofillHints: const [AutofillHints.username, AutofillHints.email],
            decoration: InputDecoration(
              hintText: s.ac('emailHint'),
              errorText: _emailError,
              errorMaxLines: 3,
            ),
            onSubmitted: (_) => _passwordFocus.requestFocus(),
          ),
          const SizedBox(height: Space.x4),
          FieldLabel(s.ac(_create ? 'passwordNew' : 'password')),
          PasswordField(
            key: const Key('password-field'),
            controller: _password,
            focusNode: _passwordFocus,
            enabled: !_busy,
            isNew: _create,
            error: _passwordError,
            onSubmitted: _send,
          ),
          if (_create && _passwordError == null) ...[
            const SizedBox(height: Space.x2),
            Text(
              s.ac('passwordRule'),
              style: type.label.copyWith(color: t.fgMuted, fontWeight: FontWeight.w400),
            ),
          ],
          const SizedBox(height: Space.x5),
          if (_error case final error?) ...[
            Semantics(
              liveRegion: true,
              child: Text(
                error,
                key: const Key('sign-in-error'),
                style: type.label.copyWith(color: t.danger),
              ),
            ),
            const SizedBox(height: Space.x3),
          ],
          PrimaryButton(
            key: const Key('sign-in'),
            label: s.ac(_create ? 'create' : 'signIn'),
            loading: _busy,
            onPressed: _busy ? null : _send,
          ),
        ],
      ),
    );
  }
}

/// What a field is for, above it.
class FieldLabel extends StatelessWidget {
  const FieldLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: Space.x2),
    child: Text(text, style: context.type.label.copyWith(color: context.tokens.fgDim)),
  );
}

/// A password, hidden until the lifter wants to see it.
class PasswordField extends StatefulWidget {
  const PasswordField({
    super.key,
    required this.controller,
    this.focusNode,
    this.enabled = true,
    this.isNew = false,
    this.autofocus = false,
    this.error,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final FocusNode? focusNode;
  final bool enabled, isNew, autofocus;
  final String? error;
  final VoidCallback? onSubmitted;

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _shown = false;

  @override
  Widget build(BuildContext context) => TextField(
    controller: widget.controller,
    focusNode: widget.focusNode,
    enabled: widget.enabled,
    autofocus: widget.autofocus,
    obscureText: !_shown,
    autocorrect: false,
    enableSuggestions: false,
    style: context.type.body,
    textInputAction: TextInputAction.done,
    autofillHints: [widget.isNew ? AutofillHints.newPassword : AutofillHints.password],
    decoration: InputDecoration(
      errorText: widget.error,
      errorMaxLines: 3,
      suffixIcon: IconButton(
        tooltip: context.s.ac(_shown ? 'hide' : 'show'),
        icon: Icon(_shown ? Icons.visibility_off_outlined : Icons.visibility_outlined, size: 22),
        onPressed: () => setState(() => _shown = !_shown),
      ),
    ),
    onSubmitted: (_) => widget.onSubmitted?.call(),
  );
}
