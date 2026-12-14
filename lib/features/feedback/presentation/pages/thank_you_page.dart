import 'dart:async';

import 'package:feedback_flow/app/router/app_routes.dart';
import 'package:feedback_flow/app/theme/app_spacing.dart';
import 'package:feedback_flow/core/constants/app_constants.dart';
import 'package:feedback_flow/core/widgets/app_brand_mark.dart';
import 'package:feedback_flow/core/widgets/gradient_background.dart';
import 'package:feedback_flow/features/feedback/domain/entities/saved_feedback.dart';
import 'package:feedback_flow/features/feedback/presentation/bloc/feedback_draft_bloc.dart';
import 'package:feedback_flow/features/feedback/presentation/bloc/feedback_draft_event.dart';
import 'package:feedback_flow/features/feedback/presentation/bloc/feedback_draft_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

class ThankYouPage extends StatefulWidget {
  const ThankYouPage({super.key});

  @override
  State<ThankYouPage> createState() => _ThankYouPageState();
}

class _ThankYouPageState extends State<ThankYouPage> {
  static const Duration _autoReturnDelay = Duration(seconds: 4);

  Timer? _autoReturnTimer;
  bool _checkedInitialState = false;
  bool _isLeaving = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_checkedInitialState) {
      return;
    }
    _checkedInitialState = true;

    final FeedbackDraftState state = context.read<FeedbackDraftBloc>().state;
    if (state.isSubmissionSuccess) {
      _scheduleAutoReturn();
    } else {
      _redirectToWorkflow();
    }
  }

  @override
  void dispose() {
    _autoReturnTimer?.cancel();
    super.dispose();
  }

  void _scheduleAutoReturn() {
    if (_autoReturnTimer != null || _isLeaving) {
      return;
    }
    _autoReturnTimer = Timer(_autoReturnDelay, () {
      if (!mounted) {
        return;
      }
      final FeedbackDraftState state = context.read<FeedbackDraftBloc>().state;
      if (state.isSubmissionSuccess) {
        _leave(resetDraft: true);
      }
    });
  }

  void _redirectToWorkflow() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      _leave(resetDraft: false);
    });
  }

  void _leave({required bool resetDraft}) {
    if (_isLeaving) {
      return;
    }
    _isLeaving = true;
    _autoReturnTimer?.cancel();
    if (resetDraft) {
      context.read<FeedbackDraftBloc>().add(const FeedbackDraftReset());
    }
    context.go(AppRoutes.feedbackUserDetails);
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<FeedbackDraftBloc, FeedbackDraftState>(
      listenWhen: (FeedbackDraftState previous, FeedbackDraftState current) {
        return !previous.isSubmissionSuccess && current.isSubmissionSuccess;
      },
      listener: (BuildContext context, FeedbackDraftState state) {
        _scheduleAutoReturn();
      },
      builder: (BuildContext context, FeedbackDraftState state) {
        if (!state.isSubmissionSuccess) {
          return const _RedirectingScaffold();
        }
        return _ThankYouContent(
          savedFeedback: state.savedFeedback!,
          onStartNew: () => _leave(resetDraft: true),
          autoReturnDelay: _autoReturnDelay,
        );
      },
    );
  }
}

class _ThankYouContent extends StatelessWidget {
  const _ThankYouContent({
    required this.savedFeedback,
    required this.onStartNew,
    required this.autoReturnDelay,
  });

  final SavedFeedback savedFeedback;
  final VoidCallback onStartNew;
  final Duration autoReturnDelay;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final int mediaCount = savedFeedback.media.length;

    return Scaffold(
      key: const Key('thank-you-page'),
      body: GradientBackground(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    const Center(child: AppBrandMark(size: 48))
                        .animate()
                        .fadeIn(duration: AppConstants.shortAnimation)
                        .slideY(begin: -0.15, end: 0),
                    const SizedBox(height: AppSpacing.xxl),
                    Center(
                          child: Container(
                            width: 112,
                            height: 112,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: <Color>[
                                  scheme.primary,
                                  scheme.secondary,
                                ],
                              ),
                              boxShadow: <BoxShadow>[
                                BoxShadow(
                                  color: scheme.primary.withValues(alpha: 0.30),
                                  blurRadius: 30,
                                  offset: const Offset(0, 14),
                                ),
                              ],
                            ),
                            child: Icon(
                              Icons.check_rounded,
                              color: scheme.onPrimary,
                              size: 58,
                            ),
                          ),
                        )
                        .animate()
                        .scale(
                          begin: const Offset(0.55, 0.55),
                          end: const Offset(1, 1),
                          duration: AppConstants.longAnimation,
                          curve: Curves.elasticOut,
                        )
                        .fadeIn(duration: AppConstants.shortAnimation),
                    const SizedBox(height: AppSpacing.xxl),
                    Text(
                          'Thank you!',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.headlineLarge,
                        )
                        .animate(delay: const Duration(milliseconds: 140))
                        .fadeIn(duration: AppConstants.mediumAnimation)
                        .slideY(begin: 0.08, end: 0),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                          'Your feedback was saved on this device.',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyLarge?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        )
                        .animate(delay: const Duration(milliseconds: 220))
                        .fadeIn(duration: AppConstants.mediumAnimation)
                        .slideY(begin: 0.08, end: 0),
                    const SizedBox(height: AppSpacing.xxl),
                    Card(
                          child: Padding(
                            padding: const EdgeInsets.all(AppSpacing.lg),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Icon(
                                  Icons.inventory_2_outlined,
                                  color: scheme.primary,
                                ),
                                const SizedBox(width: AppSpacing.md),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: <Widget>[
                                      Text(
                                        'Saved locally',
                                        style: theme.textTheme.titleSmall,
                                      ),
                                      const SizedBox(height: AppSpacing.xxs),
                                      Text(
                                        mediaCount == 0
                                            ? 'Your report is stored in the '
                                                  'local feedback database.'
                                            : 'Your report and $mediaCount '
                                                  '${mediaCount == 1 ? 'media item are' : 'media items are'} '
                                                  'stored on this device.',
                                        style: theme.textTheme.bodyMedium
                                            ?.copyWith(
                                              color: scheme.onSurfaceVariant,
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                        .animate(delay: const Duration(milliseconds: 300))
                        .fadeIn(duration: AppConstants.mediumAnimation)
                        .slideY(begin: 0.06, end: 0),
                    const SizedBox(height: AppSpacing.xl),
                    SizedBox(
                      height: 56,
                      child: FilledButton(
                        key: const Key('new-feedback-button'),
                        onPressed: onStartNew,
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Icon(Icons.add_comment_outlined),
                            SizedBox(width: AppSpacing.sm),
                            Flexible(
                              child: Text(
                                'Start new feedback',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      'Returning to the feedback form in '
                      '${autoReturnDelay.inSeconds} seconds.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RedirectingScaffold extends StatelessWidget {
  const _RedirectingScaffold();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      key: Key('thank-you-redirecting'),
      body: SafeArea(child: Center(child: CircularProgressIndicator())),
    );
  }
}
