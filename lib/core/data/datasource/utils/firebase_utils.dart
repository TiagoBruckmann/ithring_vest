import 'package:firebase_auth/firebase_auth.dart';
import 'package:injectable/injectable.dart';
import 'package:ithring_vest/core/data/exceptions/exception.dart';
import 'package:ithring_vest/session.dart';

abstract class FirebaseUtils {
  String validateUser( String module );
}

@Injectable(as: FirebaseUtils)
class FirebaseUtilsImpl implements FirebaseUtils {
  final FirebaseAuth auth;
  FirebaseUtilsImpl( this.auth );

  @override
  String validateUser( String module ) {
    final user = auth.currentUser;
    if ( user == null ) {
      Session.crash.onError("${module}DataSourceImpl validateUser", error: "User unauthorized to $module");
      throw UnauthorizedException("toast.error.fail_get_user");
    }

    return user.uid;
  }
}
