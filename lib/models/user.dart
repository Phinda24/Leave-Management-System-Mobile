class AppUser {
  final String id;
  final String fullName;
  final String email;
  final String password;

  final String? phone;
  final String? department;
  final String? supervisorId;
  final String? hodId;

  AppUser({
    required this.id,
    required this.fullName,
    required this.email,
    required this.password,
    this.phone,
    this.department,
    this.supervisorId,
    this.hodId,
  });

  factory AppUser.fromFirestore(Map<String, dynamic> data, String id) {
    return AppUser(
      id: id,
      fullName: data['FullName'] ?? data['Name'] ?? 'Unknown',
      email: data['Email'] ?? data['email'] ?? '',
      password: data['Password'] ?? data['password'] ?? '',
      phone: data['Phone'] ?? data['phone'],
      department: data['Department'] ?? data['department'],
      supervisorId: data['SupervisorId'] ?? data['supervisorId'],
      hodId: data['HodID'] ?? data['hodId'],
    );
  }
}
