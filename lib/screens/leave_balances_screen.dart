
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:mobile/screens/app_drawer.dart';
import '../models/leave_balance.dart';
import '../services/leave_balance_service.dart';
import '../services/auth_service.dart';

class LeaveBalancesScreen extends StatefulWidget {
  const LeaveBalancesScreen({super.key});

  @override
  State<LeaveBalancesScreen> createState() => _LeaveBalancesScreenState();
}

class _LeaveBalancesScreenState extends State<LeaveBalancesScreen> {
  final LeaveBalanceService _balanceService = LeaveBalanceService();
  final AuthService _authService = AuthService();

  Map<String, LeaveBalance> _leaveBalances = {};
  bool _isLoading = true;
  StreamSubscription<Map<String, LeaveBalance>>? _balancesSub;

  @override
  void initState() {
    super.initState();
    _listenBalances();
  }

  /// Listen to LeaveBalances/{employeeId} document and update UI in real time.
  Future<void> _listenBalances() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final currentUser = await _authService.getCurrentUser();
      if (currentUser == null) {
        // not signed in
        setState(() {
          _leaveBalances = {};
          _isLoading = false;
        });
        return;
      }

      // cancel any existing subscription
      await _balancesSub?.cancel();

      // subscribe to stream from service
      _balancesSub = _balanceService.streamLeaveBalances(currentUser.id).listen(
        (map) {
          setState(() {
            _leaveBalances = map;
            _isLoading = false;
          });
        },
        onError: (e) {
          print('LeaveBalances stream error: $e');
          setState(() {
            _isLoading = false;
          });
        },
      );
    } catch (e) {
      print('Error starting leave balances listener: $e');
      setState(() {
        _isLoading = false;
      });
    }
  }

  /// Manual refresh (re-attaches the stream)
  Future<void> _refresh() async {
    await _balancesSub?.cancel();
    await _listenBalances();
  }

  @override
  void dispose() {
    _balancesSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    // If no balances loaded, show a small helpful hint
    final hasBalances = _leaveBalances.isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Leave Balances'),
        backgroundColor: Colors.green[300],
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _refresh,
          ),
        ],
      ),
      drawer: const AppDrawer(),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!hasBalances)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12.0),
                  child: Text(
                    'No leave balances found. If this is your first time, the system may create defaults on the server.',
                    style: TextStyle(color: Colors.grey[700]),
                  ),
                ),

              // Leave Balance Cards
              SizedBox(
                height: 180,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: _leaveBalances.values
                      .map((balance) => _buildBalanceCard(balance))
                      .toList(),
                ),
              ),

              const SizedBox(height: 20),
              const Divider(),
              const SizedBox(height: 20),

              // Leave Balance Details
              const Text(
                'Leave Balance Details',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 15),

              // Details Table
              Card(
                elevation: 2,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      // Header Row
                      const Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Leave Type',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                          ),
                          Expanded(
                            child: Text(
                              'Entitlement',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                          Expanded(
                            child: Text(
                              'Taken',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                          Expanded(
                            child: Text(
                              'Available',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      const Divider(height: 1),
                      const SizedBox(height: 12),
                      // Data Rows
                      ..._leaveBalances.values.map((balance) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                balance.type,
                                style: const TextStyle(fontSize: 14),
                              ),
                            ),
                            Expanded(
                              child: Text(
                                '${balance.entitlement.toStringAsFixed(1)} days',
                                style: const TextStyle(fontSize: 14),
                                textAlign: TextAlign.center,
                              ),
                            ),
                            Expanded(
                              child: Text(
                                '${balance.taken.toStringAsFixed(1)} days',
                                style: const TextStyle(fontSize: 14),
                                textAlign: TextAlign.center,
                              ),
                            ),
                            Expanded(
                              child: Text(
                                '${balance.available.toStringAsFixed(1)} days',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: balance.available > 0 ? Colors.green[700] : Colors.red,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ],
                        ),
                      )).toList(),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBalanceCard(LeaveBalance balance) {
    return Container(
      width: 200,
      margin: const EdgeInsets.only(right: 16),
      child: Card(
        elevation: 2,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Leave Type
              Text(
                balance.type,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),

              const SizedBox(height: 12),

              // Available Days (Highlighted)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    balance.available.toStringAsFixed(1),
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.green,
                    ),
                  ),
                  const Text(
                    'days available',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 8),

              // Breakdown
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSimpleDetailRow('Entitlement', balance.entitlement.toStringAsFixed(1)),
                  const SizedBox(height: 4),
                  _buildSimpleDetailRow('Taken', balance.taken.toStringAsFixed(1)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSimpleDetailRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: Colors.grey,
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
