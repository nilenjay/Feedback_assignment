import 'package:feedback_flow/features/feedback/domain/entities/feedback_draft.dart';
import 'package:flutter/foundation.dart';

@immutable
class FeedbackDraftErrors {
  const FeedbackDraftErrors({
    this.name,
    this.email,
    this.contact,
    this.description,
  });

  static const FeedbackDraftErrors empty = FeedbackDraftErrors();

  final String? name;
  final String? email;
  final String? contact;
  final String? description;

  bool get hasErrors =>
      name != null || email != null || contact != null || description != null;

  FeedbackDraftErrors copyWith({
    String? name,
    String? email,
    String? contact,
    String? description,
    bool clearName = false,
    bool clearEmail = false,
    bool clearContact = false,
    bool clearDescription = false,
  }) {
    return FeedbackDraftErrors(
      name: clearName ? null : name ?? this.name,
      email: clearEmail ? null : email ?? this.email,
      contact: clearContact ? null : contact ?? this.contact,
      description: clearDescription ? null : description ?? this.description,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is FeedbackDraftErrors &&
        other.name == name &&
        other.email == email &&
        other.contact == contact &&
        other.description == description;
  }

  @override
  int get hashCode => Object.hash(name, email, contact, description);
}

abstract final class FeedbackDraftValidator {
  static const int minDescriptionLength = 10;
  static const int maxDescriptionLength = 1000;

  static final RegExp _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  static final RegExp _contactCharacters = RegExp(r'^\+?[0-9 ().-]+$');

  static FeedbackDraftErrors validateUserDetails(FeedbackDraft draft) {
    return FeedbackDraftErrors(
      name: _validateName(draft.userName),
      email: _validateEmail(draft.userEmail),
      contact: _validateContact(draft.contactNumber),
    );
  }

  static FeedbackDraftErrors validateDescription(FeedbackDraft draft) {
    return FeedbackDraftErrors(
      description: _validateDescription(draft.description),
    );
  }

  static FeedbackDraftErrors validateAll(FeedbackDraft draft) {
    final FeedbackDraftErrors userErrors = validateUserDetails(draft);
    final String? descriptionError = _validateDescription(draft.description);
    return FeedbackDraftErrors(
      name: userErrors.name,
      email: userErrors.email,
      contact: userErrors.contact,
      description: descriptionError,
    );
  }

  static String? _validateName(String value) {
    if (value.trim().isEmpty) {
      return 'Enter your full name.';
    }
    return null;
  }

  static String? _validateEmail(String value) {
    final String email = value.trim();
    if (email.isEmpty) {
      return 'Enter your email address.';
    }
    if (!_emailPattern.hasMatch(email)) {
      return 'Enter a valid email address.';
    }
    return null;
  }

  static String? _validateContact(String value) {
    final String contact = value.trim();
    if (contact.isEmpty) {
      return null;
    }
    if (!_contactCharacters.hasMatch(contact)) {
      return 'Use digits, spaces, +, -, or parentheses.';
    }

    final String digits = contact.replaceAll(RegExp(r'\D'), '');
    if (digits.length < 7 || digits.length > 15) {
      return 'Enter a contact number with 7 to 15 digits.';
    }
    return null;
  }

  static String? _validateDescription(String value) {
    final String description = value.trim();
    if (description.isEmpty) {
      return 'Tell us what happened.';
    }
    if (description.length < minDescriptionLength) {
      return 'Add at least $minDescriptionLength characters.';
    }
    if (description.length > maxDescriptionLength) {
      return 'Keep the description under $maxDescriptionLength characters.';
    }
    return null;
  }
}
