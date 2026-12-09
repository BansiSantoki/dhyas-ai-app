import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import '../models/app_models.dart';

class FirebaseService {
  bool get isReady => Firebase.apps.isNotEmpty;

  FirebaseAuth get _auth => FirebaseAuth.instance;
  FirebaseFirestore get _firestore => FirebaseFirestore.instance;

  Future<void> sendOtp({
    required String mobileNo,
    int? resendToken,
    required void Function(PhoneAuthCredential credential) onAutoVerified,
    required void Function(String verificationId, int? forceResendingToken)
        onCodeSent,
    required void Function(String message) onFailed,
    required void Function(String verificationId) onTimeout,
  }) async {
    if (!isReady) {
      onFailed('Firebase is not initialized.');
      return;
    }

    try {
      await _auth.verifyPhoneNumber(
        phoneNumber: '+91$mobileNo',
        timeout: const Duration(seconds: 60),
        forceResendingToken: resendToken,
        verificationCompleted: onAutoVerified,
        verificationFailed: (FirebaseAuthException e) {
          onFailed(_friendlyAuthError(e));
        },
        codeSent: (String verificationId, int? token) {
          onCodeSent(verificationId, token);
        },
        codeAutoRetrievalTimeout: (String verificationId) {
          onTimeout(verificationId);
        },
      );
    } catch (e) {
      onFailed('Unable to send OTP: $e');
    }
  }

  Future<UserCredential> verifyOtpCode({
    required String verificationId,
    required String smsCode,
  }) async {
    final credential = PhoneAuthProvider.credential(
      verificationId: verificationId,
      smsCode: smsCode,
    );
    return _auth.signInWithCredential(credential);
  }

  Future<UserCredential> signInWithCredential(
    PhoneAuthCredential credential,
  ) {
    return _auth.signInWithCredential(credential);
  }

  Future<AppSessionData> syncUserSession(AppSessionData session) async {
    if (!isReady) return session;
    try {
      final docRef = _firestore.collection('users').doc(session.mobileNo);
      final doc = await docRef.get();
      if (doc.exists && doc.data() != null) {
        return AppSessionData.fromJson(doc.data()!, fallback: session);
      }
      await docRef.set({
        ...session.toJson(),
        'uid': _auth.currentUser?.uid,
        'updated_at': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      return session;
    } catch (_) {
      // If Firestore database is not yet created or offline, keep local/API session.
      return session;
    }
  }

  Future<List<PosterItem>?> fetchPostersFromFirestore() async {
    if (!isReady) return null;
    try {
      final snap = await _firestore.collection('posters').get();
      if (snap.docs.isEmpty) return null;
      final items = snap.docs
          .map((d) => PosterItem.fromJson(d.data()))
          .toList();
      return items.isEmpty ? null : items;
    } catch (_) {
      return null;
    }
  }

  Future<void> signOut() async {
    if (!isReady) return;
    try {
      await _auth.signOut();
    } catch (_) {}
  }

  String _friendlyAuthError(FirebaseAuthException e) {
    final msg = (e.message ?? '').toUpperCase();
    if (msg.contains('BILLING_NOT_ENABLED') ||
        e.code == 'billing-not-enabled') {
      return 'Firebase SMS requires upgrading "dhyas-ai" to the Blaze plan, or adding +91 phone numbers under Authentication > Phone > Test numbers.';
    }
    switch (e.code) {
      case 'invalid-phone-number':
        return 'Invalid mobile number format. Please check and try again.';
      case 'too-many-requests':
        return 'Too many OTP requests from this device. Try again later.';
      case 'app-not-authorized':
        return 'App SHA-1/SHA-256 fingerprint is not registered in Firebase Console.';
      case 'missing-client-identifier':
        return 'Play Integrity / reCAPTCHA check failed. Verify SHA fingerprints in Firebase.';
      case 'quota-exceeded':
        return 'Firebase SMS quota exceeded for today.';
      default:
        return e.message ?? 'OTP verification failed (${e.code}).';
    }
  }
}
