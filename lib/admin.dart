import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';

import 'auth.dart';
import 'driver.dart';
import 'manage.dart';
import 'stops.dart';

// Admin-specific design tokens and helpers.
// Private names prevent conflicts with helpers in other files.
const Color _adminGreen = Color(0xFF16A34A);
const Color _adminMuted = Color(0xFF71717A);
const Color _adminBorder = Color(0xFFE4E4E7);
const Color _adminSoft = Color(0xFFEFF6FF);

class AdminHome extends StatefulWidget {
  const AdminHome({super.key});

  @override
  State<AdminHome> createState() => _AdminHomeState();
}

class _AdminHomeState extends State<AdminHome> {
  int tab = 0;

  late final Stream<QuerySnapshot<Map<String, dynamic>>> users =
      FirebaseFirestore.instance.collection('users').snapshots();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: pageColor,
      appBar: AppBar(
        title: const Text('Admin'),
        actions: [
          IconButton(
            tooltip: 'Admin profile',
            icon: const Icon(Icons.person_outline),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => Scaffold(
                    appBar: AppBar(title: const Text('Profile')),
                    body: const ProfileView(account: 'Admin'),
                  ),
                ),
              );
            },
          ),
        ],
      ),
      body: IndexedStack(
        index: tab,
        children: [
          _dashboard(),
          const FleetScreen(),
          const PeopleList(
            key: ValueKey('driver'),
            role: 'driver',
          ),
          _routes(),
          const PeopleList(
            key: ValueKey('student'),
            role: 'student',
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        backgroundColor: Colors.white,
        indicatorColor: _adminSoft,
        selectedIndex: tab,
        onDestinationSelected: (index) {
          setState(() => tab = index);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.directions_bus_outlined),
            selectedIcon: Icon(Icons.directions_bus),
            label: 'Buses',
          ),
          NavigationDestination(
            icon: Icon(Icons.group_outlined),
            selectedIcon: Icon(Icons.group),
            label: 'Drivers',
          ),
          NavigationDestination(
            icon: Icon(Icons.route_outlined),
            selectedIcon: Icon(Icons.route),
            label: 'Routes',
          ),
          NavigationDestination(
            icon: Icon(Icons.school_outlined),
            selectedIcon: Icon(Icons.school),
            label: 'Students',
          ),
        ],
      ),
    );
  }

  Widget _dashboard() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: users,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return _adminError(
            'Unable to load the transport overview.',
          );
        }

        final docs = snapshot.data?.docs ?? [];

        int countRole(String role) {
          return docs.where((doc) {
            return doc.data()['role'] == role;
          }).length;
        }

        return _adminPage(
          'Transport overview',
          'College bus system',
          [
            Row(
              children: [
                Expanded(
                  child: _adminMetric('Total buses', '1'),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _adminMetric('Routes', '1'),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _adminMetric(
                    'Drivers',
                    '${countRole('driver')}',
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _adminMetric(
                    'Students',
                    '${countRole('student')}',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            const Text(
              'Bus tracking status',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 10),
            _adminCard(
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _adminTile(
                    Icons.directions_bus_outlined,
                    'College Bus',
                    'Live tracking is not connected yet',
                    trailing: _adminStatus(
                      'Not connected',
                      _adminMuted,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Bus and route totals are currently sample values. '
                    'Connect the bus collection to display live fleet data.',
                    style: TextStyle(
                      color: _adminMuted,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buses() {
    return _adminPage(
      'Bus management',
      'Fleet overview',
      [
        _adminCard(
          _adminTile(
            Icons.directions_bus_outlined,
            'College Bus',
            '${stops.first.name} → ${stops.last.name}',
            trailing: _adminStatus(
              'Sample bus',
              _adminMuted,
            ),
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          'Bus details are currently static. Firestore bus management '
          'can be connected in a later step.',
          style: TextStyle(
            color: _adminMuted,
            fontSize: 13,
          ),
        ),
      ],
    );
  }

  Widget _routes() {
    return _adminPage(
      'Route management',
      '${stops.length} scheduled stops',
      [
        _adminCard(
          Column(
            children: [
              for (int i = 0; i < stops.length; i++)
                _adminStopRow(
                  stops[i],
                  isLast: i == stops.length - 1,
                ),
            ],
          ),
        ),
      ],
    );
  }
}

// -----------------------------------------------------------------------------
// People list: drivers and students
// -----------------------------------------------------------------------------

class PeopleList extends StatefulWidget {
  const PeopleList({
    super.key,
    required this.role,
  });

  final String role;

  @override
  State<PeopleList> createState() => _PeopleListState();
}

class _PeopleListState extends State<PeopleList> {
  String query = '';

  late final Stream<QuerySnapshot<Map<String, dynamic>>> people =
      FirebaseFirestore.instance
          .collection('users')
          .where('role', isEqualTo: widget.role)
          .snapshots();

  @override
  Widget build(BuildContext context) {
    final isDriver = widget.role == 'driver';

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: people,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        if (snapshot.hasError) {
          return _adminError(
            'Unable to load ${isDriver ? 'drivers' : 'students'}.',
          );
        }

        final all = snapshot.data?.docs ?? [];

        final filtered = all.where((doc) {
          final data = doc.data();

          final name = (data['name'] ?? '').toString();
          final collegeId = (data['collegeId'] ?? '').toString();
          final searchText = '$name $collegeId'.toLowerCase();

          return searchText.contains(query.trim().toLowerCase());
        }).toList();

        return _adminPage(
          isDriver ? 'Driver management' : 'Student management',
          '${all.length} registered',
          [
            TextField(
              onChanged: (value) {
                setState(() => query = value);
              },
              decoration: InputDecoration(
                hintText: 'Search name or ID',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(
                    color: _adminBorder,
                  ),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(
                    color: _adminBorder,
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(
                    color: blue,
                    width: 1.5,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            if (filtered.isEmpty)
              _adminEmptyState(
                query.isEmpty
                    ? 'No ${isDriver ? 'drivers' : 'students'} registered yet.'
                    : 'No matching results found.',
              )
            else
              for (final doc in filtered)
                _adminPersonCard(doc.data()),
          ],
        );
      },
    );
  }

  Widget _adminPersonCard(Map<String, dynamic> data) {
    final name = (data['name'] ?? 'No name').toString();
    final collegeId = (data['collegeId'] ?? 'No ID').toString();
    final phone = (data['phone'] ?? 'No phone number').toString();

    return _adminCard(
      _adminTile(
        Icons.person_outline,
        name,
        '$collegeId · $phone',
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Admin-only reusable UI components
// -----------------------------------------------------------------------------

Widget _adminPage(
  String title,
  String subtitle,
  List<Widget> children,
) {
  return SafeArea(
    child: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: const TextStyle(
            color: _adminMuted,
            fontSize: 13,
          ),
        ),
        const SizedBox(height: 20),
        ...children,
      ],
    ),
  );
}

Widget _adminCard(Widget child) {
  return Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
    margin: const EdgeInsets.only(bottom: 10),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: _adminBorder),
    ),
    child: child,
  );
}

Widget _adminMetric(String title, String value) {
  return _adminCard(
    Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: _adminMuted,
            fontSize: 13,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          value,
          style: const TextStyle(
            fontSize: 25,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    ),
  );
}

Widget _adminTile(
  IconData icon,
  String title,
  String subtitle, {
  Widget? trailing,
}) {
  return Row(
    children: [
      Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: _adminSoft,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(
          icon,
          color: blue,
          size: 21,
        ),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: const TextStyle(
                color: _adminMuted,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
      if (trailing != null) ...[
        const SizedBox(width: 8),
        trailing,
      ],
    ],
  );
}

Widget _adminStatus(String text, Color color) {
  return Container(
    padding: const EdgeInsets.symmetric(
      horizontal: 9,
      vertical: 6,
    ),
    decoration: BoxDecoration(
      color: color.withOpacity(0.10),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      text,
      style: TextStyle(
        color: color,
        fontSize: 11,
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}

Widget _adminStopRow(
  Stop stop, {
  required bool isLast,
}) {
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 9),
    child: Row(
      children: [
        Column(
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: const BoxDecoration(
                color: blue,
                shape: BoxShape.circle,
              ),
            ),
            if (!isLast)
              Container(
                width: 2,
                height: 27,
                color: _adminBorder,
              ),
          ],
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            stop.name,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Text(
          stop.time,
          style: const TextStyle(
            color: _adminMuted,
            fontSize: 12,
          ),
        ),
      ],
    ),
  );
}

Widget _adminEmptyState(String message) {
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 40),
    child: Column(
      children: [
        const Icon(
          Icons.search_off,
          size: 38,
          color: _adminMuted,
        ),
        const SizedBox(height: 12),
        Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: _adminMuted,
            fontSize: 14,
          ),
        ),
      ],
    ),
  );
}

Widget _adminError(String message) {
  return Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.error_outline,
            color: Colors.red,
            size: 36,
          ),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    ),
  );
}