import 'package:latlong2/latlong.dart';

class Stop {
  const Stop(this.hour, this.minute, this.name, [this.position]);
  final int hour, minute;
  final String name;
  final LatLng? position;
  String get time => '$hour:${minute.toString().padLeft(2, '0')} AM';
}

// Add each stop's location like this:
// Stop(8, 20, 'Yerramukkapalli Circle', LatLng(latitude, longitude)),
const stops = <Stop>[
  Stop(8, 20, 'Yerramukkapalli Circle'),
  Stop(8, 35, 'Old Bypass Circle'),
  Stop(8, 37, 'Chinna Chowk Police Station'),
  Stop(8, 39, 'Apsara Hall'),
  Stop(8, 40, 'More Super Market'),
  Stop(8, 41, 'Food Nation'),
  Stop(8, 43, 'Y Junction'),
  Stop(8, 45, 'Om Shanti Nagar'),
  Stop(8, 47, 'RTC Bus Stand'),
  Stop(8, 48, 'Zilla Court'),
  Stop(8, 49, 'Haritha Hotel'),
  Stop(8, 50, 'Koti Reddy Circle'),
  Stop(8, 52, 'Sandhya Circle'),
  Stop(8, 55, 'ITI Circle'),
  Stop(8, 57, 'Iqbal Rice Mill'),
  Stop(8, 59, 'Durga Petrol Pump'),
  Stop(9, 0, 'Mariyapuram Church'),
  Stop(9, 2, 'Biltop Circle'),
  Stop(9, 10, 'Sakshi Circle'),
  Stop(9, 25, 'University Campus'),
];

// Next stop by timetable (not live location)
Stop nextStop() {
  final now = DateTime.now();
  final minutes = now.hour * 60 + now.minute;
  return stops.firstWhere((s) => s.hour * 60 + s.minute >= minutes,
      orElse: () => stops.first);
}