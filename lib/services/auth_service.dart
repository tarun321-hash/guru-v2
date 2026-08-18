// import 'package:firebase_auth/firebase_auth.dart';

// class AuthService {
//   static Future<void> sendCode(
//     String phone, {
//     required void Function(String verificationId, int? resendToken) onCodeSent,
//     required void Function(String error) onError,
//   }) {
//     return FirebaseAuth.instance.verifyPhoneNumber(
//     //   phoneNumber: '+91$phone',
//     phoneNumber: '+917507797424',
//       timeout: const Duration(seconds: 60),
//       verificationCompleted: (cred) async {
//         // auto‐verified on Android
//         await FirebaseAuth.instance.signInWithCredential(cred);
//       },
//       verificationFailed: (e) {
//         onError(e.message ?? 'Verification failed');
//       },
//       codeSent: onCodeSent,
//       codeAutoRetrievalTimeout: (_) {},
//     );
//   }

//   static Future<void> verifyCode(String verId, String smsCode) {
//     final credential = PhoneAuthProvider.credential(
//       verificationId: verId,
//       smsCode: smsCode,
//     );
//     return FirebaseAuth.instance.signInWithCredential(credential);
//   }
// }
