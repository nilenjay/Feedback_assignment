import 'package:feedback_flow/app/router/app_routes.dart';
import 'package:feedback_flow/app/theme/app_radius.dart';
import 'package:feedback_flow/app/theme/app_spacing.dart';
import 'package:feedback_flow/core/widgets/app_empty_state.dart';
import 'package:feedback_flow/features/auth/domain/entities/authenticated_user.dart';
import 'package:feedback_flow/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:feedback_flow/features/auth/presentation/bloc/auth_state.dart';
import 'package:feedback_flow/features/feedback/domain/entities/feedback_attachment.dart';
import 'package:feedback_flow/features/feedback/domain/entities/feedback_draft.dart';
import 'package:feedback_flow/features/feedback/presentation/bloc/feedback_draft_bloc.dart';
import 'package:feedback_flow/features/feedback/presentation/bloc/feedback_draft_event.dart';
import 'package:feedback_flow/features/feedback/presentation/bloc/feedback_draft_state.dart';
import 'package:feedback_flow/features/feedback/presentation/widgets/attachment_card.dart';
import 'package:feedback_flow/features/feedback/presentation/widgets/attachment_picker_sheet.dart';
import 'package:feedback_flow/features/feedback/presentation/widgets/feedback_navigation_button.dart';
import 'package:feedback_flow/features/feedback/presentation/widgets/feedback_workflow_scaffold.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class MediaCollectionPage extends StatefulWidget {
  const MediaCollectionPage({super.key});

  @override
  State<MediaCollectionPage> createState() => _MediaCollectionPageState();
}

class _MediaCollectionPageState extends State<MediaCollectionPage> {
  Future<void> _addMedia() async {
    FocusScope.of(context).unfocus();
    final FeedbackAttachmentSource? source = await showFeedbackAttachmentPicker(
      context,
    );
    if (!mounted || source == null) {
      return;
    }

    final FeedbackDraftBloc bloc = context.read<FeedbackDraftBloc>();
    switch (source) {
      case FeedbackAttachmentSource.images:
        bloc.add(const FeedbackImagesPickRequested());
      case FeedbackAttachmentSource.video:
        bloc.add(const FeedbackVideoPickRequested());
    }
  }

