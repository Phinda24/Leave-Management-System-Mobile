// lib/services/leave_balance_service.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/leave_balance.dart';

class LeaveBalanceService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Stream the LeaveBalances/{employeeId} document and convert to a map of LeaveBalance objects.
  Stream<Map<String, LeaveBalance>> streamLeaveBalances(String employeeId) {
    final docRef = _firestore.collection('LeaveBalances').doc(employeeId);
    return docRef.snapshots().map((snap) {
      if (!snap.exists || snap.data() == null) {
        // return defaults if no doc exists (so UI won't crash)
        return _defaultBalancesMap(employeeId);
      }
      final data = snap.data()!;
      return {
        'Annual': LeaveBalance.fromLeaveBalancesDoc(data, employeeId, 'Annual'),
        'Family Responsibility': LeaveBalance.fromLeaveBalancesDoc(
          data,
          employeeId,
          'Family Responsibility',
        ),
        'Sick': LeaveBalance.fromLeaveBalancesDoc(data, employeeId, 'Sick'),
        'Study': LeaveBalance.fromLeaveBalancesDoc(data, employeeId, 'Study'),
      };
    });
  }

  /// One-shot read
  Future<Map<String, LeaveBalance>> getLeaveBalances(String employeeId) async {
    try {
      final docRef = _firestore.collection('LeaveBalances').doc(employeeId);
      final snap = await docRef.get();
      if (!snap.exists || snap.data() == null) {
        // try Employees as fallback (if you accidentally stored balances there)
        final empSnap =
            await _firestore.collection('Employees').doc(employeeId).get();
        if (empSnap.exists && empSnap.data() != null) {
          final empData = empSnap.data()!;
          return {
            'Annual': LeaveBalance.fromLeaveBalancesDoc(
              empData,
              employeeId,
              'Annual',
            ),
            'Family Responsibility': LeaveBalance.fromLeaveBalancesDoc(
              empData,
              employeeId,
              'Family Responsibility',
            ),
            'Sick': LeaveBalance.fromLeaveBalancesDoc(
              empData,
              employeeId,
              'Sick',
            ),
            'Study': LeaveBalance.fromLeaveBalancesDoc(
              empData,
              employeeId,
              'Study',
            ),
          };
        }
        return _defaultBalancesMap(employeeId);
      }
      final data = snap.data()!;
      return {
        'Annual': LeaveBalance.fromLeaveBalancesDoc(data, employeeId, 'Annual'),
        'Family Responsibility': LeaveBalance.fromLeaveBalancesDoc(
          data,
          employeeId,
          'Family Responsibility',
        ),
        'Sick': LeaveBalance.fromLeaveBalancesDoc(data, employeeId, 'Sick'),
        'Study': LeaveBalance.fromLeaveBalancesDoc(data, employeeId, 'Study'),
      };
    } catch (e) {
      print('Error reading leave balances: $e');
      return _defaultBalancesMap(employeeId);
    }
  }

  /// Provide defaults, requires employeeId now because model expects it
  Map<String, LeaveBalance> _defaultBalancesMap(String employeeId) {
    return {
      'Annual': LeaveBalance(
        employeeId: employeeId,
        type: 'Annual',
        entitlement: 70,
        taken: 0,
      ),
      'Family Responsibility': LeaveBalance(
        employeeId: employeeId,
        type: 'Family Responsibility',
        entitlement: 14,
        taken: 0,
      ),
      'Sick': LeaveBalance(
        employeeId: employeeId,
        type: 'Sick',
        entitlement: 14,
        taken: 0,
      ),
      'Study': LeaveBalance(
        employeeId: employeeId,
        type: 'Study',
        entitlement: 28,
        taken: 0,
      ),
    };
  }

  /// Update leave balance on server via increment (use with caution — server already handles approvals)
  Future<void> updateLeaveBalance(
    String employeeId,
    String leaveType,
    double days,
  ) async {
    final ref = _firestore.collection('LeaveBalances').doc(employeeId);

    String takenField = 'AnnualLeaveTaken';
    String balanceField = 'AnnualLeaveBalance';
    final lt = leaveType.trim().toLowerCase();
    if (lt.contains('sick')) {
      takenField = 'SickLeaveTaken';
      balanceField = 'SickLeaveBalance';
    } else if (lt.contains('study')) {
      takenField = 'StudyLeaveTaken';
      balanceField = 'StudyLeaveBalance';
    } else if (lt.contains('family')) {
      takenField = 'FamilyLeaveTaken';
      balanceField = 'FamilyLeaveBalance';
    }

    final updates = <String, dynamic>{
      takenField: FieldValue.increment(days),
      balanceField: FieldValue.increment(-days),
    };

    // Use merge so doc is created if missing
    await ref.set(updates, SetOptions(merge: true));
  }

  /// Fetch the PublicHolidays collection and return a Set<DateTime> (UTC date parts)
  Future<Set<DateTime>> fetchPublicHolidays() async {
    try {
      final snap = await _firestore.collection('PublicHolidays').get();
      final Set<DateTime> result = {};
      for (final doc in snap.docs) {
        final data = doc.data();
        for (final fname in [
          'Date',
          'HolidayDate',
          'ObservedDate',
          'Day',
          'Holiday',
        ]) {
          if (data.containsKey(fname)) {
            final o = data[fname];
            if (o is Timestamp) {
              final d = o.toDate();
              result.add(DateTime.utc(d.year, d.month, d.day));
              break;
            } else {
              final parsed = DateTime.tryParse(o?.toString() ?? '');
              if (parsed != null) {
                result.add(DateTime.utc(parsed.year, parsed.month, parsed.day));
                break;
              }
            }
          }
        }
      }
      return result;
    } catch (e) {
      print('Error fetching public holidays: $e');
      return {};
    }
  }

  /// Calculate business days (excludes weekends and optional public holidays) — mirrors ASP.NET logic
  double calculateBusinessDays(
    DateTime start,
    DateTime end,
    bool isHalfDay, {
    Set<DateTime>? publicHolidays,
  }) {
    if (isHalfDay) return 0.5;
    var s = DateTime(start.year, start.month, start.day);
    var e = DateTime(end.year, end.month, end.day);
    if (e.isBefore(s)) return 0.0;

    double days = 0;
    while (!s.isAfter(e)) {
      final dow = s.weekday;
      final isWeekend = (dow == DateTime.saturday || dow == DateTime.sunday);
      final isHoliday =
          publicHolidays != null &&
          publicHolidays.contains(DateTime.utc(s.year, s.month, s.day));
      if (!isWeekend && !isHoliday) days += 1;
      s = s.add(const Duration(days: 1));
    }
    return days;
  }

  /// Convenience: check sufficient balance (reads latest from LeaveBalances doc)
  Future<bool> hasSufficientBalance(
    String employeeId,
    String leaveType,
    double requestedDays,
  ) async {
    final balances = await getLeaveBalances(employeeId);
    final balance = balances[leaveType];
    if (balance == null) return false;
    return balance.available >= requestedDays;
  }
}
