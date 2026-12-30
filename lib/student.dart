import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'auth.dart';
import 'stops.dart';

const soft = Color(0xFFE8F1FC);
const line = Color(0xFFE2E8F0);
const figures = [FontFeature.tabularFigures()];

Widget card(Widget child, {Color color = Colors.white}) => Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
          color: color,
          border: Border.all(color: line),
          borderRadius: BorderRadius.circular(16)),
      child: Material(type: MaterialType.transparency, child: child),
    );

Widget metric(String label, String value) => Expanded(
      child: card(Column(children: [
        FittedBox(
            child: Text(value,
                style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    fontFeatures: figures))),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
      ])),
    );

Widget heading(String text) => Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(text,
          style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
    );

Widget stopRow(Stop s, {bool highlight = false}) => ListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      leading: Icon(highlight ? Icons.radio_button_checked : Icons.circle,
          size: highlight ? 20 : 10, color: blue),
      title: Text(s.name,
          style: TextStyle(
              fontWeight: highlight ? FontWeight.bold : FontWeight.normal)),
      trailing: Text(s.time, style: const TextStyle(fontFeatures: figures)),
    );

class StudentHome extends StatefulWidget {
  const StudentHome({super.key});

  @override
  State<StudentHome> createState() => _StudentHomeState();
}

class _StudentHomeState extends State<StudentHome> {
  int tab = 0;
  final user = FirebaseAuth.instance.currentUser!;
  late final doc =
      FirebaseFirestore.instance.collection('users').doc(user.uid);

  void track() => Navigator.push(
      context, MaterialPageRoute(builder: (_) => const LiveTracking()));

  @override
  Widget build(BuildContext context) {
    return StreamBuilder(
      stream: doc.snapshots(),
      builder: (context, snapshot) {
        final data = snapshot.data?.data() ?? {};
        final name = (data['name'] ?? '') as String;
        return Scaffold(
          backgroundColor: pageColor,
          body: [
            () => home(name, data),
            activity,
            () => profile(name, data),
          ][tab](),
          bottomNavigationBar: NavigationBar(
            backgroundColor: Colors.white,
            indicatorColor: soft,
            selectedIndex: tab,
            onDestinationSelected: (i) => setState(() => tab = i),
            destinations: const [
              NavigationDestination(icon: Icon(Icons.home_outlined), label: 'Home'),
              NavigationDestination(icon: Icon(Icons.notifications_none), label: 'Activity'),
              NavigationDestination(icon: Icon(Icons.person_outline), label: 'Profile'),
            ],
          ),
        );
      },
    );
  }

