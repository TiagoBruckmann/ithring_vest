import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:ithring_vest/session.dart';
import 'package:material_ui/material_ui.dart';
import 'package:overlay_support/overlay_support.dart';

class ToastWidget {
  final String message;
  final IconData icon;
  final int seconds;
  final Color iconColor;
  final Color textColor;
  final Color? backgroundColor;
  final String? subtitle;
  final Map<String, String>? titleTranslationParams;
  final Map<String, String>? subtitleTranslationParams;
  ToastWidget( this.message, this.icon, this.seconds, { this.iconColor = Colors.white, this.textColor = Colors.white, this.backgroundColor, this.subtitle, this.titleTranslationParams, this.subtitleTranslationParams });

  void showToastWidget() {
    showOverlayNotification(( widget ) => _notificationDialog(),
      duration: Duration(seconds: seconds),
    );
  }

  Widget _notificationDialog() {
    return SafeArea(
      child: Builder(
        builder: (context) {

          // The overlay is mounted above MaterialApp (OverlaySupport.global): without the app theme and a
          // Material ancestor the text falls back to the debug style (huge font, yellow underline).
          final appContext = Session.globalContext.currentContext;
          final theme = ( appContext != null ) ? Theme.of(appContext) : Theme.of(context);
          final textStyle = theme.textTheme.bodyMedium?.copyWith(color: textColor) ?? TextStyle(color: textColor);

          return Theme(
            data: theme,
            child: Material(
            type: MaterialType.transparency,
            child: GestureDetector(
            onTap: () => OverlaySupportEntry.of(context)!.dismiss(),
            onVerticalDragEnd: ( details ) {
              if ( details.primaryVelocity! < 0 ) {
                OverlaySupportEntry.of(context)!.dismiss();
              }
            },
            child: Container(
              padding: const EdgeInsets.symmetric( horizontal: 16, vertical: 12 ),
              margin: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: backgroundColor ?? theme.scaffoldBackgroundColor,
                borderRadius: BorderRadius.circular(8),
                border: Border.fromBorderSide(
                  BorderSide(
                    color: backgroundColor ?? theme.scaffoldBackgroundColor,
                  ),
                ),
              ),
              child: Column(
                children: [

                  Row(
                    children: [

                      Padding(
                        padding: const EdgeInsets.only( right: 10 ),
                        child: Icon(
                          icon,
                          color: iconColor,
                        ),
                      ),

                      Expanded(
                        child: Text(
                          FlutterI18n.translate(context, message, translationParams: titleTranslationParams),
                          style: textStyle,
                        ),
                      ),

                    ],
                  ),

                  if ( subtitle != null )
                    Padding(
                      padding: const EdgeInsets.only( top: 10 ),
                      child: Row(
                        children: [

                          Expanded(
                            child: Text(
                              FlutterI18n.translate(context, subtitle!, translationParams: subtitleTranslationParams),
                              style: textStyle,
                            ),
                          ),

                        ],
                      ),
                    ),

                ],
              ),
            ),
          ),
          ),
          );

        },
      ),
    );
  }

}

void showSuccess( String message, { int seconds = 4, String? subtitle, Map<String, String>? titleTranslationParams, Map<String, String>? subtitleTranslationParams }) {
  return ToastWidget(
    message,
    Icons.check_circle_outline,
    seconds,
    backgroundColor: Theme.of(Session.globalContext.currentContext!).colorScheme.onSecondary,
    subtitle: subtitle,
    titleTranslationParams: titleTranslationParams,
    subtitleTranslationParams: subtitleTranslationParams,
    textColor: Theme.of(Session.globalContext.currentContext!).scaffoldBackgroundColor,
  ).showToastWidget();
}

void showError( String message, { int seconds = 4, String? subtitle, Map<String, String>? titleTranslationParams, Map<String, String>? subtitleTranslationParams }) {
  return ToastWidget(
    message,
    Icons.error_outline,
    seconds,
    backgroundColor: Theme.of(Session.globalContext.currentContext!).colorScheme.error,
    subtitle: subtitle,
    titleTranslationParams: titleTranslationParams,
    subtitleTranslationParams: subtitleTranslationParams,
  ).showToastWidget();
}

void showWarning( String message, { int seconds = 4, String? subtitle, Map<String, String>? titleTranslationParams, Map<String, String>? subtitleTranslationParams }) {
  return ToastWidget(
    message,
    Icons.warning_amber_outlined,
    seconds,
    backgroundColor: Theme.of(Session.globalContext.currentContext!).colorScheme.onTertiary,
    subtitle: subtitle,
    titleTranslationParams: titleTranslationParams,
    subtitleTranslationParams: subtitleTranslationParams,
  ).showToastWidget();
}

void showInfo( String message, { int seconds = 4, String? subtitle, Map<String, String>? titleTranslationParams, Map<String, String>? subtitleTranslationParams }) {
  return ToastWidget(
    message,
    Icons.info_outline,
    seconds,
    backgroundColor: Theme.of(Session.globalContext.currentContext!).colorScheme.tertiaryContainer,
    subtitle: subtitle,
    titleTranslationParams: titleTranslationParams,
    subtitleTranslationParams: subtitleTranslationParams,
  ).showToastWidget();
}