  void _submit() {
    final AuthState authState = context.read<AuthBloc>().state;
    final AuthenticatedUser? owner = authState.user;
    if (owner == null || owner.id.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Your session expired. Sign in again and retry.'),
        ),
      );
      return;
    }

    FocusScope.of(context).unfocus();
    context.read<FeedbackDraftBloc>().add(FeedbackSubmissionRequested(owner));
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return FeedbackWorkflowScaffold(
      step: 3,
      title: 'Add supporting media',
      subtitle:
          'Attach up to ${FeedbackDraft.maxAttachments} photos or a video '
          'that help illustrate the issue.',
      backLocation: AppRoutes.feedbackDescription,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _AttachmentSection(onAddMedia: _addMedia),
          const SizedBox(height: AppSpacing.xl),
          const _DeviceInfoCard(),
          const SizedBox(height: AppSpacing.lg),
          const _MediaMessage(),
          _SubmissionButton(onSubmit: _submit),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Your feedback and selected media are saved only on this '
            'device. Nothing is uploaded to a server.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _AttachmentSection extends StatelessWidget {
  const _AttachmentSection({required this.onAddMedia});

  final Future<void> Function() onAddMedia;

  @override
  Widget build(BuildContext context) {
    return BlocSelector<
      FeedbackDraftBloc,
      FeedbackDraftState,
      List<FeedbackAttachment>
    >(
      selector: (FeedbackDraftState state) => state.draft.attachments,
      builder: (BuildContext context, List<FeedbackAttachment> attachments) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            _SectionHeading(
              title: 'Attachments',
              trailing: '${attachments.length}/${FeedbackDraft.maxAttachments}',
            ),
            const SizedBox(height: AppSpacing.md),
            if (attachments.isEmpty)
              const Card(
                child: AppEmptyState(
                  icon: Icons.perm_media_outlined,
                  title: 'No attachments yet',
                  message:
                      'Photos or a short video can make the issue easier '
                      'to understand.',
                ),
              )
            else
              LayoutBuilder(
                builder: (BuildContext context, BoxConstraints constraints) {
                  final int columns = constraints.maxWidth >= 480 ? 3 : 2;
                  final double width =
                      (constraints.maxWidth - (AppSpacing.md * (columns - 1))) /
                      columns;

                  return Wrap(
                    spacing: AppSpacing.md,
                    runSpacing: AppSpacing.md,
                    children: attachments
                        .map((FeedbackAttachment attachment) {
                          return SizedBox(
                            width: width,
                            child: AttachmentCard(
                              key: Key('attachment-${attachment.id}'),
                              attachment: attachment,
                              onRemove: () =>
                                  context.read<FeedbackDraftBloc>().add(
                                    FeedbackAttachmentRemoved(attachment.id),
                                  ),
                            ),
                          );
                        })
                        .toList(growable: false),
                  );
                },
              ),
            const SizedBox(height: AppSpacing.md),
            BlocSelector<
              FeedbackDraftBloc,
              FeedbackDraftState,
              ({bool isDisabled, bool isAtLimit})
            >(
              selector: (FeedbackDraftState state) {
                final bool isAtLimit =
                    state.draft.attachments.length >=
                    FeedbackDraft.maxAttachments;
                return (
                  isDisabled: state.isBusy || isAtLimit,
                  isAtLimit: isAtLimit,
                );
              },
              builder:
                  (
                    BuildContext context,
                    ({bool isDisabled, bool isAtLimit}) status,
                  ) {
                    return OutlinedButton(
                      key: const Key('media-add-button'),
                      onPressed: status.isDisabled ? null : onAddMedia,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          const Icon(Icons.add_photo_alternate_outlined),
                          const SizedBox(width: AppSpacing.sm),
                          Flexible(
                            child: Text(
                              status.isAtLimit
                                  ? 'Attachment limit reached'
                                  : 'Add media',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
            ),
          ],
        );
      },
    );
  }
}

class _DeviceInfoCard extends StatelessWidget {
  const _DeviceInfoCard();

  @override
  Widget build(BuildContext context) {
    return BlocSelector<
      FeedbackDraftBloc,
      FeedbackDraftState,
      ({String? description, bool isLoading})
    >(
      selector: (FeedbackDraftState state) => (
        description: state.draft.deviceDescription,
        isLoading: state.isDeviceInfoLoading,
      ),
      builder:
          (BuildContext context, ({String? description, bool isLoading}) info) {
            final ThemeData theme = Theme.of(context);
            final ColorScheme scheme = theme.colorScheme;

            return Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: scheme.primaryContainer,
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                      ),
                      child: Icon(
                        Icons.phone_android_rounded,
                        color: scheme.onPrimaryContainer,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            'Device information',
                            style: theme.textTheme.titleSmall,
                          ),
                          const SizedBox(height: AppSpacing.xxs),
                          if (info.isLoading)
                            Row(
                              children: <Widget>[
                                const SizedBox(
                                  width: 14,
                                  height: 14,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                Expanded(
                                  child: Text(
                                    'Collecting device details...',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                              ],
                            )
                          else
                            Text(
                              info.description ??
                                  'Device information is unavailable.',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            'Only the model and OS version are included.',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
    );
  }
}

class _MediaMessage extends StatelessWidget {
  const _MediaMessage();

  @override
  Widget build(BuildContext context) {
    return BlocSelector<
      FeedbackDraftBloc,
      FeedbackDraftState,
      ({String? message, bool isError, bool isSuccess})
    >(
      selector: (FeedbackDraftState state) => (
        message: _messageWithCleanupWarning(state),
        isError: state.messageIsError,
        isSuccess: state.isSubmissionSuccess,
      ),
      builder:
          (
            BuildContext context,
            ({String? message, bool isError, bool isSuccess}) info,
          ) {
            final String? message = info.message;
            if (message == null || (!info.isError && !info.isSuccess)) {
              return const SizedBox.shrink();
            }

            final ThemeData theme = Theme.of(context);
            final ColorScheme scheme = theme.colorScheme;
            final Color foreground = info.isError
                ? scheme.onErrorContainer
                : scheme.onPrimaryContainer;

            return AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              child: Container(
                key: ValueKey<String>(message),
                margin: const EdgeInsets.only(bottom: AppSpacing.lg),
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: info.isError
                      ? scheme.errorContainer
                      : scheme.primaryContainer,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Icon(
                      info.isError
                          ? Icons.error_outline_rounded
                          : Icons.check_circle_outline_rounded,
                      size: 20,
                      color: foreground,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        message,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: foreground,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
    );
  }
}

String? _messageWithCleanupWarning(FeedbackDraftState state) {
  final String? message = state.message;
  if (message == null || state.orphanedMediaUris.isEmpty) {
    return message;
  }
  final int count = state.orphanedMediaUris.length;
  return '$message $count copied ${count == 1 ? 'file' : 'files'} could '
      'not be removed from this device.';
}

class _SubmissionButton extends StatelessWidget {
  const _SubmissionButton({required this.onSubmit});

  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    return BlocSelector<
      FeedbackDraftBloc,
      FeedbackDraftState,
      ({bool isLoading, bool isSuccess})
    >(
      selector: (FeedbackDraftState state) =>
          (isLoading: state.isSubmitting, isSuccess: state.isSubmissionSuccess),
      builder:
          (BuildContext context, ({bool isLoading, bool isSuccess}) status) {
            return FeedbackNavigationButton(
              key: const Key('media-submit-button'),
              label: 'Submit feedback',
              loadingLabel: 'Saving feedback...',
              isLoading: status.isLoading,
              onPressed: status.isLoading || status.isSuccess ? null : onSubmit,
              icon: Icons.check_rounded,
            );
          },
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.title, required this.trailing});

  final String title;
  final String trailing;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    return Row(
      children: <Widget>[
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleMedium,
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.xxs + 2,
          ),
          decoration: BoxDecoration(
            color: scheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(AppRadius.pill),
          ),
          child: Text(
            trailing,
            style: theme.textTheme.labelSmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }
}
