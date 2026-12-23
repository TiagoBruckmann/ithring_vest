import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:material_ui/material_ui.dart';

/// First step of the import: explains which notes are accepted and opens the file picker.
class BrokeragePickFileWidget extends StatelessWidget {
  final VoidCallback onPick;
  const BrokeragePickFileWidget({ super.key, required this.onPick });

  @override
  Widget build(BuildContext context) {

    final theme = Theme.of(context);

    return ListView(
      children: [

        Icon(
          Icons.receipt_long_outlined,
          size: 64,
          color: theme.colorScheme.primary,
          semanticLabel: FlutterI18n.translate(context, "pages.brokerage_import.pick.title"),
        ),

        const SizedBox(height: 16),

        Text(
          FlutterI18n.translate(context, "pages.brokerage_import.pick.title"),
          textAlign: TextAlign.center,
          style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
        ),

        const SizedBox(height: 8),

        Text(
          FlutterI18n.translate(context, "pages.brokerage_import.pick.description"),
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium,
        ),

        const SizedBox(height: 8),

        Text(
          FlutterI18n.translate(context, "pages.brokerage_import.pick.privacy"),
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall,
        ),

        const SizedBox(height: 24),

        FilledButton.icon(
          onPressed: onPick,
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
          icon: const Icon(Icons.upload_file),
          label: Text(FlutterI18n.translate(context, "pages.brokerage_import.pick.button")),
        ),

      ],
    );
  }
}
