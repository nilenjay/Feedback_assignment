import 'dart:async';

import 'package:feedback_flow/app/router/app_routes.dart';
import 'package:feedback_flow/app/theme/app_radius.dart';
import 'package:feedback_flow/app/theme/app_spacing.dart';
import 'package:feedback_flow/features/export/presentation/widgets/export_feedback_card.dart';
import 'package:feedback_flow/features/feedback/domain/entities/feedback_draft.dart';
import 'package:feedback_flow/features/feedback/presentation/bloc/feedback_draft_bloc.dart';
import 'package:feedback_flow/features/feedback/presentation/bloc/feedback_draft_event.dart';
import 'package:feedback_flow/features/feedback/presentation/bloc/feedback_draft_state.dart';
import 'package:feedback_flow/features/feedback/presentation/widgets/feedback_form_field.dart';
import 'package:feedback_flow/features/feedback/presentation/widgets/feedback_navigation_button.dart';
import 'package:feedback_flow/features/feedback/presentation/widgets/feedback_workflow_scaffold.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

class UserDetailsPage extends StatefulWidget {
  const UserDetailsPage({super.key});

  @override
  State<UserDetailsPage> createState() => _UserDetailsPageState();
}

class _UserDetailsPageState extends State<UserDetailsPage> {
  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  late final TextEditingController _contactController;
  bool _isNavigating = false;

  @override
  void initState() {
    super.initState();
    final FeedbackDraft draft = context.read<FeedbackDraftBloc>().state.draft;
    _nameController = TextEditingController(text: draft.userName);
    _emailController = TextEditingController(text: draft.userEmail);
    _contactController = TextEditingController(text: draft.contactNumber);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _contactController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FeedbackWorkflowScaffold(
      step: 1,
      title: 'Tell us about yourself',
      subtitle:
          'These details identify the person sharing this feedback. '
          'Your signed-in account stays linked as the device owner.',
      child: BlocListener<FeedbackDraftBloc, FeedbackDraftState>(
        listenWhen: (FeedbackDraftState previous, FeedbackDraftState current) {
          return previous.validatedStep != current.validatedStep &&
              current.validatedStep == FeedbackStep.userDetails;
        },
        listener: (BuildContext context, FeedbackDraftState state) {
          _openDescription();
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            const _PrivacyCard(),
            const SizedBox(height: AppSpacing.xl),
            BlocSelector<FeedbackDraftBloc, FeedbackDraftState, String?>(
              selector: (FeedbackDraftState state) => state.errors.name,
              builder: (BuildContext context, String? error) {
                return FeedbackFormField(
                  key: const Key('user-name-field'),
                  controller: _nameController,
                  label: 'Full name',
                  hint: 'Aria Stone',
                  icon: Icons.person_outline_rounded,
                  errorText: error,
                  keyboardType: TextInputType.name,
                  textInputAction: TextInputAction.next,
                  textCapitalization: TextCapitalization.words,
                  autofillHints: const <String>[AutofillHints.name],
                  onChanged: (String value) => context
                      .read<FeedbackDraftBloc>()
                      .add(FeedbackUserNameChanged(value)),
                );
              },
            ),
            const SizedBox(height: AppSpacing.lg),
            BlocSelector<FeedbackDraftBloc, FeedbackDraftState, String?>(
              selector: (FeedbackDraftState state) => state.errors.email,
              builder: (BuildContext context, String? error) {
                return FeedbackFormField(
                  key: const Key('user-email-field'),
                  controller: _emailController,
                  label: 'Email address',
                  hint: 'aria@example.com',
                  icon: Icons.alternate_email_rounded,
                  errorText: error,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autofillHints: const <String>[AutofillHints.email],
                  onChanged: (String value) => context
                      .read<FeedbackDraftBloc>()
                      .add(FeedbackUserEmailChanged(value)),
                );
              },
            ),
            const SizedBox(height: AppSpacing.lg),
            BlocSelector<FeedbackDraftBloc, FeedbackDraftState, String?>(
              selector: (FeedbackDraftState state) => state.errors.contact,
              builder: (BuildContext context, String? error) {
                return FeedbackFormField(
                  key: const Key('user-contact-field'),
                  controller: _contactController,
                  label: 'Contact number (optional)',
                  hint: '+1 555 123 4567',
                  icon: Icons.phone_outlined,
                  errorText: error,
                  helperText:
                      'Optional. Add a number if you would like a reply.',
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.done,
                  autofillHints: const <String>[AutofillHints.telephoneNumber],
                  onChanged: (String value) => context
                      .read<FeedbackDraftBloc>()
                      .add(FeedbackContactChanged(value)),
                );
              },
            ),
            const SizedBox(height: AppSpacing.xxl),
            FeedbackNavigationButton(
              key: const Key('user-details-continue'),
              label: 'Continue',
              icon: Icons.arrow_forward_rounded,
              onPressed: _continue,
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Step 1 checks your name and email before moving on.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            const ExportFeedbackCard(),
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
      const FeedbackUserDetailsValidationRequested(),
    );
  }

  void _openDescription() {
    if (!mounted || _isNavigating) {
      return;
    }
    _isNavigating = true;
    unawaited(
      context
          .push<void>(AppRoutes.feedbackDescription)
          .whenComplete(() => _isNavigating = false),
    );
  }
}

class _PrivacyCard extends StatelessWidget {
  const _PrivacyCard();

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: scheme.primaryContainer.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(
            Icons.shield_outlined,
            size: 20,
            color: scheme.onPrimaryContainer,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              'The submitter details below can be different from the '
              'account signed in on this device.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onPrimaryContainer,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
