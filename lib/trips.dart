import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';

String _clock(BuildContext context, Timestamp? t) =>
    t == null ? '--' : TimeOfDay.fromDateTime(t.toDate()).format(context);

/// Recent trips. Pass a driverId to show only that driver's trips.
class TripList extends StatelessWidget {
  const TripList({super.key, this.driverId});
  final String? driverId;

  @override
  Widget build(BuildContext context) {
    final trips = FirebaseFirestore.instance.collection('trips');
    return StreamBuilder(
      stream: driverId == null
          ? trips.orderBy('startedAt', descending: true).limit(10).snapshots()
          : trips.where('driverId', isEqualTo: driverId).snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) return const Text('Could not load trips');
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final list = snapshot.data!.docs.map((d) => d.data()).toList()
          ..sort((a, b) => ((b['startedAt'] as Timestamp?) ?? Timestamp.now())
              .compareTo((a['startedAt'] as Timestamp?) ?? Timestamp.now()));
        if (list.isEmpty) return const Text('No trips yet');
        return Column(children: [
          for (final t in list)
            Card(
              child: ListTile(
                leading: const Icon(Icons.directions_bus),
                title: Text(
                    t['endedAt'] == null ? 'Bus trip started' : 'Trip ended'),
                subtitle: Text([
                  if (t['startedAt'] != null)
                    MaterialLocalizations.of(context).formatMediumDate(
                        (t['startedAt'] as Timestamp).toDate()),
                  '${_clock(context, t['startedAt'])} to '
                      '${_clock(context, t['endedAt'])}',
                ].join(', ')),
              ),
            ),
        ]);
      },
    );
  }
}

/// Admin: whether the bus is sharing its location right now.
class BusStatus extends StatelessWidget {
  const BusStatus({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder(
      stream: FirebaseFirestore.instance
          .collection('buses')
          .doc('bus1')
          .snapshots(),
      builder: (context, snapshot) {
        final on = snapshot.data?.data()?['active'] == true;
        return Card(
          child: ListTile(
            leading: Icon(Icons.directions_bus,
                color: on ? Colors.green : Colors.grey),
            title: const Text('College Bus'),
            subtitle: Text(on ? 'Trip running' : 'Not on a trip'),
          ),
        );
      },
    );
  }
}