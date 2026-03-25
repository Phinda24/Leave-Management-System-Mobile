
import 'package:flutter/material.dart';
import '../models/leave_application.dart';
import '../services/leave_service.dart';
import '../services/auth_service.dart';
import 'app_drawer.dart';

class MyApplicationsScreen extends StatefulWidget {
  const MyApplicationsScreen({super.key});

  @override
  _MyApplicationsScreenState createState() => _MyApplicationsScreenState();
}

class _MyApplicationsScreenState extends State<MyApplicationsScreen> {
  final LeaveService _leaveService = LeaveService();
  final AuthService _authService = AuthService();
  String? _currentUserId;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadCurrentUser();
  }

  Future<void> _loadCurrentUser() async {
    try {
      final user = await _authService.getCurrentUser();
      setState(() {
        _currentUserId = user?.id;
        _isLoading = false;
      });
    } catch (e) {
      print('Error loading user: $e');
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFD8F3DC),
      appBar: AppBar(
        title: const Text('My Applications'),
        backgroundColor: const Color(0xFFB2E3B6),
      ),
      drawer: const AppDrawer(currentUser: null), // You'll need to pass current user here
      body: _isLoading || _currentUserId == null
          ? const Center(child: CircularProgressIndicator())
          : StreamBuilder<List<LeaveApplication>>(
              stream: _leaveService.getLeaveApplications(_currentUserId!),
              builder: (context, snapshot) {
                print('StreamBuilder updated - Connection: ${snapshot.connectionState}');
                print('StreamBuilder has data: ${snapshot.hasData}');
                print('StreamBuilder has error: ${snapshot.hasError}');

                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  print('Stream error: ${snapshot.error}');
                  return Center(child: Text('Error: ${snapshot.error}'));
                }

                final allApplications = snapshot.data ?? [];
                
                // FILTER: Only show pending applications
                final pendingApplications = allApplications.where(
                  (app) => app.status.toLowerCase() == 'pending'
                ).toList();
                
                print('Total applications: ${allApplications.length}');
                print('Pending applications: ${pendingApplications.length}');

                if (pendingApplications.isEmpty) {
                  return const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.pending_actions,
                          size: 64,
                          color: Colors.grey,
                        ),
                        SizedBox(height: 16),
                        Text(
                          'No Pending Applications',
                          style: TextStyle(
                            color: Colors.black54, 
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 8),
                        Text(
                          'All your leave applications have been processed',
                          style: TextStyle(
                            color: Colors.grey,
                            fontSize: 14,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  );
                }

                return Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Summary card
                      Card(
                        color: Colors.blue[50],
                        child: Padding(
                          padding: const EdgeInsets.all(12.0),
                          child: Row(
                            children: [
                              Icon(
                                Icons.pending_actions,
                                color: Colors.blue[700],
                                size: 24,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${pendingApplications.length} Pending Application${pendingApplications.length == 1 ? '' : 's'}',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 16,
                                      ),
                                    ),
                                    Text(
                                      'Waiting for approval',
                                      style: TextStyle(
                                        color: Colors.grey[600],
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Table header
                      Container(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: const BoxDecoration(
                          color: Color(0xFFB7E4C7),
                          borderRadius: BorderRadius.only(
                            topLeft: Radius.circular(8),
                            topRight: Radius.circular(8),
                          ),
                        ),
                        child: const Row(
                          children: [
                            Expanded(
                              flex: 2,
                              child: Text(
                                'Leave Type',
                                style: TextStyle(fontWeight: FontWeight.bold),
                                textAlign: TextAlign.center,
                              ),
                            ),
                            Expanded(
                              flex: 3,
                              child: Text(
                                'Date Range',
                                style: TextStyle(fontWeight: FontWeight.bold),
                                textAlign: TextAlign.center,
                              ),
                            ),
                            Expanded(
                              flex: 2,
                              child: Text(
                                'Days',
                                style: TextStyle(fontWeight: FontWeight.bold),
                                textAlign: TextAlign.center,
                              ),
                            ),
                            Expanded(
                              flex: 2,
                              child: Text(
                                'Cancel',
                                style: TextStyle(fontWeight: FontWeight.bold),
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Table body
                      Expanded(
                        child: Container(
                          color: const Color(0xFFE9ECEF),
                          child: ListView.builder(
                            itemCount: pendingApplications.length,
                            itemBuilder: (context, index) {
                              final app = pendingApplications[index];
                              final dateRange =
                                  '${_formatDate(app.startDate)} - ${_formatDate(app.endDate)}';
                              
                              // Calculate days if not already available
                              final days = app.daysRequested ?? _calculateDays(app.startDate, app.endDate, app.isHalfDay);

                              return Container(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                  horizontal: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  border: Border(
                                    bottom: BorderSide(color: Colors.grey.shade300),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      flex: 2,
                                      child: Column(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          Text(
                                            app.leaveType,
                                            textAlign: TextAlign.center,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                          if (app.isHalfDay)
                                            Text(
                                              '(Half Day)',
                                              style: TextStyle(
                                                fontSize: 10,
                                                color: Colors.grey[600],
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                    Expanded(
                                      flex: 3,
                                      child: Column(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          Text(
                                            dateRange,
                                            textAlign: TextAlign.center,
                                            style: const TextStyle(
                                              fontSize: 12,
                                            ),
                                          ),
                                          Text(
                                            '${days.toStringAsFixed(1)} days',
                                            style: TextStyle(
                                              fontSize: 11,
                                              color: Colors.grey[600],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Expanded(
                                      flex: 2,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: _getStatusColor(app.status),
                                          borderRadius: BorderRadius.circular(4),
                                        ),
                                        child: Text(
                                          app.status,
                                          style: TextStyle(
                                            color: _getStatusTextColor(app.status),
                                            fontWeight: FontWeight.bold,
                                            fontSize: 12,
                                          ),
                                          textAlign: TextAlign.center,
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      flex: 2,
                                      child: ElevatedButton(
                                        onPressed: () {
                                          _showCancelDialog(app);
                                        },
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: Colors.red,
                                          foregroundColor: Colors.white,
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 12,
                                          ),
                                          minimumSize: const Size(0, 0),
                                        ),
                                        child: const Text(
                                          'Cancel',
                                          style: TextStyle(fontSize: 12),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }

  /// Calculate days between dates
  double _calculateDays(DateTime startDate, DateTime endDate, bool isHalfDay) {
    if (isHalfDay) return 0.5;
    
    int count = 0;
    DateTime current = DateTime(startDate.year, startDate.month, startDate.day);
    final end = DateTime(endDate.year, endDate.month, endDate.day);
    
    while (current.isBefore(end) || current.isAtSameMomentAs(end)) {
      final dayOfWeek = current.weekday;
      // Skip weekends (6 = Saturday, 7 = Sunday)
      if (dayOfWeek != 6 && dayOfWeek != 7) {
        count++;
      }
      current = current.add(const Duration(days: 1));
    }
    
    return count.toDouble();
  }

  /// Cancel a leave application
  void _cancelApplication(LeaveApplication app) async {
    try {
      print('Starting cancellation for: ${app.leaveType}');
      await _leaveService.updateLeaveStatus(app.id, 'Cancelled', reason: '');
      print('Cancellation completed for: ${app.leaveType}');
      _showCancellationSuccess(context);
    } catch (e) {
      print('Cancellation error: $e');
      _showCancellationError(context, e.toString());
    }
  }

  void _showCancellationSuccess(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Leave Cancelled'),
          content: const Text('Your leave application has been cancelled successfully.'),
          actions: [
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Okay'),
            ),
          ],
        );
      },
    );
  }

  void _showCancellationError(BuildContext context, String error) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Cancellation Failed'),
          content: Text('Failed to cancel application: $error'),
          actions: [
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Okay'),
            ),
          ],
        );
      },
    );
  }

  void _showCancelDialog(LeaveApplication app) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Cancel Leave Application'),
          content: Text(
            'Are you sure you want to cancel your ${app.leaveType} leave for ${_formatDate(app.startDate)} - ${_formatDate(app.endDate)}?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: const Text('Keep Application'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).pop();
                _cancelApplication(app);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              child: const Text('Yes, Cancel'),
            ),
          ],
        );
      },
    );
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'approved':
        return Colors.green;
      case 'pending':
        return const Color.fromRGBO(255, 152, 0, 1);
      case 'cancelled':
        return Colors.grey;
      case 'rejected':
        return Colors.red;
      default:
        return Colors.grey;
        
    }
  }

  Color _getStatusTextColor(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return Colors.black;
      default:
        return Colors.white;
    }
  }

  String _formatDate(DateTime date) {
    return "${_getMonth(date.month)} ${date.day}, ${date.year}";
  }

  String _getMonth(int month) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return months[month - 1];
  }
}