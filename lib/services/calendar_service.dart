// deterministic hour selection per requirements
import 'package:device_calendar/device_calendar.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';

class CalendarService {
  final DeviceCalendarPlugin _deviceCalendarPlugin =
      DeviceCalendarPlugin();

  Future<bool> requestPermissions() async {
    final res = await _deviceCalendarPlugin.requestPermissions();
    return res.isSuccess == true && res.data == true;
  }

  Future<Map<String, dynamic>?> createEvent({
    required String title,
    String? description,
    DateTime? date,
  }) async {
    final granted = await requestPermissions();
    if (!granted) return null;

    final calendarsResult =
        await _deviceCalendarPlugin.retrieveCalendars();
    final calendars = calendarsResult.data;
    if (calendars == null || calendars.isEmpty) return null;

    final calendar = calendars.firstWhere(
      (c) => c.isReadOnly == false,
      orElse: () => calendars.first,
    );

    tzdata.initializeTimeZones();

    tz.Location bucharest;
    try {
      bucharest = tz.getLocation('Europe/Bucharest');
    } catch (_) {
      bucharest = tz.local;
    }

    // Data știrii în timezone local
    final tz.TZDateTime tzEvent = date != null
        ? tz.TZDateTime.from(date, bucharest)
        : tz.TZDateTime.now(bucharest);

    // Ziua știrii decide intervalul
    final wd = tzEvent.weekday;

    late final int startHour;
    late final int endHour;

    if (wd == DateTime.tuesday || wd == DateTime.thursday) {
      startHour = 12;
      endHour = 18;
    } else if (wd == DateTime.monday ||
        wd == DateTime.wednesday ||
        wd == DateTime.friday) {
      startHour = 14;
      endHour = 20;
    } else {
      startHour = 8;
      endHour = 12;
    }

    // Evenimentul începe la începutul intervalului
    final tz.TZDateTime tzStart = tz.TZDateTime(
      bucharest,
      tzEvent.year,
      tzEvent.month,
      tzEvent.day,
      startHour,
    );

    // Durata evenimentului: 1 oră în interiorul intervalului
    final tz.TZDateTime tzEnd =
        tzStart.add(const Duration(hours: 1));

    try {
      debugPrint('eventDate=${tzEvent.toString()}');
      debugPrint(
          'weekday=$wd start=$startHour end=$endHour calendar=${calendar.id}');
    } catch (_) {}

    final dateText =
        DateFormat.yMMMd().add_Hm().format(tzEvent);

    final fullDescription =
        '${description ?? ''}\nPublished: $dateText';

    final event = Event(
      calendar.id,
      title: title,
      description: fullDescription,
      start: tzStart,
      end: tzEnd,
    );

    final createResult =
        await _deviceCalendarPlugin.createOrUpdateEvent(event);

    if (createResult?.isSuccess == true) {
      return {
        'id': createResult!.data,
        'start': tzStart.millisecondsSinceEpoch,
        'end': tzEnd.millisecondsSinceEpoch,
      };
    }

    return null;
  }
}
