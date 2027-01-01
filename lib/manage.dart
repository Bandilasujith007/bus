import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';

/// Admin: add and remove buses and assign a driver to each.
class FleetScreen extends StatefulWidget {
  const FleetScreen({super.key});

  @override
  State<FleetScreen> createState() => _FleetScreenState();
}

class _FleetScreenState extends State<FleetScreen> {
  final fleet = FirebaseFirestore.instance.collection('fleet');
  final number = TextEditingController();
  final driver = TextEditingController();

  @override
  void dispose() {
    number.dispose();
    driver.dispose();
    super.dispose();
  }

  Future<void> run(Future<void> Function() action) async {
    try {
      await action();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Could not save: $e')));
      }
    }
  }

  void add() {
    if (number.text.trim().isEmpty) return;
    run(() async {
      await fleet.add(
          {'number': number.text.trim(), 'driver': driver.text.trim()});
      number.clear();
      driver.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListView(padding: const EdgeInsets.all(16), children: [
        TextField(
            controller: number,
            decoration: const InputDecoration(labelText: 'Bus number')),
        TextField(
            controller: driver,
            decoration: const InputDecoration(labelText: 'Driver name')),
        const SizedBox(height: 12),
        FilledButton(onPressed: add, child: const Text('Add bus')),
        StreamBuilder(
          stream: fleet.snapshots(),
          builder: (context, snapshot) => Column(children: [
            for (final bus in snapshot.data?.docs ?? [])
              ListTile(
                leading: const Icon(Icons.directions_bus),
                title: Text('${bus.data()['number']}'),
                subtitle: Text('Driver: ${bus.data()['driver']}'),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => run(bus.reference.delete),
                ),
              ),
          ]),
        ),
      ]),
    );
  }
}