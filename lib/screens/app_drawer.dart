
import 'package:flutter/material.dart';
import 'package:mobile/screens/dashboard_screen.dart';
import 'package:mobile/screens/welcome_screen.dart';
import 'package:mobile/screens/leave_request_screen.dart';
import 'package:mobile/screens/my_applications_screen.dart';
import 'package:mobile/screens/leave_balances_screen.dart';
import 'package:mobile/screens/leave_history_screen.dart';
import '../models/user.dart'; // AppUser
import '../services/auth_service.dart';

class AppDrawer extends StatelessWidget {
  final AppUser? currentUser;

  const AppDrawer({super.key, this.currentUser});

  Future<void> _confirmAndSignOut(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sign out'),
        content: const Text('Are you sure you want to sign out?'),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text('Sign out')),
        ],
      ),
    );

    if (confirmed != true) return;

    // Close drawer first
    Navigator.pop(context);

    try {
      await AuthService().signOut();

      // Option B: navigate to WelcomeScreen directly and clear navigation stack
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const WelcomeScreen()),
        (route) => false,
      );

      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Signed out')));
    } catch (e) {
      print('❌ Sign out failed: $e');
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error signing out: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          UserAccountsDrawerHeader(
            decoration: const BoxDecoration(color: Color.fromARGB(225, 50,150, 50)),
            accountName: Text(currentUser?.fullName ?? 'Teboho Rakhosi'),
            accountEmail: Text(currentUser?.email ?? 'rakhositeboho@gmail.com'),
            currentAccountPicture: CircleAvatar(
              backgroundColor: Colors.white,
              child: Text(
                (currentUser?.fullName.isNotEmpty == true) ? currentUser!.fullName[0].toUpperCase() : 'T',
                style: const TextStyle(fontSize: 24),
              ),
            ),
          ),

          ListTile(
            leading: const Icon(Icons.dashboard),
            title: const Text('Dashboard'),
            onTap: () {
              Navigator.pop(context); // close drawer
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const DashboardScreen()),
              );
            },
          ),

          ListTile(
            leading: const Icon(Icons.app_registration_sharp, color: Colors.black),
            title: const Text('Apply Leave', style: TextStyle(color: Colors.black)),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => LeaveRequestScreen(
                    employeeId: currentUser?.id ?? '',
                    employeeName: currentUser?.fullName ?? '',
                    supervisorId: currentUser?.supervisorId ?? '',
                    hodId: currentUser?.hodId ?? '',
                  ),
                ),
              );
            },
          ),

          ListTile(
            leading: const Icon(Icons.storage, color: Colors.black),
            title: const Text('My Applications', style: TextStyle(color: Colors.black)),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(context, MaterialPageRoute(builder: (_) => const MyApplicationsScreen()));
            },
          ),

          ListTile(
            leading: const Icon(Icons.balance, color: Colors.black),
            title: const Text('Leave Balances', style: TextStyle(color: Colors.black)),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(context, MaterialPageRoute(builder: (_) => const LeaveBalancesScreen()));
            },
          ),

          ListTile(
            leading: const Icon(Icons.history, color: Colors.black),
            title: const Text('Leave History', style: TextStyle(color: Colors.black)),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(context, MaterialPageRoute(builder: (_) => const LeaveHistoryScreen()));
            },
          ),

          const Divider(),

          ListTile(
            leading: const Icon(Icons.exit_to_app),
            title: const Text('Sign Out'),
            onTap: () => _confirmAndSignOut(context),
          ),
        ],
      ),
    );
  }
}




