import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

/// A write that Firestore accepted locally but could not confirm with the
/// server in time, usually because the device is offline. Firestore keeps the
/// write queued and delivers it once the connection returns.
class InquiryPendingException implements Exception {
  const InquiryPendingException(this.docId);

  /// The inquiry document the queued write belongs to.
  final String docId;
}

/// Sends space inquiries to the website's owner portal through Firestore.
///
/// The app creates a pending inquiry, and can withdraw it at any time. The
/// website imports new inquiries into MySQL for the space owner, and also
/// imports withdrawals (documents with `withdrawn == true` and
/// `withdrawalImported == false`) so an unsent inquiry disappears from the
/// owner portal even after it was delivered.
class InquiryService {
  const InquiryService._();

  /// How long to wait for Firestore to confirm a write before telling the
  /// user it is queued. Without this the button spins forever offline.
  static const writeTimeout = Duration(seconds: 12);

  static final _collection = FirebaseFirestore.instance.collection('inquiries');

  static String describeWriteError(
    FirebaseException error, {
    required String action,
  }) {
    return switch (error.code) {
      'permission-denied' =>
        'Firebase rejected the request to $action. Check that the prototype Firestore rules are deployed to the configured Firebase project.',
      'unavailable' || 'deadline-exceeded' =>
        'Could not reach Firebase to $action. Check your connection and try again.',
      'failed-precondition' =>
        'Firestore is not ready to $action. Check the Firebase Firestore setup.',
      _ => 'Could not $action (Firebase error ${error.code}).',
    };
  }

  /// Returns the new inquiry's Firestore document ID.
  /// [lotId] is the website listing ID (the listing's `id` in the snapshot).
  static Future<String> send({
    required int lotId,
    required String name,
    required String email,
    required String phone,
    required String message,
  }) async {
    final doc = _collection.doc();
    final write = doc.set({
      'lotId': lotId,
      'name': name.trim(),
      'email': email.trim(),
      if (phone.trim().isNotEmpty) 'phone': phone.trim(),
      'message': message.trim(),
      'imported': false,
      'withdrawn': false,
      'createdAt': FieldValue.serverTimestamp(),
    });
    try {
      await write.timeout(writeTimeout);
    } on TimeoutException {
      throw InquiryPendingException(doc.id);
    }
    return doc.id;
  }

  /// Withdraws (unsends) an inquiry, whether or not the website has imported
  /// it yet. The website removes it from the owner's portal on its next pull.
  static Future<void> withdraw(String docId) async {
    final write = _collection.doc(docId).update({
      'withdrawn': true,
      'withdrawnAt': FieldValue.serverTimestamp(),
      'withdrawalImported': false,
    });
    try {
      await write.timeout(writeTimeout);
    } on TimeoutException {
      throw InquiryPendingException(docId);
    }
  }

  /// Sends a follow-up chat message for an inquiry. Returns the message's
  /// Firestore document ID, which also identifies it in the thread once the
  /// website has delivered it.
  static Future<String> sendMessage({
    required String inquiryDocId,
    required String body,
  }) async {
    final doc = FirebaseFirestore.instance.collection('inquiryMessages').doc();
    await doc.set({
      'inquiryId': inquiryDocId,
      'body': body.trim(),
      'imported': false,
      'createdAt': FieldValue.serverTimestamp(),
    });
    return doc.id;
  }

  /// Live conversation for an inquiry, as published by the website. Emits
  /// null until the website has imported the inquiry.
  static Stream<InquiryThread?> watchThread(String inquiryDocId) {
    return FirebaseFirestore.instance
        .collection('threads')
        .doc(inquiryDocId)
        .snapshots()
        .map((snapshot) {
          final data = snapshot.data();
          if (data == null) return null;
          final raw = data['messages'];
          final messages = <ChatMessage>[
            if (raw is List)
              for (final item in raw)
                if (item is Map)
                  ChatMessage(
                    id: '${item['id']}',
                    fromOwner: item['sender'] == 'owner',
                    body: '${item['body']}',
                    sentAt: DateTime.tryParse('${item['sentAt']}')?.toLocal(),
                  ),
          ];
          return InquiryThread(
            closed: data['status'] == 'Closed',
            messages: messages,
          );
        });
  }
}

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.fromOwner,
    required this.body,
    this.sentAt,
  });

  final String id;
  final bool fromOwner;
  final String body;
  final DateTime? sentAt;
}

class InquiryThread {
  const InquiryThread({required this.closed, required this.messages});

  final bool closed;
  final List<ChatMessage> messages;
}
