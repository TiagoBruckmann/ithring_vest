import 'package:flutter/widgets.dart';

/// One option (account or card) of the release options sheet.
class ReleaseOption<T> {
  final T value;
  final String title;
  final String subtitle;
  final Widget leading;
  const ReleaseOption({ required this.value, required this.title, required this.subtitle, required this.leading });
}
