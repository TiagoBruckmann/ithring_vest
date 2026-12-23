import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:ithring_vest/core/domain/entities/user_entity.dart';
import 'package:ithring_vest/modules/analysis/app/widgets/analysis_formatter.dart';
import 'package:material_ui/material_ui.dart';

/// Share of the revenue planned for a group of the strategy, from 0% to 100% in steps of 5 points.
class StrategySliderWidget extends StatelessWidget {
  /// Group of `pages.analysis.groups` (essential, non_essential or investments).
  final String group;
  final IconData icon;
  final Color color;
  final num value;
  final ValueChanged<int>? onChanged;
  const StrategySliderWidget({ super.key, required this.group, required this.icon, required this.color, required this.value, this.onChanged });

  static const int _min = UserFinancialBalanceEntity.minPercentage;
  static const int _max = UserFinancialBalanceEntity.maxPercentage;

  static String _text( num percentage ) => AnalysisFormatter.percentage(( percentage * 100 ).round());

  @override
  Widget build(BuildContext context) {

    final theme = Theme.of(context);
    final name = FlutterI18n.translate(context, "pages.analysis.groups.$group");
    final change = onChanged;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [

        ExcludeSemantics(
          child: Row(
            spacing: 8,
            children: [

              Icon(icon, color: color),

              Expanded(
                child: Text(
                  name,
                  style: theme.textTheme.titleSmall,
                ),
              ),

              Text(
                _text(value),
                style: theme.textTheme.titleMedium?.copyWith(color: color, fontWeight: FontWeight.w700),
              ),

            ],
          ),
        ),

        Semantics(
          label: name,
          child: Slider(
            value: value.clamp(_min, _max).toDouble(),
            min: _min.toDouble(),
            max: _max.toDouble(),
            divisions: ( _max - _min ) ~/ UserFinancialBalanceEntity.step,
            activeColor: color,
            label: _text(value),
            semanticFormatterCallback: _text,
            onChanged: ( change == null ) ? null : ( newValue ) => change(newValue.round()),
          ),
        ),

        ExcludeSemantics(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [

              Text(
                _text(_min),
                style: theme.textTheme.bodySmall,
              ),

              Text(
                _text(_max),
                style: theme.textTheme.bodySmall,
              ),

            ],
          ),
        ),

      ],
    );
  }
}
