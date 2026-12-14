import 'package:csv/csv.dart';
import 'package:feedback_flow/features/auth/domain/entities/authenticated_user.dart';
import 'package:feedback_flow/features/export/domain/services/feedback_csv_generator.dart';
import 'package:feedback_flow/features/feedback/domain/entities/feedback_attachment.dart';
import 'package:feedback_flow/features/feedback/domain/entities/saved_feedback.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const FeedbackCsvGenerator generator = FeedbackCsvGenerator();
  const AuthenticatedUser owner = AuthenticatedUser(
    id: 'owner-1',
    email: 'aria@example.com',
    displayName: 'Aria Stone',
  );

  test('emits the exact required headers and a UTF-8 BOM', () {
    final String csv = generator.generate(
      owner: owner,
      feedback: <SavedFeedback>[feedback()],
    );

    expect(csv.startsWith('\uFEFF'), isTrue);
    final List<List<dynamic>> rows = Csv().decode(csv.substring(1));
    expect(rows.first, FeedbackCsvGenerator.headers);
    expect(rows.first, <dynamic>[
      'Device Owner',
      'User Details',
      'Bug/Issue Description',
      'User Device Description',
      'Media Links',
    ]);
  });

  test('maps owner, submitter, description, device, and media fields', () {
    final List<List<dynamic>> rows = _rows(
      generator.generate(
        owner: owner,
        feedback: <SavedFeedback>[
          feedback(
            media: <SavedFeedbackMedia>[
              media('content://media/external/downloads/1'),
              media('content://media/external/downloads/2'),
            ],
          ),
        ],
      ),
    );

    expect(rows, hasLength(2));
    expect(rows[1][0], 'Aria Stone <aria@example.com>');
    expect(rows[1][1], 'Kai Rivera <kai@example.com> | Contact: +1 555 0100');
    expect(rows[1][2], 'The export button fails.');
    expect(rows[1][3], 'Google Pixel 8 - Android 15');
    expect(
      rows[1][4],
      'content://media/external/downloads/1;'
      'content://media/external/downloads/2',
    );
  });

  test('neutralizes a description beginning with an equals sign', () {
    final List<List<dynamic>> rows = _rows(
      generator.generate(
        owner: owner,
        feedback: <SavedFeedback>[feedback(description: '=1+1')],
      ),
    );

    expect(rows[1][2], "'=1+1");
  });

  test('neutralizes a submitter name beginning with an at sign', () {
    final List<List<dynamic>> rows = _rows(
      generator.generate(
        owner: owner,
        feedback: <SavedFeedback>[feedback(userName: '@Kai Rivera')],
      ),
    );

    expect(rows[1][1], "'@Kai Rivera <kai@example.com> | Contact: +1 555 0100");
  });

  test('neutralizes device details beginning with a plus sign', () {
    final List<List<dynamic>> rows = _rows(
      generator.generate(
        owner: owner,
        feedback: <SavedFeedback>[feedback(deviceDescription: '+Pixel 8')],
      ),
    );

    expect(rows[1][3], "'+Pixel 8");
  });

  test('neutralizes negative-looking values', () {
    final List<List<dynamic>> rows = _rows(
      generator.generate(
        owner: owner,
        feedback: <SavedFeedback>[feedback(description: '-5 degrees')],
      ),
    );

    expect(rows[1][2], "'-5 degrees");
  });

  test('neutralizes formulas after leading whitespace', () {
    final List<List<dynamic>> rows = _rows(
      generator.generate(
        owner: owner,
        feedback: <SavedFeedback>[feedback(description: '   =SUM(A1:A2)')],
      ),
    );

    expect(rows[1][2], "'   =SUM(A1:A2)");
  });

  test('neutralizes tab and control-character prefixes', () {
    final List<List<dynamic>> rows = _rows(
      generator.generate(
        owner: owner,
        feedback: <SavedFeedback>[
          feedback(description: '\t=1+1'),
          feedback(description: '\r@SUM(A1:A2)'),
          feedback(description: '\u0000-Hello'),
        ],
      ),
    );

    expect(rows[1][2], "'\t=1+1");
    expect(rows[2][2], "'\r@SUM(A1:A2)");
    expect(rows[3][2], "'\u0000-Hello");
  });

  test('does not double-prefix already neutralized values', () {
    final List<List<dynamic>> rows = _rows(
      generator.generate(
        owner: owner,
        feedback: <SavedFeedback>[feedback(description: "'=1+1")],
      ),
    );

    expect(rows[1][2], "'=1+1");
  });

  test('leaves normal values unchanged', () {
    final List<List<dynamic>> rows = _rows(
      generator.generate(
        owner: owner,
        feedback: <SavedFeedback>[
          feedback(
            media: <SavedFeedbackMedia>[
              media('content://media/external/downloads/7'),
            ],
          ),
        ],
      ),
    );

    expect(rows[1][0], 'Aria Stone <aria@example.com>');
    expect(rows[1][1], 'Kai Rivera <kai@example.com> | Contact: +1 555 0100');
    expect(rows[1][2], 'The export button fails.');
    expect(rows[1][3], 'Google Pixel 8 - Android 15');
    expect(rows[1][4], 'content://media/external/downloads/7');
  });

  test('keeps empty optional contact and device fields empty', () {
    final List<List<dynamic>> rows = _rows(
      generator.generate(
        owner: owner,
        feedback: <SavedFeedback>[
          feedback(contactNumber: null, deviceDescription: null),
        ],
      ),
    );

    expect(rows[1][1], 'Kai Rivera <kai@example.com>');
    expect(rows[1][1].toString(), isNot(contains('Contact:')));
    expect(rows[1][3], '');
  });

  test('escapes commas, quotes, and multiline descriptions', () {
    const String description =
        'He said "it broke", then reported:\nLine one\nLine two';
    final List<List<dynamic>> rows = _rows(
      generator.generate(
        owner: owner,
        feedback: <SavedFeedback>[feedback(description: description)],
      ),
    );

    expect(rows[1][2], description);
  });

  test('preserves unicode content', () {
    const String description = 'Café ☕ could not be saved — 日本語';
    final List<List<dynamic>> rows = _rows(
      generator.generate(
        owner: owner,
        feedback: <SavedFeedback>[feedback(description: description)],
      ),
    );

    expect(rows[1][2], description);
  });

  test('excludes temporary picker paths from media links', () {
    final List<List<dynamic>> rows = _rows(
      generator.generate(
        owner: owner,
        feedback: <SavedFeedback>[
          feedback(
            media: <SavedFeedbackMedia>[
              media('/tmp/screenshot.png'),
              media('content://media/external/downloads/5'),
            ],
          ),
        ],
      ),
    );

    expect(rows[1][4], 'content://media/external/downloads/5');
  });
}

List<List<dynamic>> _rows(String csv) {
  return Csv().decode(csv.substring(1));
}

SavedFeedback feedback({
  String userName = 'Kai Rivera',
  String description = 'The export button fails.',
  String? contactNumber = '+1 555 0100',
  String? deviceDescription = 'Google Pixel 8 - Android 15',
  List<SavedFeedbackMedia> media = const <SavedFeedbackMedia>[],
}) {
  return SavedFeedback(
    id: 'feedback-1',
    ownerUid: 'owner-1',
    userName: userName,
    userEmail: 'kai@example.com',
    contactNumber: contactNumber,
    description: description,
    deviceDescription: deviceDescription,
    createdAt: DateTime.utc(2026, 12, 14, 10, 30),
    media: media,
  );
}

SavedFeedbackMedia media(String uri) {
  return SavedFeedbackMedia(
    id: 'media:$uri',
    feedbackId: 'feedback-1',
    fileName: 'attachment.png',
    type: FeedbackAttachmentType.image,
    storageUri: uri,
    createdAt: DateTime.utc(2026, 12, 14, 10, 31),
  );
}
