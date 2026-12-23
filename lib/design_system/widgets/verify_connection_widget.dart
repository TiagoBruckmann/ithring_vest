import 'dart:async';

import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:flutter_mobx/flutter_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/injection/injection.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/connection/connection_mobx.dart';
import 'package:ithring_vest/design_system/widgets/loading_overlay_widget.dart';
import 'package:ithring_vest/design_system/widgets/no_ethernet_widget.dart';
import 'package:ithring_vest/session.dart';
import 'package:material_ui/material_ui.dart';

class VerifyConnectionWidget extends StatelessWidget {
  final String keyAppBar;
  final String? secondaryKeyAppBar;
  final Map<String, String>? appBarParams;
  final List<Widget>? actionWidgets;
  final double bodyPadding;
  final Color? titleColor;
  final Widget child;
  final Widget? drawer;
  final bool canPop;
  final FutureOr<void> Function()? popFunction;
  final bool isLoading;
  final String loadingMessage;
  final Widget? bottomNavigationBar;
  final VoidCallback? fabFunction;

  /// Makes the title a button (e.g. the user's name in the dashboard opens the settings).
  final VoidCallback? onTitleTap;
  const VerifyConnectionWidget({ super.key, this.keyAppBar = "", this.secondaryKeyAppBar, this.appBarParams, this.actionWidgets, this.bodyPadding = 16, this.titleColor, required this.child, this.drawer, this.canPop = true, this.popFunction, this.isLoading = false, this.loadingMessage = "", this.bottomNavigationBar, this.fabFunction, this.onTitleTap });

  Widget _tappableTitle( Widget title ) {
    final onTap = onTitleTap;
    if ( onTap == null ) {
      return title;
    }

    return Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            widthFactor: 1,
            child: title,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {

    final connectionMobx = getIt<ConnectionMobx>();
    connectionMobx.listenChangeConnectivityState();
    final ThemeData theme = Theme.of(context);

    return Observer(
      builder: (builder) {

        return SafeArea(
          child: PopScope(
            canPop: canPop,
            onPopInvokedWithResult: ( canPop, object ) async {
              if ( canPop == false && popFunction != null ) {
                return await popFunction?.call();
              }

              if ( !isLoading && canPop == false ) {
                Session.navigation.pop();
              }

              if ( canPop && popFunction != null ) {
                return await popFunction?.call();
              }

            },
            child: LoadingOverlayWidget(
              isLoading: isLoading,
              message: loadingMessage,
              child: Scaffold(
                appBar: AppBar(
                  title: _tappableTitle(Text.rich(
                    style: ( secondaryKeyAppBar != null )
                    ? theme.textTheme.bodyMedium!.copyWith(
                      fontSize: 15,
                    )
                    : theme.appBarTheme.titleTextStyle!.copyWith(
                      color: titleColor,
                    ),
                    TextSpan(
                      text: FlutterI18n.translate(context, keyAppBar, translationParams: ( secondaryKeyAppBar != null ) ? null : appBarParams),
                      children: [

                        TextSpan(
                          text: ( secondaryKeyAppBar != null )
                            ? secondaryKeyAppBar
                            : "",
                          style: theme.appBarTheme.titleTextStyle!.copyWith(
                            overflow: TextOverflow.ellipsis,
                            color: titleColor,
                          ),
                        ),

                      ]
                    ),
                  )),
                  actions: actionWidgets ?? [],
                ),
                drawer: drawer,
                body: ( !connectionMobx.isValidConnection )
                    ? const NoEthernetWidget()
                    : Padding(
                  padding: EdgeInsets.all(bodyPadding),
                  child: child,
                ),
                floatingActionButtonLocation: FloatingActionButtonLocation.startFloat,
                floatingActionButton: ( fabFunction == null )
                ? null
                : FloatingActionButton(
                  mini: true,
                  onPressed: fabFunction,
                  backgroundColor: theme.colorScheme.tertiaryContainer,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: Icon(
                    Icons.add,
                    color: theme.colorScheme.onPrimary,
                  ),
                ),
                bottomNavigationBar: ( !connectionMobx.isValidConnection )
                    ? null
                    : bottomNavigationBar,
              ),
            ),
          ),
        );

      },
    );
  }
}
