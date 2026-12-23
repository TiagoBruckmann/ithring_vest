import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:material_ui/material_ui.dart';

/// Disabled action of a feature that is not available yet (installments, recurrence, scheduling).
class ComingSoonActionWidget extends StatelessWidget {
  final IconData icon;
  final String text;
  const ComingSoonActionWidget({ super.key, required this.icon, required this.text });

  @override
  Widget build(BuildContext context) {

    final label = "${FlutterI18n.translate(context, text)} (${FlutterI18n.translate(context, "pages.releases.coming_soon")})";

    return Semantics(
      button: true,
      enabled: false,
      label: label,
      excludeSemantics: true,
      child: TextButton.icon(
        onPressed: null,
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 48),
        ),
        icon: Icon(icon, size: 18),
        label: Text(label),
      ),
    );
  }
}
