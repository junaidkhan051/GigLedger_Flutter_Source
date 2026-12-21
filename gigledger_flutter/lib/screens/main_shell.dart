import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import 'dashboard/dashboard_screen.dart';
import 'clients/clients_screen.dart';
import 'projects/projects_screen.dart';
import 'time_tracking/time_tracking_screen.dart';
import 'invoices/invoices_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;
  final _db = FirestoreService();
  final _auth = AuthService();

  static const _titles = ['Overview', 'Clients', 'Projects', 'Time tracking', 'Invoices'];
  static const _pages = [
    DashboardScreen(),
    ClientsScreen(),
    ProjectsScreen(),
    TimeTrackingScreen(),
    InvoicesScreen(),
  ];

  Future<void> _profile() async {
    final profile = await _db.getProfile();
    if (!mounted) return;
    final business = TextEditingController(text: profile['businessName'] as String? ?? '');
    final phone = TextEditingController(text: profile['phone'] as String? ?? '');
    final address = TextEditingController(text: profile['address'] as String? ?? '');
    final name = TextEditingController(text: profile['name'] as String? ?? '');
    final currency = ValueNotifier<String>(profile['defaultCurrency'] as String? ?? 'USD');
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Business profile'),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: name, decoration: const InputDecoration(labelText: 'Your name')),
            const SizedBox(height: 10),
            TextField(controller: business, decoration: const InputDecoration(labelText: 'Business name')),
            const SizedBox(height: 10),
            TextField(controller: phone, decoration: const InputDecoration(labelText: 'Phone')),
            const SizedBox(height: 10),
            TextField(controller: address, decoration: const InputDecoration(labelText: 'Business address'), maxLines: 2),
            const SizedBox(height: 10),
            ValueListenableBuilder<String>(
              valueListenable: currency,
              builder: (context, value, _) => DropdownButtonFormField<String>(
                initialValue: value,
                decoration: const InputDecoration(labelText: 'Default currency'),
                items: const ['USD', 'PKR', 'EUR', 'GBP', 'SAR', 'AED', 'CAD', 'AUD']
                    .map((code) => DropdownMenuItem(value: code, child: Text(code))).toList(),
                onChanged: (next) { if (next != null) currency.value = next; },
              ),
            ),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')),
          FilledButton(
            onPressed: () async {
              await _db.updateProfile({
                'name': name.text.trim(),
                'businessName': business.text.trim(),
                'phone': phone.text.trim(),
                'address': address.text.trim(),
                'defaultCurrency': currency.value,
              });
              if (dialogContext.mounted) Navigator.pop(dialogContext);
            },
            child: const Text('Save profile'),
          ),
        ],
      ),
    );
    name.dispose(); business.dispose(); phone.dispose(); address.dispose(); currency.dispose();
  }

  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sign out?'),
        content: const Text('You can sign back in at any time.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Sign out')),
        ],
      ),
    );
    if (confirmed == true) await _auth.signOut();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(children: [
          Container(
            height: 33,
            width: 33,
            decoration: BoxDecoration(color: AppTheme.navy, borderRadius: BorderRadius.circular(10)),
            child: const Icon(Icons.receipt_long_rounded, color: Colors.white, size: 18),
          ),
          const SizedBox(width: 10),
          Text(_titles[_index]),
        ]),
        actions: [
          IconButton(tooltip: 'Business profile', onPressed: _profile, icon: const Icon(Icons.storefront_outlined)),
          IconButton(tooltip: 'Sign out', onPressed: _logout, icon: const Icon(Icons.logout_rounded)),
          const SizedBox(width: 6),
        ],
      ),
      body: IndexedStack(index: _index, children: _pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (value) => setState(() => _index = value),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.dashboard_outlined), selectedIcon: Icon(Icons.dashboard_rounded), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.people_outline), selectedIcon: Icon(Icons.people), label: 'Clients'),
          NavigationDestination(icon: Icon(Icons.work_outline), selectedIcon: Icon(Icons.work), label: 'Projects'),
          NavigationDestination(icon: Icon(Icons.timer_outlined), selectedIcon: Icon(Icons.timer), label: 'Time'),
          NavigationDestination(icon: Icon(Icons.receipt_long_outlined), selectedIcon: Icon(Icons.receipt_long), label: 'Invoices'),
        ],
      ),
    );
  }
}
