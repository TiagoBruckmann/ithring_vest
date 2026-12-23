import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:ithring_vest/core/domain/entities/release_note_entity.dart';
import 'package:ithring_vest/core/domain/entities/release_note_item_entity.dart';
import 'package:ithring_vest/core/domain/enums/release_note_type_enum.dart';
import 'package:ithring_vest/design_system/style/theme/app_semantic_colors.dart';
import 'package:material_ui/material_ui.dart';

/// Card of one version in the release notes: version, "your version" badge and its changes.
class ReleaseNoteCardWidget extends StatelessWidget {
  final ReleaseNoteEntity note;
  final bool isCurrent;
  const ReleaseNoteCardWidget({ super.key, required this.note, required this.isCurrent });

  @override
  Widget build(BuildContext context) {

    final theme = Theme.of(context);
    final borderColor = isCurrent ? theme.colorScheme.primary : AppSemanticColors.of(context).subtleBorder;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [

          Row(
            spacing: 8,
            children: [

              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    FlutterI18n.translate(context, "pages.release_notes.version", translationParams: { "version": note.version }),
                    style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
              ),

              if ( isCurrent )
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    FlutterI18n.translate(context, "pages.release_notes.current"),
                    style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.onPrimaryContainer),
                  ),
                ),

            ],
          ),

          for ( final item in note.items )
            _ReleaseNoteItemWidget(item: item),

        ],
      ),
    );
  }
}

class _ReleaseNoteItemWidget extends StatelessWidget {
  final ReleaseNoteItemEntity item;
  const _ReleaseNoteItemWidget({ required this.item });

  @override
  Widget build(BuildContext context) {

    final theme = Theme.of(context);
    final ( icon, color ) = switch ( item.type ) {
      ReleaseNoteTypeEnum.newFeature => ( Icons.auto_awesome_outlined, theme.colorScheme.primary ),
      ReleaseNoteTypeEnum.improvement => ( Icons.trending_up_rounded, theme.colorScheme.secondary ),
      ReleaseNoteTypeEnum.fix => ( Icons.build_outlined, theme.colorScheme.onTertiary ),
    };
    final typeLabel = FlutterI18n.translate(context, "pages.release_notes.types.${item.type.key}");

    return Semantics(
      label: "$typeLabel: ${item.text}",
      excludeSemantics: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [

          Icon(icon, size: 20, color: color),

          Expanded(
            child: Text(
              item.text,
              style: theme.textTheme.bodyMedium,
            ),
          ),

        ],
      ),
    );
  }
}
