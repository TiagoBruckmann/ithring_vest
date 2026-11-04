import 'package:equatable/equatable.dart';

/// Icon description coming from the default collections (liquibase).
/// The UI turns it into a widget; the domain never holds Flutter widgets.
class IconEntity extends Equatable {

  final int codePoint;
  final String fontFamily;
  final int? color;

  const IconEntity({ required this.codePoint, required this.fontFamily, this.color });

  @override
  List<Object?> get props => [codePoint, fontFamily, color];

}
