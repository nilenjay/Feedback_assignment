import 'package:feedback_flow/app/app.dart';
import 'package:feedback_flow/app/bootstrap_error_app.dart';
import 'package:feedback_flow/app/di/injection.dart';
import 'package:feedback_flow/core/errors/app_failure.dart';
import 'package:feedback_flow/core/services/database/database_service.dart';
import 'package:feedback_flow/core/services/firebase_bootstrap.dart';
import 'package:flutter/material.dart';

Future<void> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await initializeFirebase();
  } on AppFailure catch (failure) {
    runApp(BootstrapErrorApp(message: failure.message));
    return;
  }

  configureDependencies();

  if (sl.isRegistered<DatabaseService>()) {
    try {
      await sl<DatabaseService>().initialize();
    } on AppFailure catch (failure) {
      runApp(BootstrapErrorApp(message: failure.message));
      return;
    }
  }

  runApp(const FeedbackFlowApp());
}
