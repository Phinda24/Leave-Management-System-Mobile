import 'package:cloud_firestore/cloud_firestore.dart';

class LeaveRequest {
  final String? id;
  final String employeeId;
  final String employeeName;
  final String employeeEmail; // <<< add this
  final String leaveType;
  final DateTime startDate;
  final DateTime endDate;
  final String reason;
  final String status;
  final String? documentUrl;
  final bool isHalfDay;
  final String supervisorId;
  final String hodId;
  final Timestamp submittedAt;
  final String? comment;

  LeaveRequest({
    this.id,
    required this.employeeId,
    required this.employeeName,
    required this.employeeEmail, // <<< required
    required this.leaveType,
    required this.startDate,
    required this.endDate,
    required this.reason,
    this.status = 'Pending',
    this.documentUrl,
    this.isHalfDay = false,
    required this.supervisorId,
    required this.hodId,
    required this.submittedAt,
    this.comment,
  });

  Map<String, dynamic> toMap() {
    return {
      'EmployeeId': employeeId,
      'EmployeeName': employeeName,
      'EmployeeEmail': employeeEmail, // <<< exact PascalCase key
      'LeaveType': leaveType,
      'StartDate': Timestamp.fromDate(startDate),
      'EndDate': Timestamp.fromDate(endDate),
      'Reason': reason,
      'Status': status,
      'DocumentUrl': documentUrl,
      'IsHalfDay': isHalfDay,
      'SupervisorId': supervisorId,
      'HodId': hodId,
      'SubmittedAt': submittedAt,
      'Comment': comment,
      'SupervisorApprovedAt': null,
      'HodApprovedAt': null,
    };
  }

  // ... fromMap() should also read EmployeeEmail:
  factory LeaveRequest.fromMap(Map<String, dynamic> map, String id) {
    return LeaveRequest(
      id: id,
      employeeId: map['EmployeeId'] ?? '',
      employeeName: map['EmployeeName'] ?? '',
      employeeEmail: map['EmployeeEmail'] ?? '', // <<< add this
      leaveType: map['LeaveType'] ?? '',
      startDate: (map['StartDate'] as Timestamp).toDate(),
      endDate: (map['EndDate'] as Timestamp).toDate(),
      reason: map['Reason'] ?? '',
      status: map['Status'] ?? 'Pending',
      documentUrl: map['DocumentUrl'],
      isHalfDay: map['IsHalfDay'] ?? false,
      supervisorId: map['SupervisorId'] ?? '',
      hodId: map['HodId'] ?? '',
      submittedAt: map['SubmittedAt'] ?? Timestamp.now(),
      comment: map['Comment'],
    );
  }
}
