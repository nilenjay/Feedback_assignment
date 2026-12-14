import 'package:feedback_flow/core/errors/app_failure.dart';
import 'package:firebase_core/firebase_core.dart';

Future<void> initializeFirebase() async {
  if (Firebase.apps.isNotEmpty) {
    return;
  }

  try {
    await Firebase.initializeApp();
  } on FirebaseException catch (error) {
    throw FirebaseInitializationFailure(
      'Firebase could not be initialized. '
      'Verify google-services.json and the Google Services Gradle plugin.',
      cause: error,
    );
  } catch (error) {
    throw FirebaseInitializationFailure(
      'Firebase could not be initialized due to an unexpected configuration error.',
      cause: error,
    );
  }
}
