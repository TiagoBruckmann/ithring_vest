import 'package:firebase_performance/firebase_performance.dart';
import 'package:ithring_vest/session.dart';

class Performance {

  final FirebasePerformance _performance = FirebasePerformance.instance;

  HttpMetric newHttpMetric( String url, HttpMethod method ) {
    // `method.name` ("Get"): the enum's toString ("HttpMethod.Get") has a "." and Analytics drops the event.
    Session.appEvents.sharedEventString("http_request_${method.name}", url);
    return _performance.newHttpMetric(url, method);
  }

}
