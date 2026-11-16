import 'package:ithring_vest/core/domain/source/local/app_clock.dart';

/// [AppClock] stopped at [value], so the date rules (budget month, today) are deterministic.
class FixedClock extends AppClock {
  final DateTime value;
  const FixedClock( this.value );

  @override
  DateTime now() => value;
}
