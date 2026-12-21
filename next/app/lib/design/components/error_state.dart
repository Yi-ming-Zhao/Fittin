/// Something failed: the shape of an empty state with a `warning` icon, what failed in
/// plain words, and Try again.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/strings.dart';
import '../theme_scope.dart';
import 'empty_state.dart';

class ErrorState extends StatelessWidget {
  const ErrorState({
    super.key,
    required this.title,
    required this.body,
    this.onRetry,
    this.icon = Icons.cloud_off_rounded,
  });

  final String title;
  final String body;
  final VoidCallback? onRetry;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final design = context.design;
    return EmptyState(
      icon: icon,
      iconColor: design.tokens.warning,
      title: title,
      body: body,
      action: onRetry == null ? null : Strings(design.language).t('retry'),
      onAction: onRetry,
    );
  }
}
