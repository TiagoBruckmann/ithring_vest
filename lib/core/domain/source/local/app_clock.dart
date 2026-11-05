import 'package:injectable/injectable.dart';

/// Source of the current time, injected where the date drives a rule (e.g. the budget month of
/// the categories), so tests can fix the date instead of depending on the real clock.
@lazySingleton
class AppClock {
  const AppClock();

  /// Current local date and time.
  DateTime now() => DateTime.now();
}
