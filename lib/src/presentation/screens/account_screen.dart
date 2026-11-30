import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fittin_v2/src/application/auth_provider.dart';
import 'package:fittin_v2/src/application/fittin_theme_provider.dart';
import 'package:fittin_v2/src/application/supabase_bootstrap.dart';
import 'package:fittin_v2/src/application/sync_provider.dart';
import 'package:fittin_v2/src/presentation/localization/app_strings.dart';
import 'package:fittin_v2/src/presentation/widgets/dashboard_primitives.dart';
import 'package:fittin_v2/src/presentation/widgets/fittin_primitives.dart';

class AccountScreen extends ConsumerStatefulWidget {
  const AccountScreen({super.key});

  @override
  ConsumerState<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends ConsumerState<AccountScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isSignUp = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context, ref);
    final authState = ref.watch(authStateProvider);
    final controllerState = ref.watch(authControllerProvider);
    final syncState = ref.watch(syncControllerProvider);
    final supabaseState = ref.watch(supabaseBootstrapProvider);
    final fittinTheme = ref.watch(resolvedFittinThemeProvider);
    final currentUser = authState.valueOrNull;
    final canPop = Navigator.of(context).canPop();

    return DashboardPageScaffold(
      bottomPadding: 40,
      children: [
        DashboardScreenHeader(title: strings.account, showBackButton: canPop),
        const SizedBox(height: 24),
        if (!supabaseState.isConfigured)
          DashboardSurfaceCard(
            radius: 28,
            highlight: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  strings.supabaseUnavailable,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  supabaseState.errorMessage ?? strings.supabaseUnavailableHint,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
            ),
          )
        else if (authState.isLoading && !authState.hasValue)
          const LinearProgressIndicator()
        else if (currentUser != null)
          _SignedInCard(
            strings: strings,
            syncState: syncState,
            email: currentUser.email ?? strings.signedInNoEmail,
            onRetrySync: controllerState.isSubmitting || syncState.isRunning
                ? null
                : () async {
                    await ref
                        .read(syncControllerProvider.notifier)
                        .synchronizeWithRecovery();
                  },
            onSignOut: controllerState.isSubmitting
                ? null
                : () async {
                    final signedOut = await ref
                        .read(authControllerProvider.notifier)
                        .signOut();
                    if (signedOut && context.mounted) {
                      ref
                          .read(syncControllerProvider.notifier)
                          .clearForSignedOutUser();
                    }
                  },
          )
        else
          DashboardSurfaceCard(
            radius: 28,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FittinSegmented(
                  theme: fittinTheme,
                  options: [strings.signIn, strings.createAccount],
                  value: _isSignUp ? strings.createAccount : strings.signIn,
                  expand: true,
                  onChange: (selection) {
                    setState(() {
                      _isSignUp = selection == strings.createAccount;
                    });
                    ref.read(authControllerProvider.notifier).clearMessages();
                  },
                ),
                const SizedBox(height: 20),
                TextField(
                  key: const ValueKey('account-email-field'),
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autocorrect: false,
                  autofillHints: const [AutofillHints.username],
                  decoration: InputDecoration(
                    labelText: strings.email,
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  key: const ValueKey('account-password-field'),
                  controller: _passwordController,
                  obscureText: true,
                  autocorrect: false,
                  enableSuggestions: false,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _submit(),
                  autofillHints: [
                    _isSignUp
                        ? AutofillHints.newPassword
                        : AutofillHints.password,
                  ],
                  decoration: InputDecoration(
                    labelText: strings.password,
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    key: const ValueKey('submit-account-auth'),
                    onPressed: controllerState.isSubmitting ? null : _submit,
                    child: Text(
                      controllerState.isSubmitting
                          ? strings.workingState
                          : (_isSignUp
                                ? strings.createAccount
                                : strings.signIn),
                    ),
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 16),
        if (controllerState.errorMessage != null)
          _MessageCard(message: controllerState.errorMessage!, isError: true),
        if (controllerState.infoMessage != null)
          _MessageCard(message: controllerState.infoMessage!, isError: false),
      ],
    );
  }

  Future<void> _submit() async {
    if (ref.read(authControllerProvider).isSubmitting) return;
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    if (email.isEmpty || password.isEmpty) {
      ref
          .read(authControllerProvider.notifier)
          .setValidationError(
            AppStrings.of(context, ref).isChinese
                ? '请填写邮箱和密码。'
                : 'Email and password are required.',
          );
      return;
    }

    final notifier = ref.read(authControllerProvider.notifier);
    final success = _isSignUp
        ? await notifier.signUp(email: email, password: password)
        : await notifier.signIn(email: email, password: password);
    if (success && mounted) {
      _passwordController.clear();
      FocusScope.of(context).unfocus();
    }
  }
}

class _SignedInCard extends StatelessWidget {
  const _SignedInCard({
    required this.strings,
    required this.syncState,
    required this.email,
    required this.onRetrySync,
    required this.onSignOut,
  });

  final AppStrings strings;
  final SyncControllerState syncState;
  final String email;
  final VoidCallback? onRetrySync;
  final VoidCallback? onSignOut;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final statusText = switch (syncState.stage) {
      SyncStage.hydrating => strings.syncHydrating,
      SyncStage.syncing => strings.syncInProgress,
      SyncStage.synced => strings.syncComplete,
      SyncStage.conflict => strings.syncConflictPreserved(
        syncState.conflictCount,
      ),
      SyncStage.retryNeeded =>
        syncState.errorMessage == null
            ? strings.syncRetryNeeded
            : '${strings.syncRetryNeeded} ${syncState.errorMessage!}',
      SyncStage.idle => strings.syncReady,
    };
    final syncButtonLabel =
        const {
          SyncStage.retryNeeded,
          SyncStage.conflict,
        }.contains(syncState.stage)
        ? strings.retrySync
        : strings.syncNow;
    return DashboardSurfaceCard(
      radius: 28,
      highlight: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            email,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            statusText,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.72),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.tonal(
            key: const ValueKey('retry-sync-button'),
            onPressed: onRetrySync,
            child: Text(syncButtonLabel),
          ),
          const SizedBox(height: 12),
          FilledButton.tonal(
            key: const ValueKey('sign-out-button'),
            onPressed: onSignOut,
            child: Text(strings.signOut),
          ),
        ],
      ),
    );
  }
}

class _MessageCard extends StatelessWidget {
  const _MessageCard({required this.message, required this.isError});

  final String message;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final color = isError ? colorScheme.error : colorScheme.primary;
    return DashboardSurfaceCard(
      radius: 24,
      child: Text(
        message,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: color),
      ),
    );
  }
}
