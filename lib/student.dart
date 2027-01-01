
import 'dart:ui' show FontFeature;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import 'auth.dart';
import 'stops.dart';

// ============================================================
// DESIGN TOKENS
// ============================================================

const Color _blue = Color(0xFF2563EB);
const Color _yellow = Color(0xFFFFC107);
const Color _softBlue = Color(0xFFEFF6FF);
const Color _line = Color(0xFFE4E4E7);
const Color _page = Color(0xFFFAFAFA);
const Color _primaryText = Color(0xFF09090B);
const Color _secondaryText = Color(0xFF71717A);

const List<FontFeature> _figures = [
  FontFeature.tabularFigures(),
];

// ============================================================
// REUSABLE WIDGETS
// ============================================================

Widget _card(
  Widget child, {
  Color color = Colors.white,
  EdgeInsetsGeometry padding = const EdgeInsets.all(16),
}) {
  return Container(
    margin: const EdgeInsets.only(bottom: 12),
    padding: padding,
    decoration: BoxDecoration(
      color: color,
      border: Border.all(color: _line),
      borderRadius: BorderRadius.circular(16),
    ),
    child: child,
  );
}

Widget _heading(String title, {String? subtitle}) {
  return Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 25,
            fontWeight: FontWeight.bold,
            color: _primaryText,
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: const TextStyle(
              fontSize: 13,
              color: _secondaryText,
            ),
          ),
        ],
      ],
    ),
  );
}

Widget _metric(String label, String value, {IconData? icon}) {
  return Expanded(
    child: _card(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 18, color: _blue),
            const SizedBox(height: 8),
          ],
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
                color: _primaryText,
                fontFeatures: _figures,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              color: _secondaryText,
            ),
          ),
        ],
      ),
    ),
  );
}

Widget _stopRow(
  Stop stop, {
  bool highlight = false,
}) {
  return ListTile(
    dense: true,
    contentPadding: EdgeInsets.zero,
    leading: Icon(
      highlight ? Icons.radio_button_checked : Icons.circle,
      size: highlight ? 20 : 10,
      color: highlight ? _blue : _secondaryText,
    ),
    title: Text(
      stop.name,
      style: TextStyle(
        fontSize: 14,
        fontWeight: highlight ? FontWeight.bold : FontWeight.normal,
        color: _primaryText,
      ),
    ),
    trailing: Text(
      stop.time,
      style: const TextStyle(
        fontSize: 12,
        color: _secondaryText,
        fontFeatures: _figures,
      ),
    ),
  );
}

Widget _loadingScreen() {
  return const Scaffold(
    backgroundColor: _page,
    body: Center(
      child: CircularProgressIndicator(color: _blue),
    ),
  );
}

Widget _errorScreen(String message, VoidCallback retry) {
  return Scaffold(
    backgroundColor: _page,
    body: Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_off_outlined,
              size: 48,
              color: _secondaryText,
            ),
            const SizedBox(height: 16),
            const Text(
              'Unable to load your dashboard',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: _secondaryText),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: retry,
              icon: const Icon(Icons.refresh),
              label: const Text('Try again'),
            ),
          ],
        ),
      ),
    ),
  );
}

// ============================================================
// STUDENT HOME
// ============================================================

class StudentHome extends StatefulWidget {
  const StudentHome({super.key});

  @override
  State<StudentHome> createState() => _StudentHomeState();
}

class _StudentHomeState extends State<StudentHome> {
  int _tab = 0;

  late final User? _user = FirebaseAuth.instance.currentUser;

  late final DocumentReference<Map<String, dynamic>>? _userDoc =
      _user == null
          ? null
          : FirebaseFirestore.instance
              .collection('users')
              .doc(_user!.uid);

  @override
  Widget build(BuildContext context) {
    // Protect against an expired or missing login session.
    if (_user == null || _userDoc == null) {
      return const LoginScreen();
    }

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: _userDoc!.snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return _loadingScreen();
        }

