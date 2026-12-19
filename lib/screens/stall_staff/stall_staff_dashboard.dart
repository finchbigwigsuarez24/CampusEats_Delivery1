import 'package:material_ui/material_ui.dart';

import '../orders_screen.dart';
import '../../models/app_user.dart';
import '../../models/stall.dart';
import '../../services/auth_service.dart';
import '../../services/stall_service.dart';
import '../auth/login_screen.dart';
import 'manage_products_screen.dart';

class StallStaffDashboard extends StatefulWidget {
  final AppUser user;

  const StallStaffDashboard({super.key, required this.user});

  @override
  State<StallStaffDashboard> createState() => _StallStaffDashboardState();
}

class _StallStaffDashboardState extends State<StallStaffDashboard> {
  final StallService _stallService = StallService();
  late Future<Stall?> _managedStallFuture;

  @override
  void initState() {
    super.initState();
    _loadManagedStall();
  }

  void _loadManagedStall() {
    _managedStallFuture = _stallService.getManagedStall(widget.user.uid);
  }

  Future<void> _refreshStall() async {
    setState(_loadManagedStall);
    await _managedStallFuture;
  }

  Future<void> logout(BuildContext context) async {
    await AuthService().signOut();
    if (!context.mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  void _openProducts(Stall stall) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            ManageProductsScreen(stallId: stall.id, stallName: stall.name),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Stall Management'),
        actions: [
          IconButton(
            onPressed: () => logout(context),
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _refreshStall,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const Icon(Icons.store, size: 65, color: Color(0xFF176B45)),
              const SizedBox(height: 16),
              Text(
                'Welcome, ${widget.user.fullName}!',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF174B35),
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Manage your stall and food products.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey, fontSize: 15),
              ),
              const SizedBox(height: 28),
              FutureBuilder<Stall?>(
                future: _managedStallFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Padding(
                      padding: EdgeInsets.all(30),
                      child: Center(child: CircularProgressIndicator()),
                    );
                  }
                  if (snapshot.hasError) {
                    return Card(
                      color: Colors.white,
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          children: [
                            const Icon(
                              Icons.error_outline,
                              color: Colors.red,
                              size: 40,
                            ),
                            const SizedBox(height: 10),
                            const Text(
                              'Unable to retrieve your assigned stall.',
                            ),
                            TextButton(
                              onPressed: () => setState(_loadManagedStall),
                              child: const Text('Retry'),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  final stall = snapshot.data;
                  if (stall == null) {
                    return Card(
                      color: Colors.white,
                      child: const Padding(
                        padding: EdgeInsets.all(22),
                        child: Column(
                          children: [
                            Icon(
                              Icons.store_mall_directory_outlined,
                              size: 45,
                              color: Colors.grey,
                            ),
                            SizedBox(height: 12),
                            Text(
                              'No active stall assigned',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 17,
                              ),
                            ),
                            SizedBox(height: 6),
                            Text(
                              'Please contact the administrator to assign an active stall to your account.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: Colors.grey),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  return Card(
                    color: Colors.white,
                    elevation: 1,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'YOUR ASSIGNED STALL',
                            style: TextStyle(
                              fontSize: 12,
                              letterSpacing: 1,
                              color: Colors.grey,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          OutlinedButton.icon(
                            onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => OrdersScreen(stallId: stall.id),
                              ),
                            ),
                            icon: const Icon(Icons.receipt_long),
                            label: const Text('Manage orders & history'),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            stall.name,
                            style: const TextStyle(
                              fontSize: 21,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF174B35),
                            ),
                          ),
                          if (stall.description.isNotEmpty) ...[
                            const SizedBox(height: 5),
                            Text(
                              stall.description,
                              style: const TextStyle(color: Colors.grey),
                            ),
                          ],
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Icon(
                                Icons.circle,
                                size: 9,
                                color: stall.isOpen ? Colors.green : Colors.red,
                              ),
                              const SizedBox(width: 7),
                              Text(
                                stall.isOpen ? 'Open' : 'Closed',
                                style: TextStyle(
                                  color: stall.isOpen
                                      ? Colors.green
                                      : Colors.red,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              onPressed: () => _openProducts(stall),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF176B45),
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              icon: const Icon(Icons.restaurant_menu),
                              label: const Text('Manage Products'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
