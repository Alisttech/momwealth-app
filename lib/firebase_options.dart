// Firebase settings for project "mom-wealth".
// Android: the Android app registered in Firebase with package com.momrehoboth.momwealth.
// iOS: from GoogleService-Info.plist of the iOS app registered with bundle ID com.momrehoboth.momwealth.
// These values identify the project; they are not secrets. Access is controlled by Firestore rules and Auth.
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) return web;
    switch (defaultTargetPlatform) {
      case TargetPlatform.iOS:
        return ios;
      case TargetPlatform.android:
        return android;
      default:
        throw UnsupportedError('MOM Wealth runs on iOS, Android and the web.');
    }
  }

  // Web app "MOM Wealth Web" (installable web app at app.momrehoboth.com).
  static const web = FirebaseOptions(
    apiKey: 'AIzaSyA7Ei_7B3ZfeztR925n7J15ewQY5rmlDvc',
    appId: '1:326655003698:web:93e7a49d6c26e2ba02802b',
    messagingSenderId: '326655003698',
    projectId: 'mom-wealth',
    authDomain: 'mom-wealth.firebaseapp.com',
    storageBucket: 'mom-wealth.firebasestorage.app',
    measurementId: 'G-FH7Y8WLSJV',
  );

  static const android = FirebaseOptions(
    apiKey: 'AIzaSyAfvCEOOj13J2-ugeNOBX_eg38tTldnqMY',
    appId: '1:326655003698:android:5ab763e64f6a5ec602802b',
    messagingSenderId: '326655003698',
    projectId: 'mom-wealth',
    storageBucket: 'mom-wealth.firebasestorage.app',
  );

  // FILL FROM GoogleService-Info.plist: API_KEY and GOOGLE_APP_ID.
  static const ios = FirebaseOptions(
    apiKey: 'IOS_API_KEY',
    appId: 'IOS_GOOGLE_APP_ID',
    messagingSenderId: '326655003698',
    projectId: 'mom-wealth',
    storageBucket: 'mom-wealth.firebasestorage.app',
    iosBundleId: 'com.momrehoboth.momwealth',
  );
}
