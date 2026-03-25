import 'package:cloud_firestore/cloud_firestore.dart';


class LeaveApplication {
  final String id;
  final String employeeId;
  final String employeeName;
  final String leaveType;
  final DateTime startDate;
  final DateTime endDate;
  final String reason;
  final String status;
  final String? documentUrl;
  final bool isHalfDay;
  final Timestamp submittedAt;
  final String? comment;
  final double daysOnLeave;
  final String? reasonForStatus; // For rejection/cancellation reasons

  LeaveApplication({
    required this.id,
    required this.employeeId,
    required this.employeeName,
    required this.leaveType,
    required this.startDate,
    required this.endDate,
    required this.reason,
    required this.status,
    this.documentUrl,
    required this.isHalfDay,
    required this.submittedAt,
    this.comment,
    required this.daysOnLeave,
    this.reasonForStatus,
  });

  factory LeaveApplication.fromFirestore(Map<String, dynamic> data, String id) {
    return LeaveApplication(
      id: id,
      employeeId: data['EmployeeId'] ?? '',
      employeeName: data['EmployeeName'] ?? '',
      leaveType: data['LeaveType'] ?? '',
      startDate: (data['StartDate'] as Timestamp).toDate(),
      endDate: (data['EndDate'] as Timestamp).toDate(),
      reason: data['Reason'] ?? '',
      status: data['Status'] ?? 'Pending',
      documentUrl: data['DocumentUrl'],
      isHalfDay: data['IsHalfDay'] ?? false,
      submittedAt: data['SubmittedAt'] ?? Timestamp.now(),
      comment: data['Comment'],
      daysOnLeave: _calculateDaysOnLeave(
        (data['StartDate'] as Timestamp).toDate(),
        (data['EndDate'] as Timestamp).toDate(),
        data['IsHalfDay'] ?? false,
      ),
      reasonForStatus: data['Comment'], // Using Comment field for status reasons
    );
  }

  get daysRequested => null;

  static double _calculateDaysOnLeave(DateTime start, DateTime end, bool isHalfDay) {
    if (isHalfDay) return 0.5;
    return (end.difference(start).inDays + 1).toDouble();
  }
}