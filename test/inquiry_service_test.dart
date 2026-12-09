import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:terragen_ph/inquiry_service.dart';

void main() {
  test('permission errors point to Firestore rules deployment', () {
    final error = FirebaseException(
      plugin: 'cloud_firestore',
      code: 'permission-denied',
    );

    expect(
      InquiryService.describeWriteError(error, action: 'send the inquiry'),
      contains('Firestore rules are deployed'),
    );
  });

  test('connectivity errors ask the user to retry the Firebase request', () {
    final error = FirebaseException(
      plugin: 'cloud_firestore',
      code: 'unavailable',
    );

    expect(
      InquiryService.describeWriteError(error, action: 'send the inquiry'),
      contains('Check your connection and try again'),
    );
  });

  test('unknown Firebase errors retain their code', () {
    final error = FirebaseException(
      plugin: 'cloud_firestore',
      code: 'unknown-error',
    );

    expect(
      InquiryService.describeWriteError(error, action: 'send the inquiry'),
      contains('Firebase error unknown-error'),
    );
  });
}
