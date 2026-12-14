import 'package:flutter/foundation.dart';

@immutable
class FeedbackOwner {
  const FeedbackOwner({
    required this.uid,
    required this.email,
    required this.displayName,
    required this.lastSeenAt,
  });

  final String uid;
  final String email;
  final String displayName;
  final DateTime lastSeenAt;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is FeedbackOwner &&
        other.uid == uid &&
        other.email == email &&
        other.displayName == displayName &&
        other.lastSeenAt == lastSeenAt;
  }

  @override
  int get hashCode => Object.hash(uid, email, displayName, lastSeenAt);
}
