import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:ithring_vest/modules/releases/app/widgets/release_option.dart';
import 'package:material_ui/material_ui.dart';

/// Bottom sheet listing accounts or cards; returns the chosen value (null when dismissed).
class ReleaseOptionsSheet<T> extends StatelessWidget {
  final String title;
  final List<ReleaseOption<T>> options;
  final T? selected;
  const ReleaseOptionsSheet({ super.key, required this.title, required this.options, this.selected });

  static Future<T?> show<T>( BuildContext context, { required String title, required List<ReleaseOption<T>> options, T? selected }) {
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: ( _ ) => ReleaseOptionsSheet<T>(title: title, options: options, selected: selected),
    );
  }

  @override
  Widget build(BuildContext context) {

    final theme = Theme.of(context);

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.7),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Text(
                FlutterI18n.translate(context, title),
                style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
              ),
            ),

            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [

                  for ( final option in options )
                    ListTile(
                      minTileHeight: 56,
                      leading: option.leading,
                      title: Text(option.title),
                      subtitle: Text(option.subtitle),
                      selected: option.value == selected,
                      selectedColor: theme.primaryColor,
                      trailing: ( option.value == selected ) ? const Icon(Icons.check) : null,
                      onTap: () => Navigator.of(context).pop(option.value),
                    ),

                ],
              ),
            ),

          ],
        ),
      ),
    );
  }
}
