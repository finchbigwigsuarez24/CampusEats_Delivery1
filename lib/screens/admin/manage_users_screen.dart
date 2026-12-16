import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';

class ManageUsersScreen extends StatelessWidget {
  const ManageUsersScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Manage user roles')),
    body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection('users').snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) return const Center(child: Text('Unable to load users.'));
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        final users = snapshot.data!.docs.where((doc) =>
          doc.data()['role'] == 'campus_user' || doc.data()['role'] == 'stall_staff').toList();
        if (users.isEmpty) return const Center(child: Text('No campus users or staff found.'));
        return ListView.builder(itemCount: users.length, itemBuilder: (context, index) {
          final doc = users[index];
          final data = doc.data();
          final staff = data['role'] == 'stall_staff';
          return ListTile(
            title: Text(data['fullName']?.toString() ?? 'User'),
            subtitle: Text('${data['email'] ?? ''} • ${staff ? 'Stall staff' : 'Campus user'}'),
            trailing: TextButton(
              onPressed: () async {
                final confirmed = await showDialog<bool>(
                  context: context,
                  builder: (dialogContext) => AlertDialog(
                    title: Text(staff ? 'Remove staff role?' : 'Make this user staff?'),
                    content: Text(staff
                        ? 'This user will no longer be able to manage stall products.'
                        : 'An administrator can assign this user to a stall.'),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
                      TextButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Confirm')),
                    ],
                  ),
                );
                if (confirmed != true || !context.mounted) return;
                try {
                  await doc.reference.update({'role': staff ? 'campus_user' : 'stall_staff'});
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('User role updated.')));
                  }
                } catch (_) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Unable to update role.')));
                  }
                }
              },
              child: Text(staff ? 'Remove staff role' : 'Make staff'),
            ),
          );
        });
      },
    ),
  );
}
