import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      default:
        return android;
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyCNRihhEGR9peuSHV7Oahe7599hl-w4rVU',
    appId: '1:442613306717:android:7320fa13404792b55644b4',
    messagingSenderId: '442613306717',
    projectId: 'dhyas-ai',
    storageBucket: 'dhyas-ai.firebasestorage.app',
  );
}
