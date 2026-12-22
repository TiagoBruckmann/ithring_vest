import 'package:ithring_vest/core/domain/entities/release_note_entity.dart';
import 'package:ithring_vest/core/domain/entities/release_note_item_entity.dart';
import 'package:ithring_vest/core/domain/enums/release_note_type_enum.dart';

/// Release notes newest first: 1.1.0 (one change of each type) and 1.0.0 (the installed version in the tests).
const releaseNotes = [
  ReleaseNoteEntity(
    version: "1.1.0",
    items: [
      ReleaseNoteItemEntity(type: ReleaseNoteTypeEnum.newFeature, text: "Agende lançamentos."),
      ReleaseNoteItemEntity(type: ReleaseNoteTypeEnum.improvement, text: "Carteira mais rápida."),
      ReleaseNoteItemEntity(type: ReleaseNoteTypeEnum.fix, text: "Corrigido o saldo da conta pai."),
    ],
  ),
  ReleaseNoteEntity(
    version: "1.0.0",
    items: [
      ReleaseNoteItemEntity(type: ReleaseNoteTypeEnum.newFeature, text: "Primeira versão do app."),
    ],
  ),
];

/// Same notes as they are written in `assets/release_notes/{language}.json` (oldest first on purpose).
const releaseNotesJson = '''
{
  "versions": [
    { "version": "1.0.0", "items": [ { "type": "new", "text": "Primeira versão do app." } ] },
    {
      "version": "1.1.0",
      "items": [
        { "type": "new", "text": "Agende lançamentos." },
        { "type": "improvement", "text": "Carteira mais rápida." },
        { "type": "fix", "text": "Corrigido o saldo da conta pai." }
      ]
    }
  ]
}
''';
