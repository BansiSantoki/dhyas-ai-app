import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import '../models/app_models.dart';

String normalizeIndianPhoneNumber(String value) {
  var digits = value.replaceAll(RegExp(r'\D'), '');
  if (digits.startsWith('0091') && digits.length == 14) {
    digits = digits.substring(4);
  } else if (digits.startsWith('91') && digits.length == 12) {
    digits = digits.substring(2);
  }
  return digits;
}

abstract interface class PhoneAuthService {
  Future<void> sendOtp({
    required String mobileNo,
    int? resendToken,
    required void Function(PhoneAuthCredential credential) onAutoVerified,
    required void Function(String verificationId, int? forceResendingToken)
    onCodeSent,
    required void Function(String message) onFailed,
    required void Function(String verificationId) onTimeout,
  });

  Future<void> verifyOtpCode({
    required String verificationId,
    required String smsCode,
  });

  Future<void> signOut();
}

class FirebaseService implements PhoneAuthService {
  bool get isReady => Firebase.apps.isNotEmpty;

  FirebaseAuth get _auth => FirebaseAuth.instance;
  FirebaseFirestore get _firestore => FirebaseFirestore.instance;

  @override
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
      onFailed(
        'Firebase Auth error [firebase-not-initialized]: Firebase is not initialized.',
      );
      return;
    }

    final mobile = normalizeIndianPhoneNumber(mobileNo);
    if (mobile.length != 10) {
      onFailed(
        'Firebase Auth error [invalid-phone-number]: Enter a valid 10-digit Indian mobile number.',
      );
      return;
    }
    final phoneNumber = '+91$mobile';

    try {
      await _auth.verifyPhoneNumber(
        phoneNumber: phoneNumber,
        timeout: const Duration(seconds: 60),
        forceResendingToken: resendToken,
        verificationCompleted: onAutoVerified,
        verificationFailed: (FirebaseAuthException e) {
          onFailed(_authErrorMessage(e));
        },
        codeSent: (String verificationId, int? token) {
          onCodeSent(verificationId, token);
        },
        codeAutoRetrievalTimeout: (String verificationId) {
          onTimeout(verificationId);
        },
      );
    } on FirebaseAuthException catch (error) {
      onFailed(_authErrorMessage(error));
    } catch (error) {
      onFailed('OTP request failed: $error');
    }
  }

  @override
  Future<void> verifyOtpCode({
    required String verificationId,
    required String smsCode,
  }) async {
    final credential = PhoneAuthProvider.credential(
      verificationId: verificationId,
      smsCode: smsCode,
    );
    await _auth.signInWithCredential(credential);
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

  @override
  Future<void> signOut() async {
    if (!isReady) return;
    try {
      await _auth.signOut();
    } catch (_) {}
  }

  String _authErrorMessage(FirebaseAuthException error) {
    final detail = error.message?.trim();
    final firebaseMessage = detail == null || detail.isEmpty
        ? 'Firebase could not send or verify the phone authentication code.'
        : detail;
    final guidance = switch (error.code) {
      'billing-not-enabled' =>
        ' Check that billing is active for this Firebase project.',
      'quota-exceeded' =>
        ' Check the project SMS quota and Authentication usage limits.',
      'too-many-requests' =>
        ' Wait before retrying; Firebase has temporarily limited requests.',
      'invalid-phone-number' =>
        ' Use a valid Indian mobile number; the app sends it with +91.',
      'app-not-authorized' => ' Register the installed app signing certificate SHA-1 and SHA-256 in Firebase.',
      'missing-client-identifier' ||
      'captcha-check-failed' ||
      'invalid-app-credential' => ' Check Android app verification, Play Integrity/reCAPTCHA, and registered SHA fingerprints.',
      'operation-not-allowed' =>
        ' Enable Phone as a sign-in provider in Firebase Authentication.',
      'session-expired' => ' Request a new OTP and enter it before the verification session expires.',
      'invalid-verification-code' => ' Check the OTP and try again.',
      _ => '',
    };
    return 'Firebase Auth error [${error.code}]: $firebaseMessage$guidance';
  }
}
