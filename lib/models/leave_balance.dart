

class LeaveBalance {
  final String employeeId;
  final String type;
  double entitlement;
  double taken;

  LeaveBalance({
    required this.employeeId,
    required this.type,
    required this.entitlement,
    required this.taken,
  });

  double get available => entitlement - taken;

  void applyLeave(double days) {
    taken += days;
  }

  /// Convert to a Firestore-friendly map for updates
  Map<String, dynamic> toFirebaseMap() => {
        '${_fieldPrefixForType(type)}LeaveEntitlement': entitlement,
        '${_fieldPrefixForType(type)}LeaveTaken': taken,
      };

  /// Convert to the shape used by your LeaveBalances collection (full document)
  Map<String, dynamic> toLeaveBalancesDoc() => {
        'EmployeeId': employeeId,
        '${_fieldPrefixForType(type)}LeaveEntitlement': entitlement,
        '${_fieldPrefixForType(type)}LeaveTaken': taken,
        '${_fieldPrefixForType(type)}LeaveBalance': available,
      };

  /// Factory that reads a document shaped like your LeaveBalances doc (or Employees fallback)
  /// It is tolerant of missing fields and different naming (Entitlement/Balance/Taken)
  factory LeaveBalance.fromLeaveBalancesDoc(Map<String, dynamic> data, String employeeId, String leaveType) {
    final prefix = _fieldPrefixForTypeStatic(leaveType);

    double readNum(List<String> candidates) {
      for (final c in candidates) {
        if (data.containsKey(c)) {
          final v = data[c];
          if (v == null) continue;
          if (v is num) return v.toDouble();
          final parsed = double.tryParse(v.toString());
          if (parsed != null) return parsed;
        }
      }
      return 0.0;
    }

    final entitlement = readNum([
      '${prefix}LeaveEntitlement',
      '${prefix}LeaveBalance',
      '${prefix}LeaveAvailable',
      // legacy possibilities
      'Entitlement',
      '${leaveType}Entitlement'
    ]);

    final taken = readNum([
      '${prefix}LeaveTaken',
      '${prefix}LeaveUsed',
      '${prefix}LeaveTokens',
      '${leaveType}Taken'
    ]);

    // If entitlement missing but balance exists, compute entitlement = balance + taken
    final balanceVal = readNum(['${prefix}LeaveBalance', '${prefix}LeaveAvailable']);
    double finalEntitlement = entitlement;
    double finalTaken = taken;
    if (finalEntitlement <= 0 && balanceVal > 0) finalEntitlement = balanceVal + taken;

    finalEntitlement = finalEntitlement < 0 ? 0 : finalEntitlement;
    finalTaken = finalTaken < 0 ? 0 : finalTaken;

    return LeaveBalance(
      employeeId: employeeId,
      type: leaveType,
      entitlement: finalEntitlement,
      taken: finalTaken,
    );
  }

  /// Backwards-compatible factory used by some service code: fromFirebaseMap(data, 'Annual')
  factory LeaveBalance.fromFirebaseMap(Map<String, dynamic> data, String leaveType) {
    // try to infer employeeId if present or use empty string (robust)
    final rawId = data['EmployeeId'] ?? data['employeeId'] ?? '';
    final employeeId = rawId == null ? '' : rawId.toString();
    return LeaveBalance.fromLeaveBalancesDoc(data, employeeId, leaveType);
  }

  static String _fieldPrefixForType(String type) {
    final t = type.trim().toLowerCase();
    if (t.contains('sick')) return 'Sick';
    if (t.contains('study')) return 'Study';
    if (t.contains('family')) return 'Family';
    return 'Annual';
  }

  // kept as small wrapper so older code that calls this still works
  static String _fieldPrefixForTypeStatic(String type) => _fieldPrefixForType(type);
}
