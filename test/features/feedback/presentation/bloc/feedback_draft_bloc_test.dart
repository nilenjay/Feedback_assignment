import 'dart:async';

import 'package:feedback_flow/core/errors/app_failure.dart';
import 'package:feedback_flow/features/auth/domain/entities/authenticated_user.dart';
import 'package:feedback_flow/features/feedback/domain/entities/feedback_attachment.dart';
import 'package:feedback_flow/features/feedback/domain/entities/feedback_draft.dart';
import 'package:feedback_flow/features/feedback/domain/entities/feedback_owner.dart';
import 'package:feedback_flow/features/feedback/domain/entities/saved_feedback.dart';
import 'package:feedback_flow/features/feedback/domain/usecases/submit_feedback.dart';
import 'package:feedback_flow/features/feedback/presentation/bloc/feedback_draft_bloc.dart';
import 'package:feedback_flow/features/feedback/presentation/bloc/feedback_draft_event.dart';
import 'package:feedback_flow/features/feedback/presentation/bloc/feedback_draft_state.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../support/fake_feedback_services.dart';

const AuthenticatedUser submissionOwner = AuthenticatedUser(
  id: 'owner-uid-1',
  email: 'owner@example.com',
  displayName: 'Owner One',
);

void main() {
  final DateTime fixedTime = DateTime(2026, 3, 4, 10, 30);

  late FakeFeedbackMediaPicker mediaPicker;
  late FakeFeedbackDeviceInfoProvider deviceInfoProvider;
  late FakeFeedbackRepository feedbackRepository;
  late FakeMediaStorageService mediaStorage;
  late SubmitFeedback submitFeedback;
  late FeedbackDraftBloc bloc;

  setUp(() {
    mediaPicker = FakeFeedbackMediaPicker();
    deviceInfoProvider = FakeFeedbackDeviceInfoProvider();
    feedbackRepository = FakeFeedbackRepository();
    mediaStorage = FakeMediaStorageService();
    int idCounter = 0;
    submitFeedback = SubmitFeedback(
      repository: feedbackRepository,
      mediaStorage: mediaStorage,
      clock: () => fixedTime,
      idGenerator: () {
        idCounter++;
        return 'id-$idCounter';
      },
    );
    bloc = FeedbackDraftBloc(
      deviceInfoProvider,
      mediaPicker,
      submitFeedback,
      clock: () => fixedTime,
    );
  });

  tearDown(() => bloc.close());

  Future<FeedbackDraftState> dispatch(
    FeedbackDraftEvent event,
    bool Function(FeedbackDraftState state) predicate,
  ) {
    final Future<FeedbackDraftState> state = bloc.stream.firstWhere(predicate);
    bloc.add(event);
    return state;
  }

  group('FeedbackDraftBloc initialization', () {
    test('starts with an empty draft and a creation timestamp', () {
      final FeedbackDraft draft = bloc.state.draft;

      expect(draft.userName, isEmpty);
      expect(draft.userEmail, isEmpty);
      expect(draft.contactNumber, isEmpty);
      expect(draft.description, isEmpty);
      expect(draft.attachments, isEmpty);
      expect(draft.deviceDescription, isNull);
      expect(draft.ownerUid, isNull);
      expect(draft.createdAt, fixedTime);
      expect(bloc.state.status, FeedbackDraftStatus.initial);
    });

    test('loads device information on start', () async {
      final Future<FeedbackDraftState> state = bloc.stream.firstWhere(
        (FeedbackDraftState value) =>
            value.status == FeedbackDraftStatus.deviceInfoLoaded,
      );
      bloc.add(const FeedbackDraftStarted());

      final FeedbackDraftState result = await state;

      expect(result.draft.deviceDescription, sampleDeviceDescription);
      expect(deviceInfoProvider.loadCalls, 1);
    });

    test('keeps working when device information fails', () async {
      deviceInfoProvider.error = StateError('unsupported device');
      final Future<FeedbackDraftState> state = bloc.stream.firstWhere(
        (FeedbackDraftState value) =>
            value.message ==
            'Device details could not be loaded. You can still continue.',
      );
      bloc.add(const FeedbackDraftStarted());

      final FeedbackDraftState result = await state;

      expect(result.draft.deviceDescription, isNull);
      expect(result.messageIsError, isFalse);
    });

    test(
      'does not replace a newer workflow status when device info arrives',
      () async {
        final Completer<String> deviceInfo = Completer<String>();
        deviceInfoProvider.onLoad = () => deviceInfo.future;

        final Future<FeedbackDraftState> loading = bloc.stream.firstWhere(
          (FeedbackDraftState value) =>
              value.status == FeedbackDraftStatus.deviceInfoLoading,
        );
        bloc.add(const FeedbackDraftStarted());
        await loading;

        final Future<FeedbackDraftState> updated = bloc.stream.firstWhere(
          (FeedbackDraftState value) => value.draft.userName == 'Aria Stone',
        );
        bloc.add(const FeedbackUserNameChanged('Aria Stone'));
        await updated;

        final Future<FeedbackDraftState> loaded = bloc.stream.firstWhere(
          (FeedbackDraftState value) => value.draft.deviceDescription != null,
        );
        deviceInfo.complete(sampleDeviceDescription);
        final FeedbackDraftState result = await loaded;

        expect(result.status, FeedbackDraftStatus.updated);
        expect(result.draft.userName, 'Aria Stone');
        expect(result.draft.deviceDescription, sampleDeviceDescription);
      },
    );
  });

  group('FeedbackDraftBloc text updates', () {
    test('updates user details and preserves values', () async {
      await dispatch(
        const FeedbackUserNameChanged('Aria Stone'),
        (FeedbackDraftState state) => state.draft.userName == 'Aria Stone',
      );
      final FeedbackDraftState state = await dispatch(
        const FeedbackUserEmailChanged('aria@example.com'),
        (FeedbackDraftState value) =>
            value.draft.userEmail == 'aria@example.com',
      );

      expect(state.draft.userName, 'Aria Stone');
      expect(state.draft.userEmail, 'aria@example.com');

      final FeedbackDraftState contactState = await dispatch(
        const FeedbackContactChanged('+1 555 123 4567'),
        (FeedbackDraftState value) =>
            value.draft.contactNumber == '+1 555 123 4567',
      );

      expect(contactState.draft.userName, 'Aria Stone');
      expect(contactState.draft.userEmail, 'aria@example.com');
    });

    test('updates the description and clears its validation error', () async {
      await dispatch(
        const FeedbackDescriptionValidationRequested(),
        (FeedbackDraftState state) =>
            state.status == FeedbackDraftStatus.validationFailure,
      );

      expect(bloc.state.errors.description, 'Tell us what happened.');

      final FeedbackDraftState state = await dispatch(
        const FeedbackDescriptionChanged('The export button crashed the app.'),
        (FeedbackDraftState value) =>
            value.draft.description == 'The export button crashed the app.',
      );

      expect(state.errors.description, isNull);
      expect(state.validatedStep, isNull);
    });
  });

  group('FeedbackDraftBloc validation', () {
    test('rejects empty and malformed user details', () async {
      final FeedbackDraftState state = await dispatch(
        const FeedbackUserDetailsValidationRequested(),
        (FeedbackDraftState value) =>
            value.status == FeedbackDraftStatus.validationFailure,
      );

      expect(state.errors.name, 'Enter your full name.');
      expect(state.errors.email, 'Enter your email address.');
      expect(state.validatedStep, isNull);

      await dispatch(
        const FeedbackUserEmailChanged('not-an-email'),
        (FeedbackDraftState value) => value.draft.userEmail == 'not-an-email',
      );
      final FeedbackDraftState malformed = await dispatch(
        const FeedbackUserDetailsValidationRequested(),
        (FeedbackDraftState value) =>
            value.errors.email == 'Enter a valid email address.',
      );

      expect(malformed.errors.email, 'Enter a valid email address.');
    });

    test('accepts valid user details and normalizes whitespace', () async {
      bloc
        ..add(const FeedbackUserNameChanged('  Aria Stone  '))
        ..add(const FeedbackUserEmailChanged(' aria@example.com '))
        ..add(const FeedbackContactChanged(' +1 555 123 4567 '));

      final Future<FeedbackDraftState> state = bloc.stream.firstWhere(
        (FeedbackDraftState value) =>
            value.validatedStep == FeedbackStep.userDetails,
      );
      bloc.add(const FeedbackUserDetailsValidationRequested());

      final FeedbackDraftState result = await state;

      expect(result.status, FeedbackDraftStatus.updated);
      expect(result.draft.userName, 'Aria Stone');
      expect(result.draft.userEmail, 'aria@example.com');
      expect(result.draft.contactNumber, '+1 555 123 4567');
      expect(result.errors.hasErrors, isFalse);
    });

    test('allows an empty optional contact number', () async {
      bloc
        ..add(const FeedbackUserNameChanged('Aria Stone'))
        ..add(const FeedbackUserEmailChanged('aria@example.com'));

      final Future<FeedbackDraftState> state = bloc.stream.firstWhere(
        (FeedbackDraftState value) =>
            value.validatedStep == FeedbackStep.userDetails,
      );
      bloc.add(const FeedbackUserDetailsValidationRequested());

      expect((await state).errors.contact, isNull);
    });

    test('rejects contact numbers with an invalid shape', () async {
      bloc
        ..add(const FeedbackUserNameChanged('Aria Stone'))
        ..add(const FeedbackUserEmailChanged('aria@example.com'))
        ..add(const FeedbackContactChanged('call me maybe'));

      final FeedbackDraftState state = await dispatch(
        const FeedbackUserDetailsValidationRequested(),
        (FeedbackDraftState value) => value.errors.contact != null,
      );

      expect(state.errors.contact, 'Use digits, spaces, +, -, or parentheses.');
    });

    test('requires a useful issue description', () async {
      final FeedbackDraftState empty = await dispatch(
        const FeedbackDescriptionValidationRequested(),
        (FeedbackDraftState value) =>
            value.status == FeedbackDraftStatus.validationFailure,
      );
      expect(empty.errors.description, 'Tell us what happened.');

      await dispatch(
        const FeedbackDescriptionChanged('Too short'),
        (FeedbackDraftState value) => value.draft.description == 'Too short',
      );
      final FeedbackDraftState short = await dispatch(
        const FeedbackDescriptionValidationRequested(),
        (FeedbackDraftState value) => value.errors.description != null,
      );

      expect(short.errors.description, 'Add at least 10 characters.');
    });
  });

  group('FeedbackDraftBloc attachments', () {
    test('adds and removes an attachment', () async {
      final FeedbackDraftState added = await dispatch(
        const FeedbackAttachmentAdded(sampleImageAttachment),
        (FeedbackDraftState value) => value.draft.attachments.length == 1,
      );

      expect(added.draft.attachments.single, sampleImageAttachment);
      expect(added.status, FeedbackDraftStatus.updated);

      final FeedbackDraftState removed = await dispatch(
        FeedbackAttachmentRemoved(sampleImageAttachment.id),
        (FeedbackDraftState value) => value.draft.attachments.isEmpty,
      );

      expect(removed.draft.attachments, isEmpty);
    });

    test('prevents duplicate attachments', () async {
      await dispatch(
        const FeedbackAttachmentAdded(sampleImageAttachment),
        (FeedbackDraftState value) => value.draft.attachments.length == 1,
      );

      final FeedbackDraftState duplicate = await dispatch(
        const FeedbackAttachmentAdded(sampleImageAttachment),
        (FeedbackDraftState value) =>
            value.message == 'Those files are already attached.',
      );

      expect(duplicate.draft.attachments.length, 1);
      expect(duplicate.messageIsError, isTrue);
    });

    test('enforces the maximum attachment count', () async {
      for (int index = 0; index < FeedbackDraft.maxAttachments; index++) {
        final FeedbackAttachment attachment = FeedbackAttachment(
          id: 'image:$index',
          path: '/tmp/$index.png',
          name: '$index.png',
          type: FeedbackAttachmentType.image,
        );
        await dispatch(
          FeedbackAttachmentAdded(attachment),
          (FeedbackDraftState value) =>
              value.draft.attachments.length == index + 1,
        );
      }

      final FeedbackDraftState overflow = await dispatch(
        const FeedbackAttachmentAdded(sampleVideoAttachment),
        (FeedbackDraftState value) =>
            value.message == 'You can attach up to 5 files.',
      );

      expect(overflow.draft.attachments.length, FeedbackDraft.maxAttachments);
      expect(overflow.messageIsError, isTrue);
    });

    test('uses the picker and passes the remaining attachment limit', () async {
      final FeedbackDraftState picked = await dispatch(
        const FeedbackImagesPickRequested(),
        (FeedbackDraftState value) => value.draft.attachments.length == 2,
      );

      expect(mediaPicker.imagePickCalls, 1);
      expect(mediaPicker.lastImageLimit, FeedbackDraft.maxAttachments);
      expect(picked.status, FeedbackDraftStatus.updated);
    });

    test('handles picker cancellation without adding media', () async {
      mediaPicker.onPickImages = (int limit) async =>
          const <FeedbackAttachment>[];

      final FeedbackDraftState state = await dispatch(
        const FeedbackImagesPickRequested(),
        (FeedbackDraftState value) =>
            value.status == FeedbackDraftStatus.pickingMedia,
      );

      expect(state.draft.attachments, isEmpty);

      await Future<void>.delayed(Duration.zero);

      expect(bloc.state.draft.attachments, isEmpty);
      expect(bloc.state.message, isNull);
      expect(bloc.state.status, FeedbackDraftStatus.updated);
    });

    test('maps picker failures to a friendly message', () async {
      mediaPicker.onPickVideo = () async {
        throw const MediaFailure('Photo access was denied.');
      };

      final FeedbackDraftState state = await dispatch(
        const FeedbackVideoPickRequested(),
        (FeedbackDraftState value) =>
            value.message == 'Photo access was denied.',
      );

      expect(state.messageIsError, isTrue);
      expect(state.draft.attachments, isEmpty);
    });
  });

  group('FeedbackDraftBloc submission', () {
    Future<void> fillValidDraft() async {
      bloc
        ..add(const FeedbackUserNameChanged('Aria Stone'))
        ..add(const FeedbackUserEmailChanged('aria@example.com'))
        ..add(const FeedbackDescriptionChanged('The export button crashed.'));
      await Future<void>.delayed(Duration.zero);
    }

    test('saves with the authenticated owner and emits success', () async {
      await fillValidDraft();

      final Future<FeedbackDraftState> state = bloc.stream.firstWhere(
        (FeedbackDraftState value) =>
            value.status == FeedbackDraftStatus.submissionSuccess,
      );
      bloc.add(const FeedbackSubmissionRequested(submissionOwner));

      final FeedbackDraftState result = await state;

      expect(result.draft.userName, 'Aria Stone');
      expect(result.draft.userEmail, 'aria@example.com');
      expect(result.draft.ownerUid, submissionOwner.id);
      expect(result.draft.createdAt, fixedTime);
      expect(result.errors.hasErrors, isFalse);
      expect(result.savedFeedback, isNotNull);
      expect(result.savedFeedback!.ownerUid, submissionOwner.id);
      expect(result.savedFeedback!.createdAt, fixedTime.toUtc());
      expect(result.savedFeedback!.media, isEmpty);
      expect(feedbackRepository.saveCalls, 1);
      expect(feedbackRepository.savedOwners.single.displayName, 'Owner One');
      expect(result.message, contains('saved on this device'));
    });

    test('rejects a submission without a valid authenticated owner', () async {
      await fillValidDraft();

      final Future<FeedbackDraftState> state = bloc.stream.firstWhere(
        (FeedbackDraftState value) =>
            value.status == FeedbackDraftStatus.submissionFailure,
      );
      bloc.add(
        const FeedbackSubmissionRequested(
          AuthenticatedUser(id: '  ', email: 'aria@example.com'),
        ),
      );

      final FeedbackDraftState result = await state;

      expect(result.draft.ownerUid, isNull);
      expect(result.savedFeedback, isNull);
      expect(result.messageIsError, isTrue);
      expect(feedbackRepository.saveCalls, 0);
    });

    test('blocks submission when required details are missing', () async {
      final Future<FeedbackDraftState> state = bloc.stream.firstWhere(
        (FeedbackDraftState value) =>
            value.status == FeedbackDraftStatus.validationFailure,
      );
      bloc.add(const FeedbackSubmissionRequested(submissionOwner));

      final FeedbackDraftState result = await state;

      expect(result.draft.ownerUid, isNull);
      expect(result.errors.description, 'Tell us what happened.');
      expect(result.message, contains('Review the highlighted details'));
      expect(feedbackRepository.saveCalls, 0);
    });

    test('keeps the draft and exposes retry after a save failure', () async {
      await fillValidDraft();
      feedbackRepository.saveError = StateError('database full');

      final Future<FeedbackDraftState> state = bloc.stream.firstWhere(
        (FeedbackDraftState value) =>
            value.status == FeedbackDraftStatus.submissionFailure,
      );
      bloc.add(const FeedbackSubmissionRequested(submissionOwner));

      final FeedbackDraftState result = await state;

      expect(result.draft.description, 'The export button crashed.');
      expect(result.savedFeedback, isNull);
      expect(result.messageIsError, isTrue);
      expect(result.message, contains('could not be saved'));
      expect(feedbackRepository.saveCalls, 1);
    });

    test('ignores repeated submission requests while saving', () async {
      await fillValidDraft();
      final Completer<SavedFeedback> saveCompleter = Completer<SavedFeedback>();
      late SavedFeedback pendingFeedback;
      feedbackRepository.onSave =
          (FeedbackOwner owner, SavedFeedback feedback) {
            pendingFeedback = feedback;
            return saveCompleter.future;
          };

      final Future<FeedbackDraftState> saving = bloc.stream.firstWhere(
        (FeedbackDraftState value) => value.isSubmitting,
      );
      bloc.add(const FeedbackSubmissionRequested(submissionOwner));
      await saving;

      bloc.add(const FeedbackSubmissionRequested(submissionOwner));
      await Future<void>.delayed(Duration.zero);

      expect(feedbackRepository.saveCalls, 1);

      final Future<FeedbackDraftState> saved = bloc.stream.firstWhere(
        (FeedbackDraftState value) => value.isSubmissionSuccess,
      );
      saveCompleter.complete(pendingFeedback);
      await saved;

      expect(feedbackRepository.saveCalls, 1);
    });
  });

  group('FeedbackDraftBloc reset', () {
    test('clears every draft field and refreshes the timestamp', () async {
      int tick = 0;
      final FeedbackDraftBloc resettable = FeedbackDraftBloc(
        deviceInfoProvider,
        mediaPicker,
        submitFeedback,
        clock: () => fixedTime.add(Duration(minutes: tick++)),
      );
      addTearDown(resettable.close);

      resettable
        ..add(const FeedbackUserNameChanged('Aria Stone'))
        ..add(const FeedbackUserEmailChanged('aria@example.com'))
        ..add(const FeedbackDescriptionChanged('The export button crashed.'))
        ..add(const FeedbackAttachmentAdded(sampleImageAttachment));
      await Future<void>.delayed(Duration.zero);

      final Future<FeedbackDraftState> state = resettable.stream.firstWhere(
        (FeedbackDraftState value) =>
            value.draft.userName.isEmpty && value.draft.attachments.isEmpty,
      );
      resettable.add(const FeedbackDraftReset());

      final FeedbackDraftState result = await state;

      expect(result.draft.userEmail, isEmpty);
      expect(result.draft.description, isEmpty);
      expect(result.draft.createdAt, fixedTime.add(const Duration(minutes: 1)));
      expect(result.status, FeedbackDraftStatus.initial);
    });
  });
}