  Widget home(String name, Map<String, dynamic> data) {
    final next = nextStop();
    final mine = stops.firstWhere((s) => s.name == data['stop'],
        orElse: () => stops.first);
    final now = DateTime.now();
    final left = mine.hour * 60 + mine.minute - now.hour * 60 - now.minute;
    return SafeArea(
      child: ListView(padding: const EdgeInsets.all(18), children: [
        heading('Hi, $name'),
        card(
          color: blue,
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Next scheduled stop',
                style: TextStyle(color: Colors.white70)),
            const SizedBox(height: 8),
            Text(next.name,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold)),
            Text(next.time,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 36,
                    fontWeight: FontWeight.bold,
                    fontFeatures: figures)),
          ]),
        ),
        Row(children: [
          metric('Scheduled', mine.time),
          const SizedBox(width: 8),
          metric('Minutes left', left < 0 ? 'Passed' : '$left'),
          const SizedBox(width: 8),
          metric('Stop no.', '${stops.indexOf(mine) + 1}'),
        ]),
        card(Row(children: [
          const Text('Your stop'),
          const SizedBox(width: 12),
          Expanded(
            child: DropdownButton<String>(
              isExpanded: true,
              underline: const SizedBox(),
              value: mine.name,
              items: [
                for (final s in stops)
                  DropdownMenuItem(value: s.name, child: Text(s.name)),
              ],
              onChanged: (value) async {
                try {
                  await doc.update({'stop': value});
                } on FirebaseException catch (e) {
                  if (mounted) showError(context, e.message ?? 'Save failed');
                }
              },
            ),
          ),
        ])),
        mainButton('View route', track),
        const SizedBox(height: 12),
        card(Column(children: [
          for (final s in stops) stopRow(s, highlight: s == mine),
        ])),
      ]),
    );
  }

  Widget activity() => SafeArea(
        child: ListView(padding: const EdgeInsets.all(18), children: [
          heading('Activity'),
          card(Column(children: [
            stopRow(stops.first),
            stopRow(stops.last),
          ])),
          const Text('Live trip alerts will appear here once tracking is added.',
              style: TextStyle(color: Colors.grey)),
        ]),
      );

  Widget profile(String name, Map<String, dynamic> data) {
    final initials = name
        .split(' ')
        .where((w) => w.isNotEmpty)
        .take(2)
        .map((w) => w[0].toUpperCase())
        .join();
    Widget row(IconData icon, String label, Object? value) => ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
                color: soft, borderRadius: BorderRadius.circular(12)),
            child: Icon(icon, color: blue),
          ),
          title: Text(label,
              style: const TextStyle(fontSize: 12, color: Colors.grey)),
          subtitle: Text('${value ?? 'Not added'}',
              style: const TextStyle(
                  fontWeight: FontWeight.bold, color: Colors.black87)),
        );
    Widget button(IconData icon, String text, Color color, Color background,
            VoidCallback onPressed) =>
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: FilledButton.icon(
            onPressed: onPressed,
            icon: Icon(icon),
            label: Text(text),
            style: FilledButton.styleFrom(
              foregroundColor: color,
              backgroundColor: background,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
          ),
        );

    return SafeArea(
      child: ListView(padding: const EdgeInsets.all(16), children: [
        const Text('Profile',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
        const Text('Student account', style: TextStyle(color: Colors.grey)),
        const SizedBox(height: 16),
        Center(
          child: CircleAvatar(
              radius: 40,
              backgroundColor: blue,
              child: Text(initials,
                  style: const TextStyle(color: Colors.white, fontSize: 24))),
        ),
        const SizedBox(height: 8),
        Text(name,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        Text('${data['course'] ?? ''}',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.grey)),
        const SizedBox(height: 16),
        card(Column(children: [
          row(Icons.person_outline, 'Student ID', data['collegeId']),
          row(Icons.mail_outline, 'Email', user.email),
          row(Icons.phone_outlined, 'Phone', data['phone']),
          row(Icons.directions_bus_outlined, 'Assigned bus / route',
              'College Bus'),
        ])),
        button(Icons.edit_outlined, 'Edit profile', blue, soft,
            () => editProfile(data)),
        button(Icons.verified_user_outlined, 'Change password', Colors.black87,
            Colors.white, () async {
          await FirebaseAuth.instance
              .sendPasswordResetEmail(email: user.email!);
          if (mounted) showError(context, 'Password reset email sent');
        }),
        button(Icons.logout, 'Log out', Colors.red, const Color(0xFFFDECEC),
            () async {
          await FirebaseAuth.instance.signOut();
          if (!mounted) return;
          Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(builder: (_) => const LoginScreen()),
              (route) => false);
        }),
      ]),
    );
  }

  Future<void> editProfile(Map<String, dynamic> data) async {
    const labels = {
      'name': 'Name',
      'collegeId': 'Student ID',
      'course': 'Course / Branch',
      'phone': 'Phone',
    };
    final inputs = {
      for (final key in labels.keys)
        key: TextEditingController(text: data[key]),
    };
    await showDialog(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Edit profile'),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            for (final key in labels.keys)
              field(labels[key]!, Icons.edit_outlined,
                  controller: inputs[key]),
          ]),
        ),
        actions: [
          TextButton(
            onPressed: () async {
              Navigator.pop(dialog);
              try {
                await doc.set({
                  for (final key in labels.keys) key: inputs[key]!.text.trim(),
                  // Older accounts have no saved record yet
                  if (data.isEmpty) 'role': 'student',
                  if (data.isEmpty) 'email': user.email,
                }, SetOptions(merge: true));
              } on FirebaseException catch (e) {
                if (mounted) showError(context, e.message ?? 'Save failed');
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}

class LiveTracking extends StatelessWidget {
  const LiveTracking({super.key});

  @override
  Widget build(BuildContext context) {
    final points = [
      for (final s in stops)
        if (s.position != null) s.position!,
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('Bus route')),
      body: Column(children: [
        Expanded(
          child: FlutterMap(
            options: const MapOptions(
                initialCenter: LatLng(14.47, 78.82), initialZoom: 13),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.ysrafu.bustracking',
              ),
              if (points.length > 1)
                PolylineLayer(polylines: [
                  Polyline(points: points, strokeWidth: 4, color: blue),
                ]),
              MarkerLayer(markers: [
                for (final p in points)
                  Marker(
                      point: p,
                      child: const Icon(Icons.location_on, color: blue)),
              ]),
              const SimpleAttributionWidget(
                  source: Text('OpenStreetMap contributors')),
            ],
          ),
        ),
        Expanded(
          child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              children: [for (final s in stops) stopRow(s)]),
        ),
      ]),
    );
  }
}