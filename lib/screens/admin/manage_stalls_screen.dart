import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';

class ManageStallsScreen extends StatelessWidget {
  const ManageStallsScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Manage stalls')),
    floatingActionButton: FloatingActionButton.extended(
      onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const StallFormScreen())),
      icon: const Icon(Icons.add), label: const Text('Add stall'),
    ),
    body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection('stalls').snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) return const Center(child: Text('Unable to load stalls.'));
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        final stalls = snapshot.data!.docs;
        if (stalls.isEmpty) return const Center(child: Text('No stalls yet. Add a stall to get started.'));
        return ListView.builder(itemCount: stalls.length, itemBuilder: (context, index) {
          final stall = stalls[index];
          return ListTile(
            title: Text(stall.data()['name']?.toString() ?? ''),
            subtitle: Text(stall.data()['description']?.toString() ?? ''),
            trailing: const Icon(Icons.edit),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => StallFormScreen(stall: stall))),
          );
        });
      },
    ),
  );
}

class StallFormScreen extends StatefulWidget {
  final QueryDocumentSnapshot<Map<String, dynamic>>? stall;
  const StallFormScreen({super.key, this.stall});
  @override
  State<StallFormScreen> createState() => _StallFormScreenState();
}

class _StallFormScreenState extends State<StallFormScreen> {
  final form = GlobalKey<FormState>();
  late final TextEditingController name;
  late final TextEditingController description;
  late String managerId;
  late bool isOpen;
  late bool isActive;
  bool saving = false;
  @override
  void initState() {
    super.initState();
    final data = widget.stall?.data();
    name = TextEditingController(text: data?['name'] ?? '');
    description = TextEditingController(text: data?['description'] ?? '');
    managerId = data?['managerId'] ?? '';
    isOpen = data?['isOpen'] == true;
    isActive = data?['isActive'] ?? true;
  }
  @override
  void dispose() { name.dispose(); description.dispose(); super.dispose(); }

  Future<void> save() async {
    if (!form.currentState!.validate()) return;
    setState(() => saving = true);
    try {
      final stalls = FirebaseFirestore.instance.collection('stalls');
      if (managerId.isNotEmpty && isActive) {
        final assigned = await stalls.where('managerId', isEqualTo: managerId).get();
        if (assigned.docs.any((doc) => doc.id != widget.stall?.id && doc.data()['isActive'] == true)) {
          throw StateError('This staff member already manages an active stall.');
        }
      }
      final data = {'name': name.text.trim(), 'description': description.text.trim(),
        'managerId': managerId, 'isOpen': isOpen, 'isActive': isActive};
      if (widget.stall == null) { await stalls.add(data); } else { await widget.stall!.reference.update(data); }
      if (mounted) Navigator.pop(context);
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Unable to save stall: $error')));
    } finally { if (mounted) setState(() => saving = false); }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.stall == null ? 'Add stall' : 'Edit stall')),
    body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection('users').where('role', isEqualTo: 'stall_staff').snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) return const Center(child: Text('Unable to load staff.'));
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        final staff = snapshot.data!.docs.where((doc) => doc.data()['isActive'] == true).toList();
        final assigned = staff.any((doc) => doc.id == managerId);
        return Form(key: form, child: ListView(padding: const EdgeInsets.all(20), children: [
          TextFormField(controller: name, decoration: const InputDecoration(labelText: 'Stall name'),
            validator: (v) => v == null || v.trim().isEmpty ? 'Enter a stall name.' : null),
          TextFormField(controller: description, decoration: const InputDecoration(labelText: 'Description')),
          DropdownButtonFormField<String>(initialValue: managerId,
            decoration: const InputDecoration(labelText: 'Assigned staff (optional)'),
            items: [const DropdownMenuItem(value: '', child: Text('Unassigned')),
              if (managerId.isNotEmpty && !assigned) DropdownMenuItem(value: managerId, child: const Text('Previously assigned staff (inactive or unavailable)')),
              ...staff.map((doc) => DropdownMenuItem(value: doc.id, child: Text(doc.data()['fullName']?.toString() ?? doc.id)))],
            onChanged: saving ? null : (value) => setState(() => managerId = value ?? '')),
          SwitchListTile(title: const Text('Open'), value: isOpen, onChanged: saving ? null : (v) => setState(() => isOpen = v)),
          SwitchListTile(title: const Text('Active'), value: isActive, onChanged: saving ? null : (v) => setState(() => isActive = v)),
          ElevatedButton(onPressed: saving ? null : save, child: Text(saving ? 'Saving...' : 'Save stall')),
        ]));
      },
    ),
  );
}
