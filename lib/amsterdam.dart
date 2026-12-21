import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

final amsterdam = () {
  tzdata.initializeTimeZones();
  return tz.getLocation('Europe/Amsterdam');
}();
