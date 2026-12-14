import 'dart:async';

import 'package:feedback_flow/app/di/injection.dart';
import 'package:feedback_flow/app/router/app_router.dart';
import 'package:feedback_flow/app/router/go_router_refresh_stream.dart';
import 'package:feedback_flow/app/theme/app_theme.dart';
import 'package:feedback_flow/app/theme/theme_mode_cubit.dart';
import 'package:feedback_flow/core/constants/app_constants.dart';
import 'package:feedback_flow/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:feedback_flow/features/auth/presentation/bloc/auth_event.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

class FeedbackFlowApp extends StatefulWidget {
  const FeedbackFlowApp({super.key});

  @override
  State<FeedbackFlowApp> createState() => _FeedbackFlowAppState();
}

class _FeedbackFlowAppState extends State<FeedbackFlowApp> {
  late final ThemeModeCubit _themeModeCubit;
  late final AuthBloc _authBloc;
  late final GoRouterRefreshStream _authRefresh;
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _themeModeCubit = sl<ThemeModeCubit>();
    _authBloc = sl<AuthBloc>()..add(const AuthStarted());
    _authRefresh = GoRouterRefreshStream(_authBloc.stream);
    _router = createAppRouter(
      authBloc: _authBloc,
      refreshListenable: _authRefresh,
    );
  }

  @override
  void dispose() {
    _router.dispose();
    _authRefresh.dispose();
    unawaited(_authBloc.close());
    unawaited(_themeModeCubit.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: <BlocProvider<dynamic>>[
        BlocProvider<ThemeModeCubit>.value(value: _themeModeCubit),
        BlocProvider<AuthBloc>.value(value: _authBloc),
      ],
      child: BlocBuilder<ThemeModeCubit, ThemeMode>(
        builder: (BuildContext context, ThemeMode themeMode) {
          return MaterialApp.router(
            title: AppConstants.appName,
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: themeMode,
            routerConfig: _router,
          );
        },
      ),
    );
  }
}
