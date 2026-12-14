import 'package:feedback_flow/app/theme/app_radius.dart';
import 'package:feedback_flow/app/theme/app_spacing.dart';
import 'package:feedback_flow/core/constants/app_constants.dart';
import 'package:feedback_flow/core/widgets/gradient_background.dart';
import 'package:feedback_flow/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:feedback_flow/features/auth/presentation/bloc/auth_event.dart';
import 'package:feedback_flow/features/auth/presentation/bloc/auth_state.dart';
import 'package:feedback_flow/features/auth/presentation/widgets/google_sign_in_button.dart';
import 'package:feedback_flow/features/auth/presentation/widgets/login_header.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class LoginPage extends StatelessWidget {
  const LoginPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GradientBackground(
        child: SafeArea(
          child: LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              return SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: constraints.maxHeight - (AppSpacing.xl * 2),
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 460),
                      child: const _LoginCard()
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
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _LoginCard extends StatelessWidget {
  const _LoginCard();

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            const LoginHeader(),
            const SizedBox(height: AppSpacing.xxl),
            BlocBuilder<AuthBloc, AuthState>(
              builder: (BuildContext context, AuthState state) {
                final bool isLoading = state.status == AuthStatus.signingIn;
                final String? errorMessage = state.status == AuthStatus.failure
                    ? state.errorMessage
                    : null;

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    GoogleSignInButton(
                      isLoading: isLoading,
                      onPressed: () => context.read<AuthBloc>().add(
                        const AuthGoogleSignInRequested(),
                      ),
                    ),
                    AnimatedSwitcher(
                      duration: AppConstants.shortAnimation,
                      child: errorMessage == null
                          ? const SizedBox.shrink()
                          : Padding(
                              key: ValueKey<String>(errorMessage),
                              padding: const EdgeInsets.only(
                                top: AppSpacing.lg,
                              ),
                              child: _LoginError(message: errorMessage),
                            ),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: AppSpacing.xl),
            const _PrivacyNote(),
          ],
        ),
      ),
    );
  }
}

class _LoginError extends StatelessWidget {
  const _LoginError({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: scheme.errorContainer,
          borderRadius: BorderRadius.circular(AppRadius.sm),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Icon(
              Icons.error_outline_rounded,
              size: 18,
              color: scheme.onErrorContainer,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                message,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onErrorContainer,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PrivacyNote extends StatelessWidget {
  const _PrivacyNote();

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: Icon(
            Icons.lock_outline_rounded,
            size: 16,
            color: scheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(
            'Secure sign-in powered by Firebase. '
            'We never see or store your Google password.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }
}
