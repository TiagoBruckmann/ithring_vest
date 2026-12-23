import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:material_ui/material_ui.dart';

class RegisterHeaderWidget extends StatelessWidget {
  final int step;
  final String title;
  final String subtitle;
  const RegisterHeaderWidget({ super.key, required this.step, required this.title, required this.subtitle });

  @override
  Widget build(BuildContext context) {

    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [

        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [

            for ( int i = 0; i < 5; i++ ) ...[

              CircleAvatar(
                backgroundColor: ( i > ( step - 1 ) )
                    ? theme.colorScheme.onSurface
                    : theme.primaryColor,
                child: Padding(
                  padding: const EdgeInsets.all(3),
                  child: Text(
                    "${i+1}",
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: theme.scaffoldBackgroundColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),

              if ( i < 4 )
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric( horizontal: 5 ),
                    child: Divider(
                      color: ( i >= ( step - 1 ) )
                          ? theme.colorScheme.onSurface
                          : theme.primaryColorDark,
                    ),
                  ),
                ),

            ],

          ],
        ),

        const SizedBox(height: 32),

        Text(
          FlutterI18n.translate(context, title),
          style: theme.textTheme.headlineSmall,
        ),

        const SizedBox(height: 12),

        Text(
          FlutterI18n.translate(context, subtitle),
          style: theme.textTheme.bodyMedium?.copyWith(
            height: 1.5,
          ),
        ),

        const SizedBox(height: 24),

      ],
    );
  }
}
