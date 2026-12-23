import 'package:ithring_vest/core/domain/source/local/mobx/store_result.dart';
import 'package:ithring_vest/design_system/widgets/toast_widget.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobx/mobx.dart';

/// Shows the toast of every new [StoreResult] selected from a store and lets the page react
/// (navigation, next register step...). Keeps side effects out of the stores and builders.
class StoreResultListener extends StatefulWidget {
  final StoreResult? Function() select;
  final void Function( StoreSuccess result )? onSuccess;
  final void Function( StoreFailure result )? onFailure;
  final bool showSuccessToast;
  final Widget child;
  const StoreResultListener({ super.key, required this.select, required this.child, this.onSuccess, this.onFailure, this.showSuccessToast = true });

  @override
  State<StoreResultListener> createState() => _StoreResultListenerState();
}

class _StoreResultListenerState extends State<StoreResultListener> {

  ReactionDisposer? _disposer;

  @override
  void initState() {
    super.initState();
    _disposer = reaction<StoreResult?>(( _ ) => widget.select(), _onResult);
  }

  void _onResult( StoreResult? result ) {
    if ( !mounted || result == null ) {
      return;
    }

    switch ( result ) {
      case StoreSuccess():
        if ( widget.showSuccessToast && result.message.isNotEmpty ) {
          showSuccess(result.message);
        }
        widget.onSuccess?.call(result);
      case StoreFailure():
        showError(result.message);
        widget.onFailure?.call(result);
    }
  }

  @override
  void dispose() {
    _disposer?.call();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
