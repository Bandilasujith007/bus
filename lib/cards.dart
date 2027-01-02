import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'auth.dart';

/// Details of one person, used in profiles and the admin lists.
class PersonCard extends StatelessWidget {
  const PersonCard({super.key, required this.data, required this.role});
  final Map<String, dynamic> data;
  final String role;

  Widget row(IconData icon, String label, Object? value) {
    final text = '${value ?? ''}'.trim();
    return ListTile(
      dense: true,
      leading: Icon(icon, color: const Color(0xFF3B82F6)),
      title: Text(text.isEmpty ? 'Not added' : text),
      subtitle: Text(label),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Column(children: [
          ListTile(
            leading: const CircleAvatar(child: Icon(Icons.person)),
            title: Text('${data['name'] ?? 'No name'}',
                style: const TextStyle(
                    fontSize: 18, fontWeight: FontWeight.bold)),
            subtitle: Text(role == 'driver'
                ? 'Driver'
                : role == 'admin'
                    ? 'Administrator'
                    : 'Student'),
          ),
          const Divider(),
          row(Icons.badge_outlined, 'ID', data['collegeId']),
          row(Icons.phone_outlined, 'Phone', data['phone']),
          row(Icons.mail_outline, 'Email', data['email']),
          if (role == 'driver')
            row(Icons.directions_bus, 'Assigned bus', 'College Bus'),
        ]),
      ),
    );
  }
}

/// Own profile for the driver and admin.
class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key, required this.account});
  final String account;

  Future<void> edit(BuildContext context, Map<String, dynamic> data) async {
    final user = FirebaseAuth.instance.currentUser!;
    const labels = {'name': 'Name', 'collegeId': 'ID', 'phone': 'Phone'};
    final inputs = {
      for (final key in labels.keys)
        key: TextEditingController(text: '${data[key] ?? ''}'),
    };
    final save = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Edit profile'),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            for (final key in labels.keys)
              TextField(
                  controller: inputs[key],
                  decoration: InputDecoration(labelText: labels[key])),
          ]),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialog, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(dialog, true),
              child: const Text('Save')),
        ],
      ),
    );
    if (save != true) return;
    try {
      await FirebaseFirestore.instance.collection('users').doc(user.uid).update(
          {for (final key in labels.keys) key: inputs[key]!.text.trim()});
    } on FirebaseException catch (e) {
      if (context.mounted) showError(context, e.message ?? 'Save failed');
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser!;
    return StreamBuilder(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .snapshots(),
      builder: (context, snapshot) {
        final data = <String, dynamic>{...?snapshot.data?.data()};
        data['email'] = user.email;
        return SafeArea(
          child: ListView(padding: const EdgeInsets.all(16), children: [
            PersonCard(data: data, role: account.toLowerCase()),
            FilledButton.icon(
                onPressed: () => edit(context, data),
                icon: const Icon(Icons.edit),
                label: const Text('Edit profile')),
            const SizedBox(height: 8),
            OutlinedButton.icon(
                onPressed: () => logOut(context),
                icon: const Icon(Icons.logout),
                label: const Text('Log out')),
          ]),
        );
      },
    );
  }
}