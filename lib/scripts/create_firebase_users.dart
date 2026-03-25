import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class FirebaseUserCreator {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<void> createUsersFromFirestore() async {
    try {
      // Get all employees from Firestore
      final employees = await _firestore.collection('Employees').get();

      for (var doc in employees.docs) {
        final data = doc.data();
        final email = data['Email'] ?? data['email'];
        const password = 'TempPassword123'; // Temporary password

        if (email != null) {
          try {
            // Create user in Firebase Auth
            final userCredential = await _auth.createUserWithEmailAndPassword(
              email: email,
              password: password,
            );

            print(
              ' Created user: $email with UID: ${userCredential.user?.uid}',
            );

            // You might want to send password reset email
            // await _auth.sendPasswordResetEmail(email: email);
          } on FirebaseAuthException catch (e) {
            if (e.code == 'email-already-in-use') {
              print(' User already exists: $email');
            } else {
              print(' Error creating $email: ${e.code}');
            }
          }
        }
      }
    } catch (e) {
      print('Error: $e');
    }
  }
}
