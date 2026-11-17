import 'package:flutter/material.dart';
import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:flutter_mobx/flutter_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/injection/injection.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/user/user_mobx.dart';
import 'package:ithring_vest/design_system/widgets/circular_progress_painter_widget.dart';
import 'package:ithring_vest/design_system/widgets/toast_widget.dart';

class FinancialScoreWidget extends StatelessWidget {
  final bool showSeeDetailsBtn;
  const FinancialScoreWidget({ super.key, this.showSeeDetailsBtn = false });

  @override
  Widget build(BuildContext context) {

    final userMobx = getIt<UserMobx>();
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: theme.primaryColor,
        ),
      ),
      child: Observer(
        builder: (context) {

          if ( !userMobx.isFinancialHealthReady ) {
            return const SizedBox(
              height: 150,
              child: Center(child: CircularProgressIndicator()),
            );
          }

          final health = userMobx.financialHealth;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [

                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [

                      Text(
                        FlutterI18n.translate(context, "pages.financial_score.title"),
                        style: theme.textTheme.titleMedium!.apply(
                          color: theme.colorScheme.onSurface,
                        ),
                      ),

                      const SizedBox(height: 4),

                      Container(
                        height: 1,
                        width: 28,
                        color: theme.colorScheme.onSurface,
                      ),

                    ],
                  ),

                  Icon(
                    Icons.chevron_right,
                    color: theme.colorScheme.onSurface,
                    size: 22,
                  ),

                ],
              ),

              const SizedBox(height: 20),

              Row(
                children: [

                  SizedBox(
                    width: 110,
                    height: 110,
                    child: CustomPaint(
                      painter: CircularProgressPainterWidget(
                        progress: health.percentage / 100,
                        primaryColor: ( health.percentage > 80 )
                        ? theme.colorScheme.error
                        : ( health.percentage > 50 )
                        ? theme.colorScheme.onTertiary
                        : theme.primaryColor,
                        backgroundColor: theme.snackBarTheme.backgroundColor ?? theme.colorScheme.surface,
                      ),
                      child: Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [

                            Text(
                              health.percentage.toString(),
                              style: theme.textTheme.headlineMedium,
                            ),

                            const SizedBox(height: 2),

                            Text(
                              "/100",
                              style: theme.textTheme.titleMedium!.apply(
                                color: theme.colorScheme.onSurface,
                              ),
                            ),

                          ],
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(width: 20),

                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [

                        Text(
                          FlutterI18n.translate(context, "pages.financial_score.${health.name}.title"),
                          style: theme.textTheme.titleMedium!.apply(
                            color: theme.primaryColor,
                          ),
                        ),

                        const SizedBox(height: 6),

                        Text(
                          ( health.detailedMessage != null )
                            ? FlutterI18n.translate(context, "pages.financial_score.detailed_message.${health.detailedMessage}")
                            : FlutterI18n.translate(context, "pages.financial_score.${health.name}.subtitle"),
                          style: theme.textTheme.titleSmall,
                        ),

                        Visibility(
                          visible: showSeeDetailsBtn,
                          child: Padding(
                            padding: const EdgeInsets.only( top: 10 ),
                            child: OutlinedButton(
                              // The financial health details page does not exist yet.
                              onPressed: () => showInfo("shared.coming_soon"),
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 6,
                                ),
                                side: BorderSide(
                                  color: theme.primaryColor,
                                  width: 0.5,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              child: Text(
                                FlutterI18n.translate(context, "pages.financial_score.btn_details"),
                                style: theme.textTheme.titleSmall,
                              ),
                            ),
                          ),
                        ),

                      ],
                    ),
                  ),
                ],
              ),
            ],
          );

        }
      ),
    );
  }
}
