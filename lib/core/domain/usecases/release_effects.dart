import 'package:ithring_vest/core/domain/entities/release_entity.dart';

/// Net change in the balances when the release `previous` is replaced by `next` (null when it is
/// deleted): the effects of the first are undone and the ones of the second are applied.
///
/// A document that takes part in any of them is always listed, even when its change is zero, so it
/// can be validated before the write.
class ReleaseEffects {
  /// Change of the balance, by account id.
  final Map<String, int> accounts;

  /// Change of the spent value, by card id.
  final Map<String, int> cards;

  /// Change of the spent value, by budget month and category id.
  final Map<( String monthKey, String categoryId ), int> categories;

  const ReleaseEffects._({ required this.accounts, required this.cards, required this.categories });

  factory ReleaseEffects.replacing( ReleaseEntity previous, ReleaseEntity? next ) {
    final accounts = <String, int>{};
    final cards = <String, int>{};
    final categories = <( String, String ), int>{};

    void apply( ReleaseEntity release, int sign ) {
      for ( final entry in release.accountDeltas.entries ) {
        accounts[entry.key] = ( accounts[entry.key] ?? 0 ) + sign * entry.value;
      }

      if ( release.isCredit ) {
        cards[release.cardId] = ( cards[release.cardId] ?? 0 ) + sign * release.cardDelta;
      }

      if ( release.type.hasCategory ) {
        final key = ( release.monthKey, release.categoryId );
        categories[key] = ( categories[key] ?? 0 ) + sign * release.categoryDelta;
      }
    }

    apply(previous, -1);
    if ( next != null ) {
      apply(next, 1);
    }

    return ReleaseEffects._(accounts: accounts, cards: cards, categories: categories);
  }
}
