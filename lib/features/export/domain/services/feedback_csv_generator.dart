import 'package:csv/csv.dart';
import 'package:feedback_flow/features/auth/domain/entities/authenticated_user.dart';
import 'package:feedback_flow/features/feedback/domain/entities/saved_feedback.dart';

class FeedbackCsvGenerator {
  const FeedbackCsvGenerator();

  static const List<String> headers = <String>[
    'Device Owner',
    'User Details',
    'Bug/Issue Description',
    'User Device Description',
    'Media Links',
  ];

  static const String _neutralizedPrefix = "'";
  static const Set<String> _dangerousCharacters = <String>{'=', '+', '-', '@'};

  String generate({
    required AuthenticatedUser owner,
    required List<SavedFeedback> feedback,
  }) {
    final List<List<String>> rows = <List<String>>[
      headers,
      for (final SavedFeedback item in feedback)
        <String>[
          _protectSpreadsheetCell(_deviceOwner(owner)),
          _protectSpreadsheetCell(_userDetails(item)),
          _protectSpreadsheetCell(item.description),
          _protectSpreadsheetCell(item.deviceDescription?.trim() ?? ''),
          _protectSpreadsheetCell(_mediaLinks(item)),
        ],
    ];

    return Csv(addBom: true).encode(rows);
  }

  String _protectSpreadsheetCell(String value) {
    if (value.isEmpty || value.startsWith(_neutralizedPrefix)) {
      return value;
    }

    bool hasDangerousControlPrefix = false;
    int firstContentIndex = 0;
    while (firstContentIndex < value.length) {
      final int codeUnit = value.codeUnitAt(firstContentIndex);
      if (!_isLeadingWhitespaceOrControl(codeUnit)) {
        break;
      }
      if (codeUnit == 0x09 || codeUnit == 0x0D) {
        hasDangerousControlPrefix = true;
      }
      firstContentIndex++;
    }

    final bool hasDangerousCharacter =
        firstContentIndex < value.length &&
        _dangerousCharacters.contains(value[firstContentIndex]);
    if (hasDangerousControlPrefix || hasDangerousCharacter) {
      return '$_neutralizedPrefix$value';
    }
    return value;
  }

  bool _isLeadingWhitespaceOrControl(int codeUnit) {
    if (codeUnit <= 0x20 ||
        codeUnit == 0x7F ||
        (codeUnit >= 0x80 && codeUnit <= 0x9F)) {
      return true;
    }
    return String.fromCharCode(codeUnit).trim().isEmpty;
  }

  String _deviceOwner(AuthenticatedUser owner) {
    final String email = owner.email.trim();
    final String name = owner.displayName?.trim() ?? '';
    return name.isEmpty ? email : '$name <$email>';
  }

  String _userDetails(SavedFeedback feedback) {
    final String email = feedback.userEmail.trim();
    final String name = feedback.userName.trim();
    final String identity = name.isEmpty ? email : '$name <$email>';
    final String contact = feedback.contactNumber?.trim() ?? '';
    return contact.isEmpty ? identity : '$identity | Contact: $contact';
  }

  String _mediaLinks(SavedFeedback feedback) {
    return feedback.media
        .map((SavedFeedbackMedia media) => media.storageUri.trim())
        .where(_isPermanent)
        .join(';');
  }

  bool _isPermanent(String uri) {
    return uri.startsWith('content://') || uri.startsWith('file://');
  }
}
