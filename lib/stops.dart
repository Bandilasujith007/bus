
import 'package:latlong2/latlong.dart';

class Stop {
  const Stop(
    this.hour,
    this.minute,
    this.name, [
    this.position,
  ]) : assert(hour >= 0 && hour <= 23),
       assert(minute >= 0 && minute <= 59);

  final int hour;
  final int minute;
  final String name;
  final LatLng? position;

  // Convert 24-hour time into 12-hour AM/PM format.
  String get time {
    final period = hour >= 12 ? 'PM' : 'AM';
    final displayHour = hour % 12 == 0 ? 12 : hour % 12;

    return '$displayHour:${minute.toString().padLeft(2, '0')} $period';
  }

  // Time converted into minutes after midnight.
  int get minutesSinceMidnight => hour * 60 + minute;
}

// ============================================================
// COLLEGE BUS ROUTE STOPS
// ============================================================

// Add verified GPS coordinates when available:
// Stop(8, 20, 'Yerramukkapalli Circle', LatLng(latitude, longitude)),

const stops = <Stop>[
  Stop(8, 20, 'Yerramukkapalli Circle', LatLng(14.4700, 78.8200)),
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

// ============================================================
// NEXT SCHEDULED STOP
// ============================================================

// Returns null when all scheduled stops have passed.
// This is timetable-based, NOT live GPS tracking.

Stop? nextStop({DateTime? now}) {
  final currentTime = now ?? DateTime.now();

  final currentMinutes =
      currentTime.hour * 60 + currentTime.minute;

  for (final stop in stops) {
    if (stop.minutesSinceMidnight >= currentMinutes) {
      return stop;
    }
  }

  return null;
}
