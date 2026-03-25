
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/leave_application.dart';

class LeaveService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Get leave applications for current employee
  Stream<List<LeaveApplication>> getLeaveApplications(String employeeId) {
    return _firestore
        .collection('LeaveRequests')
        .where('EmployeeId', isEqualTo: employeeId)
        .orderBy('SubmittedAt', descending: true)
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs
                  .map(
                    (doc) => LeaveApplication.fromFirestore(doc.data(), doc.id),
                  )
                  .toList(),
        );
  }

  // Update leave status (for cancellation)
  Future<void> updateLeaveStatus(
    String leaveId,
    String status, {
    String? reason,
  }) async {
    try {
      await _firestore.collection('LeaveRequests').doc(leaveId).update({
        'Status': status,
        if (reason != null) 'Comment': reason,
      });
    } catch (e) {
      throw Exception('Failed to update leave status: $e');
    }
  }

  // Note: We don't have clearAllApplications method as it's not safe to delete all records
}


