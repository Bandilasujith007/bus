import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

import 'auth.dart';
import 'live.dart';
import 'stops.dart';

// ============================================================
// SHARED DESIGN TOKENS
// ============================================================

const green = Color(0xFF16A34A);
const red = Color(0xFFDC2626);
const redSoft = Color(0xFFFEF0F0);
const muted = Color(0xFF64748B);
const driverCardBorder = Color(0xFFE4E4E7);

// ============================================================
// SHARED WIDGETS
// Used by driver.dart and admin.dart
// ============================================================

Widget iconTile(
  IconData icon, {
  Color color = blue,
  Color soft = const Color(0xFFEFF6FF),
}) {
  return Container(
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      color: soft,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Icon(icon, color: color),
  );
}

Widget statusChip(String text, Color color) {
  return Container(
    padding: const EdgeInsets.symmetric(
      horizontal: 10,
      vertical: 5,
    ),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(99),
    ),
    child: Text(
      text,
      style: TextStyle(
        color: color,
        fontSize: 11,
        fontWeight: FontWeight.bold,
      ),
    ),
  );
}

Widget tile(
  IconData icon,
  String title,
  String subtitle, {
  Widget? trailing,
}) {
  return ListTile(
    contentPadding: EdgeInsets.zero,
    leading: iconTile(icon),
    title: Text(
      title,
      style: const TextStyle(fontWeight: FontWeight.bold),
    ),
    subtitle: Text(
      subtitle,
      style: const TextStyle(
        fontSize: 12,
        color: muted,
      ),
    ),
    trailing: trailing,
  );
}

Widget card(
  Widget child, {
  Color color = Colors.white,
}) {
  return Container(
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: color,
      border: Border.all(color: driverCardBorder),
      borderRadius: BorderRadius.circular(16),
    ),
    child: child,
  );
}

Widget metric(String label, String value) {
  return Expanded(
    child: card(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: const TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              color: muted,
            ),
          ),
        ],
      ),
    ),
  );
}

Widget page(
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
            fontSize: 24,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: const TextStyle(
            color: muted,
            fontSize: 13,
          ),
        ),
        const SizedBox(height: 20),
        ...children,
      ],
    ),
  );
}

// ============================================================
// DRIVER PROFILE
// ============================================================

class ProfileView extends StatefulWidget {
  const ProfileView({
    super.key,
    required this.account,
  });

  final String account;

