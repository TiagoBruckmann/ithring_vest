import 'package:ithring_vest/core/domain/entities/icon_entity.dart';
import 'package:material_ui/material_ui.dart';

/// Builds the icon described by an [IconEntity], falling back to [fallback] when it is null.
class AppIconWidget extends StatelessWidget {
  final IconEntity? icon;
  final IconData fallback;
  final double? size;
  final Color? color;
  const AppIconWidget({ super.key, required this.icon, this.fallback = Icons.account_balance_outlined, this.size, this.color });

  /// Icon color defined by the default collection, used as card background tint.
  static Color? colorOf( IconEntity? icon ) {
    final value = icon?.color;
    if ( value == null ) {
      return null;
    }

    return Color(value);
  }

  @override
  Widget build(BuildContext context) {
    final entity = icon;
    if ( entity == null ) {
      return Icon(fallback, size: size, color: color);
    }

    String? package;
    if ( entity.fontFamily.toLowerCase().contains("fontawesome") ) {
      package = "font_awesome_flutter";
    }

    return Icon(
      // The code points come from the default collections in Firestore, so they cannot be const.
      // Release builds must use `--no-tree-shake-icons`.
      // ignore: non_const_argument_for_const_parameter
      IconData(entity.codePoint, fontFamily: entity.fontFamily, fontPackage: package),
      size: size,
      color: color ?? colorOf(entity),
    );
  }
}
