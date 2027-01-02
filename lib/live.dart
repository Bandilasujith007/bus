import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'stops.dart';

final _bus = FirebaseFirestore.instance.collection('buses').doc('bus1');
StreamSubscription<Position>? _updates;
Timer? _beat;
DocumentReference<Map<String, dynamic>>? _trip;

Future<void> _send(Position p) => _bus.set({
      'lat': p.latitude,
      'lng': p.longitude,
      'active': true,
      'updatedAt': FieldValue.serverTimestamp(),
    });

/// Driver side. Returns an error message, or null when sharing has started.
Future<String?> startSharing() async {
  try {
    if (!await Geolocator.isLocationServiceEnabled()) return 'Turn on location';
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      return 'Allow location access';
    }
        // Use a recent saved location if there is one (not available on web)
    var quick = kIsWeb ? null : await Geolocator.getLastKnownPosition();
    if (quick != null &&
        DateTime.now().difference(quick.timestamp).inMinutes >= 2) {
      quick = null; // too old to show
    }
    var last = quick ??
        await Geolocator.getCurrentPosition(
          locationSettings:
              const LocationSettings(accuracy: LocationAccuracy.medium),
        );
    await _send(last);

    _trip = FirebaseFirestore.instance.collection('trips').doc();
    _trip!.set({
      'driverId': FirebaseAuth.instance.currentUser!.uid,
      'startedAt': FieldValue.serverTimestamp(),
    }).catchError((_) {});

    await _updates?.cancel();
    _updates = Geolocator.getPositionStream(
      locationSettings:
          !kIsWeb && defaultTargetPlatform == TargetPlatform.android
              // Foreground service keeps GPS running with the screen off
              ? AndroidSettings(
                  distanceFilter: 10,
                  foregroundNotificationConfig:
                      const ForegroundNotificationConfig(
                    notificationTitle: 'Bus trip running',
                    notificationText: 'Sharing the bus location',
                    enableWakeLock: true,
                    setOngoing: true,
                  ),
                )
              : const LocationSettings(distanceFilter: 10),
    ).listen((p) {
      last = p;
      _send(p).catchError((_) {});
    }, onError: (_) {});

    // Resend every minute so a parked bus still shows as connected
    _beat?.cancel();
    _beat = Timer.periodic(const Duration(seconds: 60), (timer) async {
      try {
        final now = await Geolocator.getCurrentPosition();
        if (!timer.isActive) return; // trip ended while waiting
        last = now;
        await _send(last);
      } catch (_) {}
    });
    return null;
  } catch (e) {
    return 'Could not share location: $e';
  }
}

Future<void> stopSharing() async {
  _beat?.cancel();
  _beat = null;
  _trip?.update({'endedAt': FieldValue.serverTimestamp()}).catchError((_) {});
  _trip = null;
  await _updates?.cancel();
  _updates = null;
  try {
    await _bus.update({'active': false});
  } catch (_) {}
}

LatLng _point(Map<String, dynamic> d) =>
    LatLng((d['lat'] as num).toDouble(), (d['lng'] as num).toDouble());

/// Map layer with the moving bus.
Widget liveBusLayer() => StreamBuilder(
      stream: _bus.snapshots(),
      builder: (context, snapshot) {
        final d = snapshot.data?.data();
        if (d == null || d['active'] != true) return const SizedBox.shrink();
        return MarkerLayer(markers: [
          Marker(
              point: _point(d),
              width: 44,
              height: 44,
              child: const Icon(Icons.directions_bus,
                  color: Colors.red, size: 38)),
        ]);
      },
    );

/// Bus status, estimated arrival and "arriving" alert for the student's stop.
class ArrivalCard extends StatelessWidget {
  const ArrivalCard({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    return StreamBuilder(
      stream:
          FirebaseFirestore.instance.collection('users').doc(uid).snapshots(),
      builder: (context, user) => StreamBuilder(
        stream: _bus.snapshots(),
        builder: (context, bus) {
          final d = bus.data?.data();
          final name = user.data?.data()?['stop'];
          final stop = stops.firstWhere((s) => s.name == name,
              orElse: () => stops.first);
          var title = 'Bus has not started';
          var detail = 'Your stop: ${stop.name}';
          var near = false;
          if (d != null && d['active'] == true) {
            final seen = (d['updatedAt'] as Timestamp?)?.toDate();
            final old = seen != null &&
                DateTime.now().difference(seen).inMinutes >= 3;
            title =
                old ? 'No recent location from the bus' : 'Bus is on the way';
            if (!old && stop.position != null) {
              // Estimate: road is about 1.3 x straight line, at 20 km/h
              final metres = const Distance()(_point(d), stop.position!) * 1.3;
              near = metres < 500;
              title = near
                  ? 'Bus is arriving'
                  : 'About ${(metres / 333).ceil()} min away';
              detail =
                  '${(metres / 1000).toStringAsFixed(1)} km from ${stop.name}';
            }
          }
          return Card(
            color: near ? const Color(0x66F59E0B) : null,
            child: ListTile(
              leading: const Icon(Icons.directions_bus),
              title: Text(title),
              subtitle: Text(detail),
            ),
          );
        },
      ),
    );
  }
}