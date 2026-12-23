import 'package:flutter/services.dart';
import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:ithring_vest/design_system/widgets/dialog_widget.dart';
import 'package:material_ui/material_ui.dart';

/// Shows the confirmation dialog to close the app.
///
/// Single entry point for every screen that closes the app on back press,
/// so the behavior stays the same everywhere.
Future<void> showExitAppDialog( BuildContext context ) async {
  await showCustomDialog(
    showDefaultDialog(
      title: "modal.exit_app.title",
      body: Text(
        FlutterI18n.translate(context, "modal.exit_app.subtitle"),
        style: Theme.of(context).textTheme.titleMedium,
        textAlign: TextAlign.start,
      ),
      confirmFunction: SystemNavigator.pop,
    ),
  );
}
