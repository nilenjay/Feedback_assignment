import 'package:feedback_flow/app/theme/app_spacing.dart';
import 'package:feedback_flow/app/theme/theme_mode_cubit.dart';
import 'package:feedback_flow/core/constants/app_constants.dart';
import 'package:feedback_flow/core/widgets/app_brand_mark.dart';
import 'package:feedback_flow/core/widgets/gradient_background.dart';
import 'package:feedback_flow/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:feedback_flow/features/auth/presentation/bloc/auth_event.dart';
import 'package:feedback_flow/features/auth/presentation/bloc/auth_state.dart';
import 'package:feedback_flow/features/feedback/presentation/widgets/feedback_progress_indicator.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

class FeedbackWorkflowScaffold extends StatelessWidget {
  const FeedbackWorkflowScaffold({
    super.key,
    required this.step,
    required this.title,
    required this.subtitle,
    required this.child,
    this.backLocation,
  });

  final int step;
  final String title;
  final String subtitle;
  final Widget child;
  final String? backLocation;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: backLocation == null
            ? null
            : IconButton(
                key: const Key('feedback-back-button'),
                tooltip: 'Back',
                onPressed: () => _goBack(context),
                icon: const Icon(Icons.arrow_back_rounded),
              ),
        titleSpacing: backLocation == null ? AppSpacing.xl : AppSpacing.sm,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const AppBrandMark(size: 28, showShadow: false),
            const SizedBox(width: AppSpacing.sm),
            Flexible(
              child: Text(
                AppConstants.appName,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        actions: <Widget>[
          BlocBuilder<ThemeModeCubit, ThemeMode>(
            builder: (BuildContext context, ThemeMode mode) {
              return IconButton(
                key: const Key('theme-toggle-button'),
                tooltip: isDark
                    ? 'Switch to light theme'
                    : 'Switch to dark theme',
                onPressed: () => context.read<ThemeModeCubit>().toggle(),
                icon: Icon(
                  isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                ),
              );
            },
          ),
          BlocBuilder<AuthBloc, AuthState>(
            builder: (BuildContext context, AuthState authState) {
              final bool isSigningOut =
                  authState.status == AuthStatus.signingOut;
              return IconButton(
                key: const Key('logout-button'),
                tooltip: 'Sign out',
                onPressed: isSigningOut
                    ? null
                    : () => context.read<AuthBloc>().add(
                        const AuthSignOutRequested(),
                      ),
                icon: isSigningOut
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.logout_rounded),
              );
            },
          ),
          const SizedBox(width: AppSpacing.sm),
        ],
      ),
      body: GradientBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.xl,
              kToolbarHeight + AppSpacing.xl,
              AppSpacing.xl,
              AppSpacing.xxl,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            FeedbackProgressIndicator(step: step),
                            const SizedBox(height: AppSpacing.xl),
                            Text(title, style: theme.textTheme.headlineMedium),
                            const SizedBox(height: AppSpacing.sm),
                            Text(
                              subtitle,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        )
                        .animate()
                        .fadeIn(
                          duration: AppConstants.mediumAnimation,
                          curve: Curves.easeOutCubic,
                        )
                        .slideY(
                          begin: 0.04,
                          end: 0,
                          duration: AppConstants.mediumAnimation,
                          curve: Curves.easeOutCubic,
                        ),
                    const SizedBox(height: AppSpacing.xl),
                    child,
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _goBack(BuildContext context) {
    if (context.canPop()) {
      context.pop();
      return;
    }
    final String? fallback = backLocation;
    if (fallback != null) {
      context.go(fallback);
    }
  }
}
