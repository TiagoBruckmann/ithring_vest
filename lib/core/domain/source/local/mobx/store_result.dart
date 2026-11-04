/// Outcome of a store action. Stores never navigate nor show toasts: the UI reacts to it.
/// Every action creates a new instance, so MobX reactions fire even for repeated messages.
sealed class StoreResult {
  final String message;
  const StoreResult( this.message );
}

class StoreSuccess extends StoreResult {
  const StoreSuccess( super.message );
}

class StoreFailure extends StoreResult {
  const StoreFailure( super.message );
}