        if (snapshot.hasError) {
          return _errorScreen(
            'Please check your internet connection and try again.',
            () => setState(() {}),
          );
        }

        if (!snapshot.hasData || !snapshot.data!.exists) {
          return _errorScreen(
            'Your student profile could not be found.',
            () => setState(() {}),
          );
        }

        final data = snapshot.data!.data() ?? {};

        // Do not allow a different account role into the student screen.
        if (data['role'] != 'student') {
          return _errorScreen(
            'This account is not registered as a student account.',
            () async {
              await FirebaseAuth.instance.signOut();
              if (!mounted) return;

              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(
                  builder: (_) => const LoginScreen(),
                ),
                (route) => false,
              );
            },
          );
        }

        final name = _string(data['name'], fallback: 'Student');

        return Scaffold(
          backgroundColor: _page,
          body: IndexedStack(
            index: _tab,
            children: [
              _home(name, data),
              _activity(),
              _profile(name, data),
            ],
          ),
          bottomNavigationBar: NavigationBar(
            backgroundColor: Colors.white,
            indicatorColor: _softBlue,
            selectedIndex: _tab,
            onDestinationSelected: (index) {
              setState(() => _tab = index);
            },
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home),
                label: 'Home',
              ),
              NavigationDestination(
                icon: Icon(Icons.notifications_none),
                selectedIcon: Icon(Icons.notifications),
                label: 'Activity',
              ),
              NavigationDestination(
                icon: Icon(Icons.person_outline),
                selectedIcon: Icon(Icons.person),
                label: 'Profile',
              ),
            ],
          ),
        );
      },
    );
  }

  // ==========================================================
  // HOME DASHBOARD
  // ==========================================================

  Widget _home(String name, Map<String, dynamic> data) {
    final selectedStopName = _string(data['stop']);
    final mine = stops.firstWhere(
      (stop) => stop.name == selectedStopName,
      orElse: () => stops.first,
    );

    final now = DateTime.now();
    final currentMinutes = now.hour * 60 + now.minute;
    final selectedMinutes = mine.hour * 60 + mine.minute;
    final difference = selectedMinutes - currentMinutes;

    final next = _nextScheduledStop(currentMinutes);

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 22, 18, 24),
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'YSRAFU BUS TRACKER',
                      style: TextStyle(
                        color: _blue,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      'Hi, $name',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 25,
                        fontWeight: FontWeight.bold,
                        color: _primaryText,
                      ),
                    ),
                    const SizedBox(height: 3),
                    const Text(
                      'Your daily college journey',
                      style: TextStyle(
                        fontSize: 13,
                        color: _secondaryText,
                      ),
                    ),
                  ],
                ),
              ),
              CircleAvatar(
                radius: 23,
                backgroundColor: _softBlue,
                child: Text(
                  _initials(name),
                  style: const TextStyle(
                    color: _blue,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 22),

          // Next scheduled stop card.
          _card(
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(
                      Icons.location_on_outlined,
                      color: Colors.white70,
                      size: 19,
                    ),
                    SizedBox(width: 6),
                    Text(
                      'NEXT SCHEDULED STOP',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.white70,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  next?.name ?? 'No more stops today',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  next?.time ?? 'Check the next scheduled service',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 30,
                    fontWeight: FontWeight.bold,
                    fontFeatures: _figures,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Scheduled timetable — actual arrival may vary.',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
            color: _blue,
          ),

          const SizedBox(height: 8),

          // Student's pickup information.
          _heading(
            'Your journey',
            subtitle: 'Your selected pickup point and schedule',
          ),

          Row(
            children: [
              _metric(
                'Pickup time',
                mine.time,
                icon: Icons.schedule_outlined,
              ),
              const SizedBox(width: 8),
              _metric(
                'Time difference',
                difference < 0 ? 'Passed' : '$difference min',
                icon: Icons.timer_outlined,
              ),
              const SizedBox(width: 8),
              _metric(
                'Stop number',
                '${stops.indexOf(mine) + 1}',
                icon: Icons.pin_drop_outlined,
              ),
            ],
          ),

          // Pickup stop selector.
          _card(
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Your pickup point',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 5),
                const Text(
                  'Choose the stop where you board the bus.',
                  style: TextStyle(
                    color: _secondaryText,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: mine.name,
                  isExpanded: true,
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: _page,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: _line),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: _line),
                    ),
                  ),
                  items: [
                    for (final stop in stops)
                      DropdownMenuItem<String>(
                        value: stop.name,
                        child: Text(
                          stop.name,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (value) async {
                    if (value == null || value == mine.name) return;

                    try {
                      await _userDoc!.update({'stop': value});
                      if (mounted) {
                        showError(context, 'Pickup point updated.');
                      }
                    } on FirebaseException catch (error) {
                      if (mounted) {
                        showError(
                          context,
                          error.message ?? 'Unable to update pickup point.',
                        );
                      }
                    } catch (_) {
                      if (mounted) {
                        showError(context, 'Something went wrong.');
                      }
                    }
                  },
                ),
              ],
            ),
          ),

          const SizedBox(height: 6),

          // Route button.
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _openTracking,
              icon: const Icon(Icons.map_outlined),
              label: const Text('View bus route'),
              style: FilledButton.styleFrom(
                backgroundColor: _blue,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),

          const SizedBox(height: 24),

          _heading(
            'Route stops',
            subtitle: '${stops.length} scheduled pickup points',
          ),

          _card(
            Column(
              children: [
                for (int i = 0; i < stops.length; i++) ...[
                  _stopRow(
                    stops[i],
                    highlight: stops[i].name == mine.name,
                  ),
                  if (i != stops.length - 1)
                    const Divider(height: 1, color: _line),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Stop? _nextScheduledStop(int currentMinutes) {
    for (final stop in stops) {
      final stopMinutes = stop.hour * 60 + stop.minute;

      if (stopMinutes >= currentMinutes) {
        return stop;
      }
    }

    return null;
  }

  // ==========================================================
  // ACTIVITY
  // ==========================================================

  Widget _activity() {
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          _heading(
            'Activity',
            subtitle: 'Updates about your college bus journey',
          ),
          _card(
            const Column(
              children: [
                Icon(
                  Icons.notifications_none,
                  size: 42,
                  color: _secondaryText,
                ),
                SizedBox(height: 12),
                Text(
                  'No notifications yet',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                SizedBox(height: 5),
                Text(
                  'Bus arrival alerts and trip notifications will appear here when notification services are connected.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: _secondaryText,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================================
  // PROFILE
  // ==========================================================

  Widget _profile(String name, Map<String, dynamic> data) {
    final course = _string(data['course'], fallback: 'Not added');
    final collegeId = _string(data['collegeId'], fallback: 'Not added');
    final phone = _string(data['phone'], fallback: 'Not added');
    final email = _user?.email ?? 'Not available';

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          _heading(
            'My profile',
            subtitle: 'Manage your student account',
          ),

          Center(
            child: CircleAvatar(
              radius: 42,
              backgroundColor: _softBlue,
              child: Text(
                _initials(name),
                style: const TextStyle(
                  color: _blue,
                  fontSize: 25,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),

          const SizedBox(height: 12),

          Text(
            name,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.bold,
              color: _primaryText,
            ),
          ),

          const SizedBox(height: 4),

          Text(
            course,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: _secondaryText,
              fontSize: 13,
            ),
          ),

          const SizedBox(height: 24),

          _card(
            Column(
              children: [
                _profileRow(
                  Icons.badge_outlined,
                  'Student ID',
                  collegeId,
                ),
                const Divider(color: _line),
                _profileRow(
                  Icons.mail_outline,
                  'Email address',
                  email,
                ),
                const Divider(color: _line),
                _profileRow(
                  Icons.phone_outlined,
                  'Phone number',
                  phone,
                ),
                const Divider(color: _line),
                _profileRow(
                  Icons.directions_bus_outlined,
                  'Pickup point',
                  _string(data['stop'], fallback: 'Not selected'),
                ),
              ],
            ),
          ),

          const SizedBox(height: 8),

          _profileButton(
            icon: Icons.edit_outlined,
            title: 'Edit profile',
            onPressed: () => _editProfile(data),
          ),

          _profileButton(
            icon: Icons.lock_reset_outlined,
            title: 'Reset password',
            onPressed: _resetPassword,
          ),

          _profileButton(
            icon: Icons.logout,
            title: 'Log out',
            foreground: const Color(0xFFDC2626),
            background: const Color(0xFFFEF2F2),
            onPressed: _logout,
          ),

          const SizedBox(height: 16),

          const Center(
            child: Text(
              'YSRAFU College Bus Tracker',
              style: TextStyle(
                color: _secondaryText,
                fontSize: 11,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _profileRow(
    IconData icon,
    String title,
    String value,
  ) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: _softBlue,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: _blue, size: 20),
      ),
      title: Text(
        title,
        style: const TextStyle(
          color: _secondaryText,
          fontSize: 11,
        ),
      ),
      subtitle: Text(
        value,
        style: const TextStyle(
          color: _primaryText,
          fontWeight: FontWeight.w600,
          fontSize: 14,
        ),
      ),
    );
  }

  Widget _profileButton({
    required IconData icon,
    required String title,
    required VoidCallback onPressed,
    Color foreground = _primaryText,
    Color background = Colors.white,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: SizedBox(
        width: double.infinity,
        child: OutlinedButton.icon(
          onPressed: onPressed,
          icon: Icon(icon, color: foreground),
          label: Text(
            title,
            style: TextStyle(
              color: foreground,
              fontWeight: FontWeight.w600,
            ),
          ),
          style: OutlinedButton.styleFrom(
            backgroundColor: background,
            side: const BorderSide(color: _line),
            padding: const EdgeInsets.symmetric(vertical: 15),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
      ),
    );
  }

  // ==========================================================
  // EDIT PROFILE
  // ==========================================================

  Future<void> _editProfile(Map<String, dynamic> data) async {
    final labels = <String, String>{
      'name': 'Full name',
      'collegeId': 'Student ID',
      'course': 'Course / Branch',
      'phone': 'Phone number',
    };

    final controllers = <String, TextEditingController>{
      for (final key in labels.keys)
        key: TextEditingController(
          text: _string(data[key]),
        ),
    };

    try {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            title: const Text('Edit profile'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final entry in labels.entries) ...[
                    TextField(
                      controller: controllers[entry.key],
                      keyboardType: entry.key == 'phone'
                          ? TextInputType.phone
                          : TextInputType.text,
                      decoration: InputDecoration(
                        labelText: entry.value,
                        border: const OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () async {
                  final updated = <String, dynamic>{
                    for (final key in labels.keys)
                      key: controllers[key]!.text.trim(),
                  };

                  final phone = updated['phone'] as String;

                  if (phone.isNotEmpty &&
                      !RegExp(r'^\d{10}$').hasMatch(phone)) {
                    showError(
                      context,
                      'Enter a valid 10-digit phone number.',
                    );
                    return;
                  }

                  if ((updated['name'] as String).isEmpty) {
                    showError(context, 'Name cannot be empty.');
                    return;
                  }

                  try {
                    await _userDoc!.update(updated);

                    if (!mounted) return;

                    Navigator.pop(dialogContext);
                    showError(context, 'Profile updated successfully.');
                  } on FirebaseException catch (error) {
                    if (mounted) {
                      showError(
                        context,
                        error.message ?? 'Unable to save profile.',
                      );
                    }
                  } catch (_) {
                    if (mounted) {
                      showError(context, 'Something went wrong.');
                    }
                  }
                },
                child: const Text('Save changes'),
              ),
            ],
          );
        },
      );
    } finally {
      for (final controller in controllers.values) {
        controller.dispose();
      }
    }
  }

  // ==========================================================
  // PASSWORD RESET
  // ==========================================================

  Future<void> _resetPassword() async {
    final email = _user?.email;

    if (email == null || email.isEmpty) {
      showError(context, 'No email address is linked to this account.');
      return;
    }

    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email);

      if (!mounted) return;

      showError(context, 'Password reset email sent to $email.');
    } on FirebaseAuthException catch (error) {
      if (!mounted) return;

      showError(
        context,
        error.message ?? 'Unable to send password reset email.',
      );
    } catch (_) {
      if (!mounted) return;

      showError(context, 'Something went wrong.');
    }
  }

  // ==========================================================
  // LOGOUT
  // ==========================================================

  Future<void> _logout() async {
    try {
      await FirebaseAuth.instance.signOut();

      if (!mounted) return;

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (_) => const LoginScreen(),
        ),
        (route) => false,
      );
    } on FirebaseAuthException catch (error) {
      if (mounted) {
        showError(context, error.message ?? 'Unable to log out.');
      }
    } catch (_) {
      if (mounted) {
        showError(context, 'Unable to log out.');
      }
    }
  }

  // ==========================================================
  // ROUTE NAVIGATION
  // ==========================================================

  void _openTracking() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const LiveTracking(),
      ),
    );
  }
}

// ============================================================
// LIVE ROUTE MAP
// ============================================================

class LiveTracking extends StatelessWidget {
  const LiveTracking({super.key});

  @override
  Widget build(BuildContext context) {
    final points = <LatLng>[
      for (final stop in stops)
        if (stop.position != null) stop.position!,
    ];

    return Scaffold(
      backgroundColor: _page,
      appBar: AppBar(
        title: const Text(
          'Bus route',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        foregroundColor: _primaryText,
        elevation: 0,
      ),
      body: Column(
        children: [
          Expanded(
            flex: 5,
            child: points.isEmpty
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.map_outlined,
                            size: 50,
                            color: _secondaryText,
                          ),
                          SizedBox(height: 12),
                          Text(
                            'Route coordinates not available',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          SizedBox(height: 6),
                          Text(
                            'Add latitude and longitude to your stops to display the route.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: _secondaryText,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : FlutterMap(
                    options: MapOptions(
                      initialCenter: points.first,
                      initialZoom: 13,
                    ),
                    children: [
                      TileLayer(
                        urlTemplate:
                            'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName:
                            'com.ysrafu.bustracking',
                      ),

                      if (points.length > 1)
                        PolylineLayer(
                          polylines: [
                            Polyline(
                              points: points,
                              strokeWidth: 4,
                              color: _blue,
                            ),
                          ],
                        ),

                      MarkerLayer(
                        markers: [
                          for (int i = 0; i < points.length; i++)
                            Marker(
                              point: points[i],
                              width: 42,
                              height: 42,
                              child: const Icon(
                                Icons.location_on,
                                color: _blue,
                                size: 34,
                              ),
                            ),
                        ],
                      ),

                      const SimpleAttributionWidget(
                        source: Text('OpenStreetMap contributors'),
                      ),
                    ],
                  ),
          ),

          Expanded(
            flex: 4,
            child: Container(
              color: Colors.white,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.fromLTRB(18, 14, 18, 8),
                    child: Text(
                      'Scheduled route stops',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),

                  Expanded(
                    child: ListView.separated(
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      itemCount: stops.length,
                      separatorBuilder: (_, _) =>
                          const Divider(height: 1, color: _line),
                      itemBuilder: (context, index) {
                        return _stopRow(stops[index]);
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// HELPERS
// ============================================================

String _string(
  Object? value, {
  String fallback = '',
}) {
  if (value == null) return fallback;

  final result = value.toString().trim();

  return result.isEmpty ? fallback : result;
}

String _initials(String name) {
  final parts = name
      .trim()
      .split(RegExp(r'\s+'))
      .where((part) => part.isNotEmpty)
      .take(2);

  final result = parts
      .map((part) => part[0].toUpperCase())
      .join();

  return result.isEmpty ? 'S' : result;
}
