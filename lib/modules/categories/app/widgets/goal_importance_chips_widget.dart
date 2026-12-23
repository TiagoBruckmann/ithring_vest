import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:ithring_vest/core/domain/enums/goal_importance_enum.dart';
import 'package:material_ui/material_ui.dart';

/// Importance of a goal: high, medium or low.
class GoalImportanceChipsWidget extends StatelessWidget {
  final GoalImportanceEnum selected;
  final ValueChanged<GoalImportanceEnum>? onSelected;
  const GoalImportanceChipsWidget({ super.key, required this.selected, this.onSelected });

  @override
  Widget build(BuildContext context) {

    final callback = onSelected;

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [

        for ( final importance in GoalImportanceEnum.values )
          ChoiceChip(
            label: Text(FlutterI18n.translate(context, "pages.goals.importance.${importance.key}")),
            selected: importance == selected,
            materialTapTargetSize: MaterialTapTargetSize.padded,
            onSelected: ( callback == null ) ? null : ( _ ) => callback(importance),
          ),

      ],
    );
  }
}
