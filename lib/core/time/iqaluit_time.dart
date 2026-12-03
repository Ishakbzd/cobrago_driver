import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

/// Formats UTC instants on the Iqaluit wall clock
/// (`ARCHITECTURE.md` section 13).
///
/// Server timestamps are UTC; the driver reads the local wall clock. The
/// device zone is never used, so a tablet left on another zone still shows
/// Iqaluit time. Formatting happens only at the widget edge.
class IqaluitTime {
  IqaluitTime() {
    tz_data.initializeTimeZones();
    initializeDateFormatting('en').ignore();
    _format = DateFormat('MMM d, y, h:mm a', 'en');
  }

  static const String _zone = 'America/Iqaluit';

  late final DateFormat _format;

  /// The Iqaluit wall-clock text for [instant], which may be UTC or local.
  String format(DateTime instant) {
    final local = tz.TZDateTime.from(instant, tz.getLocation(_zone));
    return _format.format(local);
  }
}
