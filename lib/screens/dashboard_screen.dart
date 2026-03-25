
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:mobile/screens/app_drawer.dart';
import 'package:mobile/screens/leave_request_screen.dart';
import '../models/user.dart' as models;
import '../models/leave_application.dart';
import '../services/leave_service.dart';
import '../services/auth_service.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final LeaveService _leaveService = LeaveService();
  final AuthService _authService = AuthService();

  List<LeaveApplication> _applications = [];
  models.AppUser? _currentUser;
  bool _isLoading = true;
  StreamSubscription? _subscription;

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void>_loadUserData() async {
    setState(() => _isLoading = true);

    try {
      _currentUser = await _authService.getCurrentUser();
      if (_currentUser != null) {
        _subscribeToLeaveApplications();
      } else {
        setState(() => _isLoading = false);
      }
    } catch (e) {
      print('Error loading user data: $e');
      setState(() => _isLoading = false);
    }
  }

  void _subscribeToLeaveApplications() {
    _subscription?.cancel();
    _subscription = _leaveService
        .getLeaveApplications(_currentUser!.id)
        .listen((apps) {
      setState(() {
        _applications =
            apps.where((app) => app.status.toLowerCase() != 'cancelled').toList();
        _isLoading = false;
      });
    }, onError: (error) {
      print('Error in leave applications stream: $error');
      setState(() => _isLoading = false);
    });
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  void _signOut() async {
    await _authService.signOut();
    Navigator.pushReplacementNamed(context, '/login');
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'approved':
        return Colors.green;
      case 'pending':
        return Colors.orange;
      case 'cancelled':
        return Colors.grey;
      case 'rejected':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  String _formatDate(DateTime date) {
    const months = [
      '', 'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return '${months[date.month]} ${date.day}, ${date.year}';
  }

  String _getImagePath(String leaveType) {
    final Map<String, String> imageMap = {
      "Annual": "assets/images/annual_leave.jpg",
      "Family Responsibility": "assets/images/family_leave.jpg",
      "Sick": "assets/images/sick_leave.jpg",
      "Study": "assets/images/study_leave.jpg",
    };
    return imageMap[leaveType] ?? "assets/images/default.jpg";
  }

  String _getLeaveTypeLabel(String type) {
    return type == "Family Responsibility" ? "Family" : type;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFDFF6E3),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: const Color(0xFFB2E3B6),
        title: const Text(
          'Dashboard',
          style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold),
        ),
        iconTheme: const IconThemeData(color: Colors.black),
      ),
      drawer: AppDrawer(currentUser: _currentUser),
      floatingActionButton: _currentUser != null
          ? FloatingActionButton(
              backgroundColor: const Color(0xFFB2E3B6),
              onPressed: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => LeaveRequestScreen(
                      employeeId: _currentUser!.id,
                      employeeName: _currentUser!.fullName,
                      supervisorId: _currentUser!.supervisorId ?? '',
                      hodId: _currentUser!.hodId ?? '',
                    ),
                  ),
                );
                _loadUserData();
              },
              child: const Icon(Icons.add, color: Colors.black),
            )
          : null,
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _currentUser == null
              ? _buildNoUserView()
              : RefreshIndicator(
                  onRefresh: _loadUserData,
                  backgroundColor: Colors.white,
                  color: Colors.green,
                  child: ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      _buildWelcomeCard(),
                      const SizedBox(height: 25),
                      _buildLeaveTypesGrid(),
                      const SizedBox(height: 25),
                      _buildApplicationsHeader(),
                      const SizedBox(height: 15),
                      ..._buildApplicationsList(),
                    ],
                  ),
                ),
    );
  }

  Widget _buildNoUserView() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.error_outline, size: 64, color: Colors.grey),
          SizedBox(height: 16),
          Text('User not found', style: TextStyle(fontSize: 18, color: Colors.grey)),
          SizedBox(height: 8),
          Text('Please check your account', style: TextStyle(fontSize: 14, color: Colors.grey)),
        ],
      ),
    );
  }

  Widget _buildWelcomeCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFB2E3B6),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Welcome, ${_currentUser!.fullName}!',
            style: const TextStyle(
                fontSize: 20, fontWeight: FontWeight.bold, color: Colors.black87),
          ),
          const SizedBox(height: 8),
          Text(
            _currentUser!.department != null
                ? 'Department: ${_currentUser!.department}'
                : 'Manage your leave applications',
            style: const TextStyle(fontSize: 14, color: Colors.black54),
          ),
        ],
      ),
    );
  }

  Widget _buildLeaveTypesGrid() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Leave Types',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87),
        ),
        const SizedBox(height: 15),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.3,
          children: [
            _buildLeaveTypeCard('Annual'),
            _buildLeaveTypeCard('Family Responsibility'),
            _buildLeaveTypeCard('Sick'),
            _buildLeaveTypeCard('Study'),
          ],
        ),
      ],
    );
  }

  Widget _buildApplicationsHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Text('Leave Applications',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87)),
        if (_applications.isNotEmpty)
          Text('${_applications.length} application${_applications.length == 1 ? '' : 's'}',
              style: const TextStyle(fontSize: 14, color: Colors.black54)),
      ],
    );
  }

  List<Widget> _buildApplicationsList() {
    if (_applications.isEmpty) {
      return [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
          child: const Column(
            children: [
              Icon(Icons.inbox_outlined, size: 48, color: Colors.grey),
              SizedBox(height: 8),
              Text('No leave applications', style: TextStyle(fontSize: 16, color: Colors.grey)),
              Text(
                'Apply for leave to see your applications here',
                style: TextStyle(fontSize: 12, color: Colors.grey),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        )
      ];
    }

    return _applications.map((app) {
      final statusColor = _getStatusColor(app.status);
      return Card(
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.only(bottom: 12),
        color: Colors.white,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(app.leaveType,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black87)),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(color: statusColor, borderRadius: BorderRadius.circular(16)),
                    child: Text(
                      app.status.toUpperCase(),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: statusColor == Colors.yellow ? Colors.black87 : Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text('${_formatDate(app.startDate)} - ${_formatDate(app.endDate)}',
                  style: const TextStyle(fontSize: 14, color: Colors.black87, fontWeight: FontWeight.w500)),
              const SizedBox(height: 4),
              Text('${app.daysOnLeave} day${app.daysOnLeave == 1 ? '' : 's'}',
                  style: const TextStyle(fontSize: 12, color: Colors.black54)),
            ],
          ),
        ),
      );
    }).toList();
  }

  Widget _buildLeaveTypeCard(String leaveType) {
    final imagePath = _getImagePath(leaveType);
    final label = _getLeaveTypeLabel(leaveType);

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 6, offset: const Offset(0, 3))],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Stack(
          children: [
            Image.asset(
              imagePath,
              fit: BoxFit.cover,
              width: double.infinity,
              height: double.infinity,
              errorBuilder: (context, error, stackTrace) => Container(
                color: _getFallbackColor(leaveType),
                child: Center(
                  child: Icon(Icons.image, color: Colors.white.withOpacity(0.7), size: 40),
                ),
              ),
            ),
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: [Colors.black.withOpacity(0.8), Colors.transparent],
                  ),
                ),
                child: Text(label,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
                    textAlign: TextAlign.center),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _getFallbackColor(String leaveType) {
    switch (leaveType) {
      case 'Annual':
        return const Color(0xFF4CAF50);
      case 'Family Responsibility':
        return const Color(0xFF2196F3);
      case 'Sick':
        return const Color(0xFFFF9800);
      case 'Study':
        return const Color(0xFF9C27B0);
      default:
        return const Color(0xFF607D8B);
    }
  }
}
