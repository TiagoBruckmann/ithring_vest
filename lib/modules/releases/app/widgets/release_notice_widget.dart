import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:ithring_vest/design_system/style/theme/app_semantic_colors.dart';
import 'package:material_ui/material_ui.dart';

/// Explains why a release cannot be changed (or only part of it). [text] is an i18n key.
class ReleaseNoticeWidget extends StatelessWidget {
  final String text;
  const ReleaseNoticeWidget({ super.key, required this.text });

  @override
  Widget build(BuildContext context) {

    final theme = Theme.of(context);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppSemanticColors.of(context).subtleBorder),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 10,
        children: [

          Icon(Icons.lock_outline, size: 20, color: theme.colorScheme.primary),

          Expanded(
            child: Text(
              FlutterI18n.translate(context, text),
              style: theme.textTheme.bodyMedium,
            ),
          ),

        ],
      ),
    );
  }
}
