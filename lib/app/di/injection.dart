import 'package:feedback_flow/app/theme/theme_mode_cubit.dart';
import 'package:feedback_flow/core/services/authentication/biometric_authentication_service.dart';
import 'package:feedback_flow/core/services/database/app_database.dart';
import 'package:feedback_flow/core/services/database/database_service.dart';
import 'package:feedback_flow/core/services/media/media_storage_service.dart';
import 'package:feedback_flow/core/services/media/media_store_gateway.dart';
import 'package:feedback_flow/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:feedback_flow/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:feedback_flow/features/auth/domain/repositories/auth_repository.dart';
import 'package:feedback_flow/features/auth/domain/usecases/sign_in_with_google.dart';
import 'package:feedback_flow/features/auth/domain/usecases/sign_out.dart';
import 'package:feedback_flow/features/auth/domain/usecases/watch_auth_state.dart';
import 'package:feedback_flow/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:feedback_flow/features/export/data/datasources/csv_export_data_source.dart';
import 'package:feedback_flow/features/export/data/datasources/firebase_export_owner_provider.dart';
import 'package:feedback_flow/features/export/data/repositories/export_repository_impl.dart';
import 'package:feedback_flow/features/export/domain/repositories/export_repository.dart';
import 'package:feedback_flow/features/export/domain/services/export_owner_provider.dart';
import 'package:feedback_flow/features/export/domain/services/feedback_csv_generator.dart';
import 'package:feedback_flow/features/export/domain/usecases/export_feedback_csv.dart';
import 'package:feedback_flow/features/export/presentation/bloc/export_bloc.dart';
import 'package:feedback_flow/features/feedback/data/datasources/device_info_feedback_device_info_provider.dart';
import 'package:feedback_flow/features/feedback/data/datasources/feedback_local_data_source.dart';
import 'package:feedback_flow/features/feedback/data/datasources/image_picker_feedback_media_picker.dart';
import 'package:feedback_flow/features/feedback/data/repositories/feedback_repository_impl.dart';
import 'package:feedback_flow/features/feedback/domain/repositories/feedback_repository.dart';
import 'package:feedback_flow/features/feedback/domain/services/feedback_device_info_provider.dart';
import 'package:feedback_flow/features/feedback/domain/services/feedback_media_picker.dart';
import 'package:feedback_flow/features/feedback/domain/usecases/get_feedback_by_id.dart';
import 'package:feedback_flow/features/feedback/domain/usecases/get_feedback_by_owner.dart';
import 'package:feedback_flow/features/feedback/domain/usecases/submit_feedback.dart';
import 'package:feedback_flow/features/feedback/presentation/bloc/feedback_draft_bloc.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:get_it/get_it.dart';

final GetIt sl = GetIt.instance;

