import "dart:async";

import "package:flutter_i18n/flutter_i18n.dart";
import "package:material_ui/material_ui.dart";

class NoEthernetWidget extends StatefulWidget {
  const NoEthernetWidget({super.key});

  @override
  State<NoEthernetWidget> createState() => _NoEthernetWidgetState();
}

class _NoEthernetWidgetState extends State<NoEthernetWidget> {

  final _statusNotifier = ValueNotifier<bool>(true);
  final _opacityNotifier = ValueNotifier<double>(1);

  /// Single animation timer, cancelled in [dispose] (it used to be created on every rebuild and never cancelled).
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 3), ( _ ) => _toggle());
  }

  void _toggle() {
    if ( _opacityNotifier.value == 0 ) {
      _statusNotifier.value = !_statusNotifier.value;
      _opacityNotifier.value = 1;
      return;
    }

    _opacityNotifier.value = 0;
  }

  @override
  void dispose() {
    _timer?.cancel();
    _statusNotifier.dispose();
    _opacityNotifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {

    return SafeArea(
      child: Scaffold(
        body: ValueListenableBuilder<double>(
          valueListenable: _opacityNotifier,
          builder: (context, opacity, _) {

            return ValueListenableBuilder<bool>(
              valueListenable: _statusNotifier,
              builder: (context, status, _) {

                return AnimatedContainer(
                  padding: const EdgeInsets.only( top: 20, bottom: 100 ),
                  alignment: Alignment.center,
                  duration: const Duration(seconds: 4),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [

                      AnimatedOpacity(
                        duration: const Duration(seconds: 2),
                        opacity: opacity,
                        child: SizedBox(
                          height: 50,
                          child: Icon(
                            ( status )
                              ? Icons.wifi
                              : Icons.wifi_off,
                            size: 80,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                        ),
                      ),

                      Padding(
                        padding: const EdgeInsets.fromLTRB(22, 60, 22, 10),
                        child: Text(
                          FlutterI18n.translate(context, "pages.connection.title"),
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ),

                      Padding(
                        padding: const EdgeInsets.fromLTRB(22, 0, 22, 10),
                        child: Text(
                          FlutterI18n.translate(context, "pages.connection.subheading"),
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                      ),

                    ],
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
