import 'package:firebase_auth/firebase_auth.dart' hide User;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../models/user.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  AppUser? _cachedUser;

  /// Get the currently logged-in Firestore user (UID-based)
  Future<AppUser?> getCurrentUser({bool forceRefresh = false}) async {
    try {
      // 1 Return cached user if available
      if (_cachedUser != null && !forceRefresh) {
        print('Returning cached user: ${_cachedUser!.fullName}');
        return _cachedUser;
      }

      // 2Ensure Firebase Auth user exists
      final firebaseUser = _auth.currentUser;
      if (firebaseUser == null) {
        print(' No Firebase Auth user logged in');
        return null;
      }

      final String uid = firebaseUser.uid;
      print(' Firebase Auth UID: $uid');

      // 3️ Role-based collections (document ID MUST equal UID)
      const List<String> collections = ['Employees', 'HODs', 'Supervisors'];

      // 4️Look up user profile by UID (NO QUERIES)
      for (final collection in collections) {
        print(' Checking Firestore: $collection/$uid');

        final docSnap = await _firestore.collection(collection).doc(uid).get();

        if (docSnap.exists) {
          final data = docSnap.data();

          if (data == null) {
            print('Document exists but data is null: $collection/$uid');
            return null;
          }

          final user = AppUser.fromFirestore(data, docSnap.id);

          // 5️ Cache user
          _cachedUser = user;

          print('✅ User found in $collection');
          print('   Name: ${user.fullName}');
          print('   Email: ${user.email}');
          print('   Department: ${user.department}');
          print('   SupervisorId: ${user.supervisorId}');
          print('   HodId: ${user.hodId}');

          return user;
        }
      }

      print('No Firestore profile found for UID: $uid');
      return null;
    } catch (e) {
      print(' Error in getCurrentUser: $e');
      //debugPrintStack(stackTrace: st);
      return null;
    }
  }

  /// Robust sign-out: clears cache and signs out Firebase + Google
  Future<void> signOut() async {
    _cachedUser = null;

    try {
      await _auth.signOut();
      print(' FirebaseAuth.signOut() succeeded');

      try {
        await GoogleSignIn().signOut();
        print(' GoogleSignIn.signOut() succeeded (if used)');
      } catch (e) {
        print(' GoogleSignIn.signOut() ignored: $e');
      }

      print(' User signed out and cache cleared');
    } catch (e) {
      print(' Error during signOut: $e');
      //debugPrintStack(stackTrace: st);
      rethrow;
    }
  }
}