void configureDependencies({
  AuthRepository? authRepository,
  FeedbackMediaPicker? mediaPicker,
  FeedbackDeviceInfoProvider? deviceInfoProvider,
  DatabaseService? databaseService,
  FeedbackRepository? feedbackRepository,
  MediaStorageService? mediaStorageService,
  BiometricAuthenticationService? biometricAuthenticationService,
  ExportOwnerProvider? exportOwnerProvider,
  ExportRepository? exportRepository,
}) {
  if (!sl.isRegistered<FirebaseAuth>()) {
    sl.registerLazySingleton<FirebaseAuth>(() => FirebaseAuth.instance);
  }

  if (!sl.isRegistered<AuthRemoteDataSource>()) {
    sl.registerLazySingleton<AuthRemoteDataSource>(
      () => FirebaseAuthRemoteDataSource(sl<FirebaseAuth>()),
    );
  }

  if (!sl.isRegistered<AuthRepository>()) {
    sl.registerLazySingleton<AuthRepository>(
      () => authRepository ?? AuthRepositoryImpl(sl<AuthRemoteDataSource>()),
    );
  }

  if (!sl.isRegistered<WatchAuthState>()) {
    sl.registerLazySingleton<WatchAuthState>(
      () => WatchAuthState(sl<AuthRepository>()),
    );
  }

  if (!sl.isRegistered<SignInWithGoogle>()) {
    sl.registerLazySingleton<SignInWithGoogle>(
      () => SignInWithGoogle(sl<AuthRepository>()),
    );
  }

  if (!sl.isRegistered<SignOut>()) {
    sl.registerLazySingleton<SignOut>(() => SignOut(sl<AuthRepository>()));
  }

  if (!sl.isRegistered<FeedbackMediaPicker>()) {
    sl.registerLazySingleton<FeedbackMediaPicker>(
      () => mediaPicker ?? ImagePickerFeedbackMediaPicker(),
    );
  }

  if (!sl.isRegistered<FeedbackDeviceInfoProvider>()) {
    sl.registerLazySingleton<FeedbackDeviceInfoProvider>(
      () => deviceInfoProvider ?? DeviceInfoFeedbackDeviceInfoProvider(),
    );
  }

  if (!sl.isRegistered<FeedbackRepository>()) {
    if (feedbackRepository != null) {
      sl.registerSingleton<FeedbackRepository>(feedbackRepository);
    } else {
      if (!sl.isRegistered<DatabaseService>()) {
        sl.registerLazySingleton<DatabaseService>(
          () => databaseService ?? AppDatabase(),
        );
      }
      if (!sl.isRegistered<FeedbackLocalDataSource>()) {
        sl.registerLazySingleton<FeedbackLocalDataSource>(
          () => SqfliteFeedbackLocalDataSource(sl<DatabaseService>()),
        );
      }
      sl.registerLazySingleton<FeedbackRepository>(
        () => FeedbackRepositoryImpl(sl<FeedbackLocalDataSource>()),
      );
    }
  }

  if (!sl.isRegistered<MediaStorageService>()) {
    if (mediaStorageService != null) {
      sl.registerSingleton<MediaStorageService>(mediaStorageService);
    } else {
      sl.registerLazySingleton<MediaStorageService>(
        () => const AndroidMediaStorageService(
          gateway: MethodChannelMediaStoreGateway(),
        ),
      );
    }
  }

  if (!sl.isRegistered<SubmitFeedback>()) {
    sl.registerLazySingleton<SubmitFeedback>(
      () => SubmitFeedback(
        repository: sl<FeedbackRepository>(),
        mediaStorage: sl<MediaStorageService>(),
      ),
    );
  }

  if (!sl.isRegistered<GetFeedbackByOwner>()) {
    sl.registerLazySingleton<GetFeedbackByOwner>(
      () => GetFeedbackByOwner(sl<FeedbackRepository>()),
    );
  }

  if (!sl.isRegistered<GetFeedbackById>()) {
    sl.registerLazySingleton<GetFeedbackById>(
      () => GetFeedbackById(sl<FeedbackRepository>()),
    );
  }

  if (!sl.isRegistered<BiometricAuthenticationService>()) {
    if (biometricAuthenticationService != null) {
      sl.registerSingleton<BiometricAuthenticationService>(
        biometricAuthenticationService,
      );
    } else {
      sl.registerLazySingleton<BiometricAuthenticationService>(
        LocalAuthBiometricAuthenticationService.new,
      );
    }
  }

  if (!sl.isRegistered<ExportOwnerProvider>()) {
    if (exportOwnerProvider != null) {
      sl.registerSingleton<ExportOwnerProvider>(exportOwnerProvider);
    } else {
      sl.registerLazySingleton<ExportOwnerProvider>(
        () => FirebaseExportOwnerProvider(sl<FirebaseAuth>()),
      );
    }
  }

  if (!sl.isRegistered<FeedbackCsvGenerator>()) {
    sl.registerLazySingleton<FeedbackCsvGenerator>(FeedbackCsvGenerator.new);
  }

  if (!sl.isRegistered<ExportRepository>()) {
    if (exportRepository != null) {
      sl.registerSingleton<ExportRepository>(exportRepository);
    } else {
      if (!sl.isRegistered<CsvExportDataSource>()) {
        sl.registerLazySingleton<CsvExportDataSource>(
          MethodChannelCsvExportDataSource.new,
        );
      }
      sl.registerLazySingleton<ExportRepository>(
        () => ExportRepositoryImpl(sl<CsvExportDataSource>()),
      );
    }
  }

  if (!sl.isRegistered<ExportFeedbackCsv>()) {
    sl.registerLazySingleton<ExportFeedbackCsv>(
      () => ExportFeedbackCsv(
        ownerProvider: sl<ExportOwnerProvider>(),
        getFeedbackByOwner: sl<GetFeedbackByOwner>(),
        csvGenerator: sl<FeedbackCsvGenerator>(),
        exportRepository: sl<ExportRepository>(),
        biometricAuthentication: sl<BiometricAuthenticationService>(),
      ),
    );
  }

  if (!sl.isRegistered<ExportBloc>()) {
    sl.registerFactory<ExportBloc>(() => ExportBloc(sl<ExportFeedbackCsv>()));
  }

  if (!sl.isRegistered<AuthBloc>()) {
    sl.registerFactory<AuthBloc>(
      () =>
          AuthBloc(sl<WatchAuthState>(), sl<SignInWithGoogle>(), sl<SignOut>()),
    );
  }

  if (!sl.isRegistered<FeedbackDraftBloc>()) {
    sl.registerFactory<FeedbackDraftBloc>(
      () => FeedbackDraftBloc(
        sl<FeedbackDeviceInfoProvider>(),
        sl<FeedbackMediaPicker>(),
        sl<SubmitFeedback>(),
      ),
    );
  }

  if (!sl.isRegistered<ThemeModeCubit>()) {
    sl.registerFactory<ThemeModeCubit>(ThemeModeCubit.new);
  }
}
