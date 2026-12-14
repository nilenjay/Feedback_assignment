import 'dart:async';

import 'package:feedback_flow/app/router/app_routes.dart';
import 'package:feedback_flow/app/theme/app_radius.dart';
import 'package:feedback_flow/app/theme/app_spacing.dart';
import 'package:feedback_flow/features/feedback/domain/entities/feedback_draft_validation.dart';
import 'package:feedback_flow/features/feedback/presentation/bloc/feedback_draft_bloc.dart';
import 'package:feedback_flow/features/feedback/presentation/bloc/feedback_draft_event.dart';
import 'package:feedback_flow/features/feedback/presentation/bloc/feedback_draft_state.dart';
import 'package:feedback_flow/features/feedback/presentation/widgets/feedback_form_field.dart';
import 'package:feedback_flow/features/feedback/presentation/widgets/feedback_navigation_button.dart';
import 'package:feedback_flow/features/feedback/presentation/widgets/feedback_workflow_scaffold.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

class BugDescriptionPage extends StatefulWidget {
  const BugDescriptionPage({super.key});

  @override
  State<BugDescriptionPage> createState() => _BugDescriptionPageState();
}

class _BugDescriptionPageState extends State<BugDescriptionPage> {
  late final TextEditingController _descriptionController;
  bool _isNavigating = false;

  @override
  void initState() {
    super.initState();
    _descriptionController = TextEditingController(
      text: context.read<FeedbackDraftBloc>().state.draft.description,
    );
  }

  @override
  void dispose() {
    _descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return FeedbackWorkflowScaffold(
      step: 2,
      title: 'Describe the issue',
      subtitle:
          'Share what happened, what you expected, and any steps that '
          'help us understand the problem.',
      backLocation: AppRoutes.feedbackUserDetails,
      child: BlocListener<FeedbackDraftBloc, FeedbackDraftState>(
        listenWhen: (FeedbackDraftState previous, FeedbackDraftState current) {
          return previous.validatedStep != current.validatedStep &&
              current.validatedStep == FeedbackStep.description;
        },
        listener: (BuildContext context, FeedbackDraftState state) {
          _openMedia();
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            BlocSelector<FeedbackDraftBloc, FeedbackDraftState, String?>(
              selector: (FeedbackDraftState state) => state.errors.description,
              builder: (BuildContext context, String? error) {
                return FeedbackFormField(
                  key: const Key('description-field'),
                  controller: _descriptionController,
                  label: 'What went wrong?',
                  hint:
                      'When I tapped export, the app closed and no file '
                      'was created.',
                  icon: Icons.bug_report_outlined,
                  errorText: error,
                  helperText:
                      'At least '
                      '${FeedbackDraftValidator.minDescriptionLength} '
                      'characters.',
                  keyboardType: TextInputType.multiline,
                  textInputAction: TextInputAction.newline,
                  textCapitalization: TextCapitalization.sentences,
                  minLines: 6,
                  maxLines: 10,
                  maxLength: FeedbackDraftValidator.maxDescriptionLength,
                  onChanged: (String value) => context
                      .read<FeedbackDraftBloc>()
                      .add(FeedbackDescriptionChanged(value)),
                );
              },
            ),
            const SizedBox(height: AppSpacing.lg),
            const _DescriptionTips(),
            const SizedBox(height: AppSpacing.xxl),
            FeedbackNavigationButton(
              key: const Key('description-continue'),
              label: 'Continue',
              icon: Icons.arrow_forward_rounded,
              onPressed: _continue,
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Your description is kept while you move between steps.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _continue() {
    if (_isNavigating) {
      return;
    }
    FocusScope.of(context).unfocus();
    context.read<FeedbackDraftBloc>().add(
      const FeedbackDescriptionValidationRequested(),
    );
  }

  void _openMedia() {
    if (!mounted || _isNavigating) {
      return;
    }
    _isNavigating = true;
    unawaited(
      context
          .push<void>(AppRoutes.feedbackMedia)
          .whenComplete(() => _isNavigating = false),
    );
  }
}

class _DescriptionTips extends StatelessWidget {
  const _DescriptionTips();

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(
                Icons.tips_and_updates_outlined,
                size: 18,
                color: scheme.primary,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'A useful report includes',
                  style: theme.textTheme.titleSmall,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'What you were doing, what you expected, and what happened '
            'instead.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
