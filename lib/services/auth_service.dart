import 'package:firebase_auth/firebase_auth.dart';
import 'package:machine_test/services/session_service.dart';

class AuthService {
  AuthService._();
  static final instance = AuthService._();

  final FirebaseAuth _auth = FirebaseAuth.instance;

  Stream<User?> authStateChanges() => _auth.authStateChanges();
  User? get currentUser => _auth.currentUser;

  // -------- Email/Password ----------
  Future<UserCredential> signUpWithEmail(String email, String password) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    final user = credential.user;
    if (user != null) {
      await SessionService.instance.saveSession(
        user: user,
        authMethod: 'email_password',
      );
    }
    return credential;
  }

  Future<UserCredential> signInWithEmail(String email, String password) async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
    final user = credential.user;
    if (user != null) {
      await SessionService.instance.saveSession(
        user: user,
        authMethod: 'email_password',
      );
    }
    return credential;
  }

  Future<void> sendPasswordResetEmail(String email) {
    return _auth.sendPasswordResetEmail(email: email);
  }

  Future<void> signOut() async {
    await _auth.signOut();
    await SessionService.instance.clearSession();
  }

  // -------- Phone OTP ----------
  Future<void> sendOtp({
    required String phoneNumber,
    required void Function(String verificationId) codeSent,
    required void Function(String message) onError,
    required void Function() autoVerifiedAndSignedIn,
  }) async {
    await _auth.verifyPhoneNumber(
      phoneNumber: phoneNumber,
      timeout: const Duration(seconds: 60),
      verificationCompleted: (PhoneAuthCredential credential) async {
        final result = await _auth.signInWithCredential(credential);
        final user = result.user;
        if (user != null) {
          await SessionService.instance.saveSession(
            user: user,
            authMethod: 'phone_otp',
          );
        }
        autoVerifiedAndSignedIn();
      },
      verificationFailed: (FirebaseAuthException e) {
        onError(_friendlyPhoneAuthError(e));
      },
      codeSent: (String verificationId, int? resendToken) {
        codeSent(verificationId);
      },
      codeAutoRetrievalTimeout: (_) {},
    );
  }

  Future<UserCredential> verifyOtp({
    required String verificationId,
    required String smsCode,
  }) async {
    final credential = PhoneAuthProvider.credential(
      verificationId: verificationId,
      smsCode: smsCode,
    );
    final result = await _auth.signInWithCredential(credential);
    final user = result.user;
    if (user != null) {
      await SessionService.instance.saveSession(
        user: user,
        authMethod: 'phone_otp',
      );
    }
    return result;
  }

  String friendlyAuthError(Object error) {
    if (error is FirebaseAuthException) {
      switch (error.code) {
        case 'user-not-found':
          return 'No account found with this email.';
        case 'wrong-password':
        case 'invalid-credential':
          return 'Invalid email or password.';
        case 'invalid-email':
          return 'Invalid email address.';
        case 'email-already-in-use':
          return 'This email is already in use.';
        case 'operation-not-allowed':
          return 'Email/Password sign-in is disabled in Firebase Console. '
              'Go to Authentication > Sign-in method and enable Email/Password.';
        case 'weak-password':
          return 'Password is too weak.';
        case 'too-many-requests':
          return 'Too many attempts. Try again later.';
        case 'network-request-failed':
          return 'Network error. Check your internet connection.';
        case 'invalid-verification-code':
          return 'Invalid OTP code.';
        case 'session-expired':
          return 'OTP expired. Request a new one.';
        default:
          return error.message ?? 'Authentication failed.';
      }
    }
    return error.toString();
  }

  String _friendlyPhoneAuthError(FirebaseAuthException e) {
    final raw = (e.message ?? '').toLowerCase();
    final isConfigMissing =
        e.code == 'configuration-not-found' ||
        raw.contains('configuration_not_found');

    if (isConfigMissing) {
      return 'Phone Auth is not fully configured in Firebase Console. '
          'Enable Phone provider and add SHA-1/SHA-256 for this Android app, then download the new google-services.json.';
    }

    return e.message ?? 'Phone verification failed (${e.code})';
  }
}
