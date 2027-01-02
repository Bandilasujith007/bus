import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'live.dart';
import 'stops.dart';

const _line = Color(0xFF3B82F6);

/// Stops, plus a blue line joining them while a trip is running.
Widget routeLayers() => StreamBuilder(
      stream: FirebaseFirestore.instance
          .collection('buses')
          .doc('bus1')
          .snapshots(),
      builder: (context, snapshot) {
        final running = snapshot.data?.data()?['active'] == true;
        final located = stops.where((s) => s.position != null).toList();
        return Stack(children: [
          if (running && located.length > 1)
            PolylineLayer(polylines: [
              Polyline(
                  points: [for (final s in located) s.position!],
                  strokeWidth: 6,
                  color: _line),
            ]),
          MarkerLayer(markers: [
            for (final s in located)
              Marker(
                point: s.position!,
                child: Tooltip(
                  message: '${s.name}, ${s.time}',
                  triggerMode: TooltipTriggerMode.tap,
                  child: const Icon(Icons.location_on, color: _line, size: 30),
                ),
              ),
          ]),
        ]);
      },
    );

/// Driver's view of the running trip.
class TripMap extends StatelessWidget {
  const TripMap({super.key});

  @override
  Widget build(BuildContext context) {
    final located = stops.where((s) => s.position != null).toList();
    final next = nextStop();
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(children: [
        SizedBox(
          height: 260,
          child: FlutterMap(
            options: MapOptions(
              initialCenter: located.isEmpty
                  ? const LatLng(14.47, 78.82)
                  : located.first.position!,
              initialZoom: 13,
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.ysrafu.bustracking',
                tileBuilder: darkModeTileBuilder,
              ),
              routeLayers(),
              liveBusLayer(),
              const SimpleAttributionWidget(
                  source: Text('OpenStreetMap contributors')),
            ],
          ),
        ),
        ListTile(
          leading: const Icon(Icons.route, color: _line),
          title: Text('${stops.first.name} to ${stops.last.name}'),
          subtitle: Text('${stops.length} stops. Next by timetable: '
              '${next == null ? 'none' : '${next.name}, ${next.time}'}'),
        ),
      ]),
    );
  }
}