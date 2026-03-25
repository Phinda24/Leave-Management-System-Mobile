import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/leave_request.dart';

class FirestoreService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<String> createLeaveRequest(LeaveRequest leaveRequest) async {
    try {
      final docRef = await _firestore
          .collection('LeaveRequests')
          .add(leaveRequest.toMap())
          .timeout(const Duration(seconds: 15));
      return docRef.id;
    } catch (e) {
      throw Exception('Failed to create leave request: $e');
    }
  }

  Stream<List<LeaveRequest>> getEmployeeLeaveRequests(String employeeId) {
    try {
      return _firestore
          .collection('LeaveRequests')
          .where('EmployeeId', isEqualTo: employeeId)
          .orderBy('SubmittedAt', descending: true)
          .snapshots()
          .map((snapshot) =>
              snapshot.docs.map((doc) => LeaveRequest.fromMap(doc.data(), doc.id)).toList());
    } catch (e) {
      // If the stream fails, return an empty list instead of crashing
      return Stream.value([]);
    }
  }

  Future<Map<String, dynamic>?> getEmployeeProfile(String employeeId) async {
    try {
      final doc = await _firestore.collection('Employees').doc(employeeId).get();
      return doc.data();
    } catch (e) {
      throw Exception('Failed to get employee profile: $e');
    }
  }

  Future<Map<String, dynamic>?> getLeaveBalance(String employeeId) async {
    try {
      final doc = await _firestore.collection('LeaveBalances').doc(employeeId).get();
      return doc.data();
    } catch (e) {
      throw Exception('Failed to get leave balance: $e');
    }

    
  }
}
