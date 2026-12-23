part of 'release_detail_cubit.dart';

abstract class ReleaseDetailState extends Equatable {
  const ReleaseDetailState();

  @override
  List<Object?> get props => [];
}

class ReleaseDetailInitialState extends ReleaseDetailState {
  const ReleaseDetailInitialState();
}

class ReleaseDetailLoadingState extends ReleaseDetailState {
  const ReleaseDetailLoadingState();
}

/// What the user can do with the release.
enum ReleaseDetailAccess {
  /// Can be edited and deleted.
  full,

  /// Purchase of a closed or paid invoice: only the description and the category can change.
  invoiceClosed,

  /// Its account or card is inactive: activate it first.
  inactive,

  /// Investments and imported notes.
  investment,

  /// Payment of an invoice, registered outside the app.
  cardPayment;

  bool get canEdit => this == full || this == invoiceClosed;

  bool get canDelete => this == full;

  /// Message (i18n key) with the reason of the restriction; null without one.
  String? get messageKey {
    return switch ( this ) {
      full => null,
      invoiceClosed => "pages.releases.detail.invoice_closed",
      inactive => "pages.releases.detail.inactive",
      investment => "pages.releases.detail.investment",
      cardPayment => "pages.releases.detail.card_payment",
    };
  }
}

/// The names are null when the item does not apply or is not visible anymore.
class ReleaseDetailReadyState extends ReleaseDetailState {
  final ReleaseEntity release;
  final ReleaseDetailAccess access;
  final String? accountName;
  final String? cardName;
  final String? destinationName;

  /// Name or i18n key of the category.
  final String? categoryName;

  /// i18n key of the payment method.
  final String? paymentMethodName;
  final bool isDeleting;
  const ReleaseDetailReadyState({
    required this.release,
    required this.access,
    this.accountName,
    this.cardName,
    this.destinationName,
    this.categoryName,
    this.paymentMethodName,
    this.isDeleting = false,
  });

  ReleaseDetailReadyState copyWith({ required bool isDeleting }) {
    return ReleaseDetailReadyState(
      release: release,
      access: access,
      accountName: accountName,
      cardName: cardName,
      destinationName: destinationName,
      categoryName: categoryName,
      paymentMethodName: paymentMethodName,
      isDeleting: isDeleting,
    );
  }

  @override
  List<Object?> get props => [release, access, accountName, cardName, destinationName, categoryName, paymentMethodName, isDeleting];
}

class ReleaseDetailErrorState extends ReleaseDetailState {
  final String message;
  const ReleaseDetailErrorState( this.message );

  @override
  List<Object?> get props => [message];
}

/// One-shot error shown by the page (the detail stays on the screen).
class ReleaseDetailMessageState extends ReleaseDetailState {
  final String message;
  const ReleaseDetailMessageState( this.message );

  @override
  List<Object?> get props => [message];
}

class ReleaseDetailDeletedState extends ReleaseDetailState {
  const ReleaseDetailDeletedState();
}
