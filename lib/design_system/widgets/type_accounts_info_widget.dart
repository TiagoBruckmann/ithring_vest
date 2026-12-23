import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:ithring_vest/design_system/widgets/circular_progress_painter_widget.dart';
import 'package:ithring_vest/session.dart';
import 'package:material_ui/material_ui.dart';

class TypeAccountsInfoWidget extends StatelessWidget {
  final Color percentageColor;
  final int percentage;
  final String text;
  final String? optionalText;
  const TypeAccountsInfoWidget({super.key, required this.percentageColor, required this.percentage, required this.text, this.optionalText });

  @override
  Widget build(BuildContext context) {

    final theme = Theme.of(context);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [

        SizedBox(
          width: 40,
          height: 40,
          child: CustomPaint(
            painter: CircularProgressPainterWidget(
              // Same unit as the text (intToPercentage): 4500 = 45% = 0.45 of the circle.
              progress: percentage / 10000,
              primaryColor: percentageColor,
              backgroundColor: theme.bottomNavigationBarTheme.unselectedItemColor!,
            ),
          ),
        ),

        const SizedBox(width: 20),

        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [

              Text(
                Session.coinFormatter.intToPercentage(percentage, precision: 0),
                style: theme.textTheme.titleMedium!.apply(
                  color: percentageColor,
                ),
              ),

              const SizedBox(height: 1),

              Text(
                ( optionalText != null )
                ? "${FlutterI18n.translate(context, optionalText!)}\n$text"
                : FlutterI18n.translate(context, text),
                style: theme.textTheme.titleSmall,
              ),

            ],
          ),
        ),

      ],
    );
  }
}
