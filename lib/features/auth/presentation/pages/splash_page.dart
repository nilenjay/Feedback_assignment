import 'package:feedback_flow/app/theme/app_spacing.dart';
import 'package:feedback_flow/core/constants/app_constants.dart';
import 'package:feedback_flow/core/widgets/app_brand_mark.dart';
import 'package:feedback_flow/core/widgets/app_loading_state.dart';
import 'package:feedback_flow/core/widgets/gradient_background.dart';
import 'package:flutter/material.dart';

class SplashPage extends StatelessWidget {
  const SplashPage({super.key});

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Scaffold(
      body: GradientBackground(
        child: SafeArea(
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                const AppBrandMark(size: 64),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  AppConstants.appName,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppSpacing.xxl),
                const AppLoadingState(message: 'Restoring your session'),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
