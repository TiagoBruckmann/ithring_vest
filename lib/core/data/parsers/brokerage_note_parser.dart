import 'package:ithring_vest/core/data/parsers/avenue_note_parser.dart';
import 'package:ithring_vest/core/data/parsers/sinacor_note_parser.dart';
import 'package:ithring_vest/core/domain/entities/brokerage_note_entity.dart';

/// Reads the brokerage notes from the text of the pages of a PDF, choosing the layout by its
/// content: SINACOR (Brazilian brokers) or the Avenue trade confirmation. Returns an empty list
/// when the layout is unknown or no note could be read.
abstract final class BrokerageNoteParser {
  static List<BrokerageNoteEntity> parse( List<String> pages ) {
    final text = pages.join("\n");
    if ( AvenueNoteParser.accepts(text) ) {
      return AvenueNoteParser.parse(pages);
    }

    if ( SinacorNoteParser.accepts(text) ) {
      return SinacorNoteParser.parse(pages);
    }

    return const [];
  }
}