  @override
  State<ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends State<ProfileView> {
  late final User? user = FirebaseAuth.instance.currentUser;

  late final Future<DocumentSnapshot<Map<String, dynamic>>>? profileFuture =
      user == null
          ? null
          : FirebaseFirestore.instance
              .collection('users')
              .doc(user!.uid)
              .get();

  @override
  Widget build(BuildContext context) {
    if (user == null || profileFuture == null) {
      return page(
        'Profile',
        '${widget.account} account',
        [
          card(
            const Text('Your login session has expired. Please log in again.'),
          ),
          mainButton('Log in', () {
            Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(
                builder: (_) => const LoginScreen(),
              ),
              (route) => false,
            );
          }),
        ],
      );
    }

    return FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      future: profileFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(color: blue),
          );
        }

        if (snapshot.hasError) {
          return page(
            'Profile',
            '${widget.account} account',
            [
              const Text(
                'Unable to load your profile. Please try again.',
                style: TextStyle(color: muted),
              ),
            ],
          );
        }

        final data = snapshot.data?.data() ?? <String, dynamic>{};

        return page(
          'Profile',
          '${widget.account} account',
          [
            const Center(
              child: CircleAvatar(
                radius: 36,
                backgroundColor: blue,
                child: Icon(
                  Icons.person,
                  color: Colors.white,
                  size: 36,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              _safeText(data['name'], widget.account),
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 20),

            card(
              Column(
                children: [
                  tile(
                    Icons.badge_outlined,
                    'Account ID',
                    _safeText(data['collegeId'], 'Not added'),
                  ),
                  tile(
                    Icons.mail_outline,
                    'Email',
                    user!.email ?? 'Not added',
                  ),
                  tile(
                    Icons.phone_outlined,
                    'Phone',
                    _safeText(data['phone'], 'Not added'),
                  ),
                ],
              ),
            ),

            OutlinedButton.icon(
              onPressed: _resetPassword,
              icon: const Icon(Icons.lock_reset),
              label: const Text('Change password'),
            ),

            const SizedBox(height: 10),

            FilledButton.icon(
              onPressed: () => logOut(context),
              icon: const Icon(Icons.logout),
              label: const Text('Log out'),
              style: FilledButton.styleFrom(
                foregroundColor: red,
                backgroundColor: redSoft,
                padding: const EdgeInsets.symmetric(vertical: 15),
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _resetPassword() async {
    final email = user?.email;

    if (email == null || email.isEmpty) {
      showError(context, 'No email address is linked to this account.');
      return;
    }

    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(
        email: email,
      );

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
}

// ============================================================
// DRIVER DASHBOARD
// ============================================================

class DriverScreen extends StatefulWidget {
  const DriverScreen({super.key});

  @override
  State<DriverScreen> createState() => _DriverScreenState();
}

class _DriverScreenState extends State<DriverScreen> {
  int tab = 0;

  DateTime? startedAt;
  Timer? timer;

  bool get isTripActive => startedAt != null;

  String get route {
    if (stops.isEmpty) return 'Route not configured';

    return '${stops.first.name} → ${stops.last.name}';
  }

  // ==========================================================
  // START TRIP
  // ==========================================================

  Future<void> startTrip() async {
    if (isTripActive) return;
    final error = await startSharing();
    if (!mounted) return;
    if (error != null) {
      showError(context, error);
      return;
    }

    setState(() {
      startedAt = DateTime.now();
      tab = 1;
    });

    timer?.cancel();

    // This refreshes the displayed duration.
    // It does NOT collect or transmit GPS coordinates.
    timer = Timer.periodic(
      const Duration(seconds: 30),
      (_) {
        if (mounted && isTripActive) {
          setState(() {});
        }
      },
    );
  }

  // ==========================================================
  // END TRIP
  // ==========================================================

  void endTrip() {
    stopSharing();
    timer?.cancel();
    timer = null;

    setState(() {
      startedAt = null;
      tab = 0;
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    if (isTripActive) stopSharing();
    super.dispose();
  }

  // MAIN SCREEN
  // ==========================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: pageColor,

      body: IndexedStack(
        index: tab,
        children: [
          dashboard(),
          activeTrip(),
          history(),
          const ProfileView(account: 'Driver'),
        ],
      ),

      bottomNavigationBar: NavigationBar(
        backgroundColor: Colors.white,
        indicatorColor: const Color(0xFFEFF6FF),
        selectedIndex: tab,
        onDestinationSelected: (index) {
          setState(() => tab = index);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Dashboard',
          ),
          NavigationDestination(
            icon: Icon(Icons.gps_fixed),
            selectedIcon: Icon(Icons.gps_fixed),
            label: 'Active trip',
          ),
          NavigationDestination(
            icon: Icon(Icons.history),
            label: 'History',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }

  // ==========================================================
  // DASHBOARD
  // ==========================================================

  Widget dashboard() {
    final active = isTripActive;

    return page(
      'Driver dashboard',
      'Have a safe trip',
      [
        card(
          Column(
            children: [
              tile(
                Icons.directions_bus,
                'College Bus',
                'Bus assignment needs to be connected',
                trailing: statusChip(
                  active ? 'On trip' : 'Ready',
                  active ? green : muted,
                ),
              ),
              const Divider(color: driverCardBorder),
              tile(
                Icons.route,
                'Route',
                route,
              ),
            ],
          ),
        ),

        card(
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Icon(
                active ? Icons.gps_fixed : Icons.directions_bus_outlined,
                size: 48,
                color: active ? green : blue,
              ),
              const SizedBox(height: 12),

              Text(
                active ? 'Trip session active' : 'Ready to start?',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 6),

              const Text(
                'Start only when you are ready at the first stop.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: muted,
                  fontSize: 12,
                ),
              ),

              const SizedBox(height: 16),

              if (active)
                mainButton(
                  'View active trip',
                  () => setState(() => tab = 1),
                )
              else
                mainButton(
                  'Start trip',
                  startTrip,
                ),
            ],
          ),
        ),

        card(
          const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.info_outline,
                color: muted,
                size: 20,
              ),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Your location is shared during the trip. Keep the app open.',
                  style: TextStyle(
                    color: muted,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ==========================================================
  // ACTIVE TRIP
  // ==========================================================

  Widget activeTrip() {
    final start = startedAt;

    if (start == null) {
      return page(
        'Active trip',
        'College Bus',
        [
          card(
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Icon(
                  Icons.route,
                  size: 48,
                  color: blue,
                ),
                const SizedBox(height: 10),
                const Text(
                  'No active trip',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 14),
                mainButton(
                  'Start trip',
                  startTrip,
                ),
              ],
            ),
          ),
        ],
      );
    }

    final duration = DateTime.now().difference(start);
    final minutes = duration.inMinutes;

    final scheduledNextStop = nextStop();

    return page(
      'Active trip',
      'College Bus',
      [
        card(
          Column(
            children: [
              tile(
                Icons.directions_bus,
                'Trip session',
                'Started successfully',
                trailing: statusChip('Active', green),
              ),
              const Divider(color: driverCardBorder),
              tile(
                Icons.location_searching,
                'GPS tracking',
                'Sharing location',
                trailing: statusChip('On', green),
              ),
            ],
          ),
        ),

        Row(
          children: [
            metric(
              'Trip started',
              TimeOfDay.fromDateTime(start).format(context),
            ),
            const SizedBox(width: 8),
            metric(
              'Duration',
              '$minutes min',
            ),
          ],
        ),

        card(
          tile(
            Icons.location_on_outlined,
            'Next scheduled stop',
            scheduledNextStop == null
                ? 'No more scheduled stops today'
                : '${scheduledNextStop.name} · ${scheduledNextStop.time}',
          ),
        ),

        card(
          const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.warning_amber_rounded,
                color: red,
              ),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Keep this screen on. End the trip when you reach campus.',
                  style: TextStyle(
                    fontSize: 12,
                    color: muted,
                  ),
                ),
              ),
            ],
          ),
        ),

        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: endTrip,
            icon: const Icon(Icons.stop_circle_outlined),
            label: const Text('End trip'),
            style: FilledButton.styleFrom(
              foregroundColor: red,
              backgroundColor: redSoft,
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
          ),
        ),
      ],
    );
  }

  // ==========================================================
  // TRIP HISTORY
  // ==========================================================

  Widget history() {
    return page(
      'Trip history',
      'Your previous journeys',
      [
        card(
          const Column(
            children: [
              Icon(
                Icons.history,
                size: 42,
                color: muted,
              ),
              SizedBox(height: 12),
              Text(
                'No trip records available',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              SizedBox(height: 6),
              Text(
                'Completed trips will appear here after trip history is connected to Firebase.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: muted,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ============================================================
// SAFE TEXT HELPER
// ============================================================

String _safeText(
  Object? value,
  String fallback,
) {
  if (value == null) return fallback;

  final text = value.toString().trim();

  return text.isEmpty ? fallback : text;
}