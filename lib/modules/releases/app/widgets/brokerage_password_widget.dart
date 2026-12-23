import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:material_ui/material_ui.dart';

/// Password of a protected note. The password is only used to open the PDF and is never kept.
class BrokeragePasswordWidget extends StatefulWidget {
  final bool isWrong;
  final ValueChanged<String> onSubmit;
  final VoidCallback onCancel;
  const BrokeragePasswordWidget({ super.key, required this.isWrong, required this.onSubmit, required this.onCancel });

  @override
  State<BrokeragePasswordWidget> createState() => _BrokeragePasswordWidgetState();
}

class _BrokeragePasswordWidgetState extends State<BrokeragePasswordWidget> {
  final _controller = TextEditingController();
  bool _isHidden = true;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final password = _controller.text;
    if ( password.isNotEmpty ) {
      widget.onSubmit(password);
    }
  }

  @override
  Widget build(BuildContext context) {

    final theme = Theme.of(context);

    return ListView(
      children: [

        Text(
          FlutterI18n.translate(context, "pages.brokerage_import.password.title"),
          style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
        ),

        const SizedBox(height: 8),

        Text(
          FlutterI18n.translate(context, "pages.brokerage_import.password.description"),
          style: theme.textTheme.bodyMedium,
        ),

        const SizedBox(height: 16),

        TextField(
          controller: _controller,
          obscureText: _isHidden,
          autofocus: true,
          enableSuggestions: false,
          autocorrect: false,
          onSubmitted: ( _ ) => _submit(),
          decoration: InputDecoration(
            labelText: FlutterI18n.translate(context, "pages.brokerage_import.password.label"),
            errorText: widget.isWrong ? FlutterI18n.translate(context, "pages.brokerage_import.password.wrong") : null,
            suffixIcon: IconButton(
              tooltip: FlutterI18n.translate(context, "pages.brokerage_import.password.${_isHidden ? "show" : "hide"}"),
              icon: Icon(_isHidden ? Icons.visibility_outlined : Icons.visibility_off_outlined),
              onPressed: () => setState(() => _isHidden = !_isHidden),
            ),
          ),
        ),

        const SizedBox(height: 24),

        FilledButton(
          onPressed: _submit,
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
          child: Text(FlutterI18n.translate(context, "pages.brokerage_import.password.open")),
        ),

        const SizedBox(height: 8),

        TextButton(
          onPressed: widget.onCancel,
          style: TextButton.styleFrom(minimumSize: const Size.fromHeight(48)),
          child: Text(FlutterI18n.translate(context, "pages.brokerage_import.password.other_file")),
        ),

      ],
    );
  }
}
