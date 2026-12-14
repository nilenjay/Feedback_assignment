import 'package:feedback_flow/app/di/injection.dart';
import 'package:feedback_flow/app/router/app_routes.dart';
import 'package:feedback_flow/app/theme/app_spacing.dart';
import 'package:feedback_flow/core/widgets/app_error_state.dart';
import 'package:feedback_flow/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:feedback_flow/features/auth/presentation/bloc/auth_state.dart';
import 'package:feedback_flow/features/auth/presentation/pages/login_page.dart';
import 'package:feedback_flow/features/auth/presentation/pages/splash_page.dart';
import 'package:feedback_flow/features/export/presentation/bloc/export_bloc.dart';
import 'package:feedback_flow/features/feedback/presentation/bloc/feedback_draft_bloc.dart';
import 'package:feedback_flow/features/feedback/presentation/bloc/feedback_draft_event.dart';
import 'package:feedback_flow/features/feedback/presentation/bloc/feedback_draft_state.dart';
import 'package:feedback_flow/features/feedback/presentation/pages/bug_description_page.dart';
import 'package:feedback_flow/features/feedback/presentation/pages/media_collection_page.dart';
import 'package:feedback_flow/features/feedback/presentation/pages/thank_you_page.dart';
import 'package:feedback_flow/features/feedback/presentation/pages/user_details_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

GoRouter createAppRouter({
  required AuthBloc authBloc,
  required Listenable refreshListenable,
}) {
  return GoRouter(
    initialLocation: AppRoutes.splash,
    refreshListenable: refreshListenable,
    redirect: (BuildContext context, GoRouterState state) {
      return _redirect(authBloc, state);
    },
    routes: <RouteBase>[
      GoRoute(
        path: AppRoutes.splash,
        name: AppRoutes.splashName,
        builder: (BuildContext context, GoRouterState state) {
          return const SplashPage();
        },
      ),
      GoRoute(
        path: AppRoutes.login,
        name: AppRoutes.loginName,
        builder: (BuildContext context, GoRouterState state) {
          return const LoginPage();
        },
      ),
      GoRoute(
        path: AppRoutes.root,
        name: AppRoutes.rootName,
        redirect: (BuildContext context, GoRouterState state) {
          return AppRoutes.feedbackUserDetails;
        },
      ),
      ShellRoute(
        builder: (BuildContext context, GoRouterState state, Widget child) {
          return BlocProvider<FeedbackDraftBloc>(
            create: (BuildContext context) =>
                sl<FeedbackDraftBloc>()..add(const FeedbackDraftStarted()),
            child: BlocListener<FeedbackDraftBloc, FeedbackDraftState>(
              listenWhen:
                  (FeedbackDraftState previous, FeedbackDraftState current) =>
                      !previous.isSubmissionSuccess &&
                      current.isSubmissionSuccess,
              listener: (BuildContext context, FeedbackDraftState state) {
                context.go(AppRoutes.feedbackThankYou);
              },
              child: child,
            ),
          );
        },
        routes: <RouteBase>[
          GoRoute(
            path: AppRoutes.feedbackUserDetails,
            name: AppRoutes.feedbackUserDetailsName,
            builder: (BuildContext context, GoRouterState state) {
              return BlocProvider<ExportBloc>(
                create: (BuildContext context) => sl<ExportBloc>(),
                child: const UserDetailsPage(),
              );
            },
          ),
          GoRoute(
            path: AppRoutes.feedbackDescription,
            name: AppRoutes.feedbackDescriptionName,
            builder: (BuildContext context, GoRouterState state) {
              return const BugDescriptionPage();
            },
          ),
          GoRoute(
            path: AppRoutes.feedbackMedia,
            name: AppRoutes.feedbackMediaName,
            builder: (BuildContext context, GoRouterState state) {
              return const MediaCollectionPage();
            },
          ),
          GoRoute(
            path: AppRoutes.feedbackThankYou,
            name: AppRoutes.feedbackThankYouName,
            builder: (BuildContext context, GoRouterState state) {
              return const ThankYouPage();
            },
          ),
        ],
      ),
    ],
    errorBuilder: (BuildContext context, GoRouterState state) {
      return Scaffold(
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: AppErrorState(
                title: 'Page not found',
                message: 'The page "${state.uri}" could not be found.',
                onRetry: () => context.go(AppRoutes.feedbackUserDetails),
              ),
            ),
          ),
        ),
      );
    },
  );
}

String? _redirect(AuthBloc authBloc, GoRouterState state) {
  final AuthStatus status = authBloc.state.status;
  final String location = state.matchedLocation;
  final bool isOnSplash = location == AppRoutes.splash;
  final bool isOnLogin = location == AppRoutes.login;
  final bool isOnRoot = location == AppRoutes.root;

  switch (status) {
    case AuthStatus.initial:
    case AuthStatus.checkingSession:
      return isOnSplash ? null : AppRoutes.splash;
    case AuthStatus.authenticated:
      if (isOnSplash || isOnLogin || isOnRoot) {
        return AppRoutes.feedbackUserDetails;
      }
      return null;
    case AuthStatus.unauthenticated:
    case AuthStatus.signingIn:
    case AuthStatus.signingOut:
    case AuthStatus.failure:
      return isOnLogin ? null : AppRoutes.login;
  }
}
