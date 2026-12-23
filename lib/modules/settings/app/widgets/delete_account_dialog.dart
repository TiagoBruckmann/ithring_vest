import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:material_ui/material_ui.dart';

/// Confirms the account deletion with the current password (Firebase Auth only deletes a user
/// that signed in recently). Owns its controller and disposes it only when it leaves the tree.
class DeleteAccountDialog extends StatefulWidget {
  final void Function( String password ) onConfirm;
  const DeleteAccountDialog({ super.key, required this.onConfirm });

  @override
  State<DeleteAccountDialog> createState() => _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends State<DeleteAccountDialog> {

  final TextEditingController _passwordController = TextEditingController();
  bool _hasPassword = false;

  @override
  void initState() {
    super.initState();
    _passwordController.addListener(_onPasswordChanged);
  }

  void _onPasswordChanged() {
    final hasPassword = _passwordController.text.isNotEmpty;
    if ( hasPassword != _hasPassword ) {
      setState(() => _hasPassword = hasPassword);
    }
  }

  void _confirm() {
    final password = _passwordController.text;
    Navigator.of(context).pop();
    widget.onConfirm(password);
  }

  @override
  void dispose() {
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {

    final theme = Theme.of(context);

    return AlertDialog(
      title: Text(
        FlutterI18n.translate(context, "pages.settings.delete_account.title"),
        style: theme.textTheme.titleMedium,
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [

          Text(
            FlutterI18n.translate(context, "pages.settings.delete_account.warning"),
            style: theme.textTheme.bodyMedium,
          ),

          const SizedBox(height: 12),

          TextField(
            controller: _passwordController,
            obscureText: true,
            autocorrect: false,
            enableSuggestions: false,
            decoration: InputDecoration(
              labelText: FlutterI18n.translate(context, "pages.settings.delete_account.password"),
            ),
          ),

        ],
      ),
      actions: [

        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(
            FlutterI18n.translate(context, "shared.btn_cancel"),
          ),
        ),

        // An empty password is never sent to Firebase Auth.
        TextButton(
          onPressed: _hasPassword ? _confirm : null,
          style: TextButton.styleFrom(foregroundColor: theme.colorScheme.error),
          child: Text(
            FlutterI18n.translate(context, "pages.settings.delete_account.confirm"),
          ),
        ),

      ],
    );
  }
}
