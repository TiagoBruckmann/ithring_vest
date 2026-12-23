import 'dart:async';

import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:ithring_vest/core/routes/paths/releases_path.dart';
import 'package:ithring_vest/session.dart';
import 'package:material_ui/material_ui.dart';

/// Shortcut of the dashboard to the import of brokerage notes, opened over it.
class ImportNoteCardWidget extends StatelessWidget {
  const ImportNoteCardWidget({ super.key });

  @override
  Widget build(BuildContext context) {

    final theme = Theme.of(context);
    final radius = BorderRadius.circular(16);

    return MergeSemantics(
      child: Semantics(
        button: true,
        child: Material(
          color: theme.canvasColor,
          shape: RoundedRectangleBorder(
            borderRadius: radius,
            side: BorderSide(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.08),
            ),
          ),
          child: InkWell(
            borderRadius: radius,
            onTap: () => unawaited(Session.navigation.push(ReleasesPath().importBrokerageNote)),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                spacing: 12,
                children: [

                  Icon(
                    Icons.receipt_long_outlined,
                    color: theme.primaryColor,
                  ),

                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 2,
                      children: [

                        Text(
                          FlutterI18n.translate(context, "pages.dashboard.import_note.title"),
                          style: theme.textTheme.titleMedium?.apply(
                            color: theme.colorScheme.onSurface,
                          ),
                        ),

                        Text(
                          FlutterI18n.translate(context, "pages.dashboard.import_note.description"),
                          style: theme.textTheme.bodySmall,
                        ),

                      ],
                    ),
                  ),

                  Icon(
                    Icons.chevron_right,
                    color: theme.colorScheme.onSurface,
                  ),

                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
