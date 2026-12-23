import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:ithring_vest/design_system/style/theme/app_semantic_colors.dart';
import 'package:material_ui/material_ui.dart';

/// Card with the selected account or card (name, balance) that opens the options on tap.
/// Without a selection it shows [emptyText] and [onTap] null disables it.
class ReleaseSelectorTileWidget extends StatelessWidget {
  final Widget leading;
  final String? title;
  final String subtitle;
  final String amount;
  final String emptyText;
  final VoidCallback? onTap;
  const ReleaseSelectorTileWidget({
    super.key,
    required this.leading,
    required this.title,
    required this.subtitle,
    required this.amount,
    required this.emptyText,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {

    final theme = Theme.of(context);
    final title = this.title;

    return Semantics(
      button: onTap != null,
      label: ( title == null ) ? FlutterI18n.translate(context, emptyText) : "$title, ${FlutterI18n.translate(context, subtitle)} $amount",
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: theme.inputDecorationTheme.fillColor,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppSemanticColors.of(context).subtleBorder),
          ),
          child: ( title == null )
            ? Text(
              FlutterI18n.translate(context, emptyText),
              style: theme.textTheme.bodyMedium,
            )
            : LayoutBuilder(
              builder: ( context, constraints ) => Row(
                spacing: 12,
                children: [

                  leading,

                  Expanded(
                    child: Text(
                      title,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600),
                    ),
                  ),

                  // A long subtitle wraps and a long amount shrinks (never cut), so the title keeps its space.
                  ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: constraints.maxWidth * 0.4),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [

                        if ( amount.isNotEmpty )
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              amount,
                              style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                            ),
                          ),

                        Text(
                          FlutterI18n.translate(context, subtitle),
                          textAlign: TextAlign.end,
                          style: theme.textTheme.bodySmall,
                        ),

                      ],
                    ),
                  ),

                  if ( onTap != null )
                    const Icon(Icons.chevron_right),

                ],
              ),
            ),
        ),
      ),
    );
  }
}
