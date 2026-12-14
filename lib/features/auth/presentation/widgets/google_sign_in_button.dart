import 'package:feedback_flow/app/theme/app_radius.dart';
import 'package:feedback_flow/app/theme/app_spacing.dart';
import 'package:feedback_flow/core/constants/app_constants.dart';
import 'package:flutter/material.dart';

class GoogleSignInButton extends StatelessWidget {
  const GoogleSignInButton({
    super.key,
    required this.isLoading,
    required this.onPressed,
  });

  final bool isLoading;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    return SizedBox(
      width: double.infinity,
      child: FilledButton(
        key: const Key('google-sign-in-button'),
        onPressed: isLoading ? null : onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: scheme.surface,
          foregroundColor: scheme.onSurface,
          disabledBackgroundColor: scheme.surface,
          disabledForegroundColor: scheme.onSurface.withValues(alpha: 0.62),
          minimumSize: const Size(64, 56),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xl,
            vertical: AppSpacing.md,
          ),
          side: BorderSide(color: scheme.outline),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          textStyle: theme.textTheme.labelLarge,
        ),
        child: AnimatedSwitcher(
          duration: AppConstants.shortAnimation,
          child: isLoading
              ? Row(
                  key: const ValueKey<String>('google-sign-in-loading'),
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: scheme.primary,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    const Text('Signing in...'),
                  ],
                )
              : Row(
                  key: const ValueKey<String>('google-sign-in-idle'),
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Image.asset(
                      'assets/images/google_logo.png',
                      width: 20,
                      height: 20,
                      semanticLabel: 'Google',
                    ),
                    const SizedBox(width: AppSpacing.md),
                    const Text('Continue with Google'),
                  ],
                ),
        ),
      ),
    );
  }
}
