import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show TargetPlatform, defaultTargetPlatform, kIsWeb;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      throw UnsupportedError(
        'DefaultFirebaseOptions have not been configured for web. Run flutterfire configure to generate them.',
      );
    }

    switch (defaultTargetPlatform) {
      case TargetPlatform.iOS:
        return ios;
      case TargetPlatform.android:
      case TargetPlatform.macOS:
      case TargetPlatform.windows:
      case TargetPlatform.linux:
      case TargetPlatform.fuchsia:
        throw UnsupportedError(
          'DefaultFirebaseOptions are only configured for iOS in this workspace. Run flutterfire configure to add other platforms.',
        );
    }
  }

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyBE_qnoq8fUkAccIDdc8gE66XYgAainsDw',
    appId: '1:919392784726:ios:50e7149e0bc7800985c6f7',
    messagingSenderId: '919392784726',
    projectId: 'recyclerush-735e3',
    storageBucket: 'recyclerush-735e3.firebasestorage.app',
    androidClientId: '919392784726-13sbhfhkd9cdrffieiaiflkj3e50vl3p.apps.googleusercontent.com',
    iosClientId: '919392784726-su96q0pbcigprnktrqi5jg7vt6humvqk.apps.googleusercontent.com',
    iosBundleId: 'com.vrcoin.recycleRush',
  );
}