import 'package:firebase_core/firebase_core.dart';

abstract final class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    throw StateError(
      'Firebase is not configured. Run "flutterfire configure --project=terragenph" '
      'to generate this file.',
    );
  }
}
