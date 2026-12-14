import 'package:feedback_flow/app/theme/app_radius.dart';
import 'package:feedback_flow/app/theme/app_spacing.dart';
import 'package:feedback_flow/features/export/presentation/bloc/export_bloc.dart';
import 'package:feedback_flow/features/export/presentation/bloc/export_event.dart';
import 'package:feedback_flow/features/export/presentation/bloc/export_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class ExportFeedbackCard extends StatelessWidget {
  const ExportFeedbackCard({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ExportBloc, ExportState>(
      builder: (BuildContext context, ExportState state) {
        final ThemeData theme = Theme.of(context);
        final ColorScheme scheme = theme.colorScheme;
        final bool isBusy = state.isBusy;

        return Card(
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              ListTile(
                key: const Key('export-button'),
                enabled: !isBusy,
                onTap: isBusy
                    ? null
                    : () => context.read<ExportBloc>().add(
                        const ExportCsvRequested(),
                      ),
                leading: Icon(
                  Icons.ios_share_rounded,
                  color: isBusy ? scheme.onSurfaceVariant : scheme.primary,
                ),
                title: Text('Export CSV', style: theme.textTheme.titleSmall),
                subtitle: Text(
                  isBusy
                      ? 'Preparing a secure export...'
                      : 'Download your saved feedback after device '
                            'authentication.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                trailing: isBusy
                    ? const SizedBox(
                        key: Key('export-progress'),
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Icon(
                        Icons.chevron_right_rounded,
                        color: scheme.onSurfaceVariant,
                      ),
              ),
              if (isBusy) const LinearProgressIndicator(minHeight: 2),
              if (state.message != null && !isBusy)
                _ExportStatusMessage(state: state),
            ],
          ),
        );
      },
    );
  }
}

class _ExportStatusMessage extends StatelessWidget {
  const _ExportStatusMessage({required this.state});

  final ExportState state;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final (
      Color background,
      Color foreground,
      IconData icon,
    ) = switch (state.status) {
      ExportStatus.success => (
        scheme.primaryContainer,
        scheme.onPrimaryContainer,
        Icons.check_circle_outline_rounded,
      ),
      ExportStatus.cancelled => (
        scheme.tertiaryContainer,
        scheme.onTertiaryContainer,
        Icons.info_outline_rounded,
      ),
      ExportStatus.failure => (
        scheme.errorContainer,
        scheme.onErrorContainer,
        Icons.error_outline_rounded,
      ),
      ExportStatus.empty => (
        scheme.surfaceContainerHighest,
        scheme.onSurfaceVariant,
        Icons.inbox_outlined,
      ),
      ExportStatus.idle || ExportStatus.inProgress => (
        scheme.surfaceContainerHighest,
        scheme.onSurfaceVariant,
        Icons.info_outline_rounded,
      ),
    };

    return Container(
      margin: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        0,
        AppSpacing.md,
        AppSpacing.md,
      ),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Icon(icon, size: 20, color: foreground),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  state.message!,
                  style: theme.textTheme.bodySmall?.copyWith(color: foreground),
                ),
              ),
            ],
          ),
          if (state.canRetry) ...<Widget>[
            const SizedBox(height: AppSpacing.sm),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                key: const Key('export-retry-button'),
                onPressed: () =>
                    context.read<ExportBloc>().add(const ExportCsvRequested()),
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Retry export'),
                style: TextButton.styleFrom(foregroundColor: foreground),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
