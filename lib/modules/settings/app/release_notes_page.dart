import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:ithring_vest/core/domain/source/local/injection/injection.dart';
import 'package:ithring_vest/design_system/widgets/verify_connection_widget.dart';
import 'package:ithring_vest/modules/settings/app/cubit/release_notes_cubit.dart';
import 'package:ithring_vest/modules/settings/app/widgets/release_note_card_widget.dart';
import 'package:material_ui/material_ui.dart';

/// "Novidades": what changed in each app version, one card per version (newest first).
class ReleaseNotesPage extends StatelessWidget {
  const ReleaseNotesPage({ super.key });

  @override
  Widget build(BuildContext context) {

    final languageCode = Localizations.localeOf(context).languageCode;

    return BlocProvider(
      create: ( _ ) => getIt<ReleaseNotesCubit>()..load(languageCode),
      child: BlocBuilder<ReleaseNotesCubit, ReleaseNotesState>(
        builder: ( context, state ) {

          return VerifyConnectionWidget(
            keyAppBar: "pages.release_notes.app_bar",
            child: switch ( state ) {
              ReleaseNotesSuccessState() => _ReleaseNotesContentWidget(state: state),
              ReleaseNotesErrorState() => _ReleaseNotesMessageWidget(
                message: "pages.release_notes.load_error",
                onRetry: () => BlocProvider.of<ReleaseNotesCubit>(context).load(languageCode),
              ),
              _ => const Center(child: CircularProgressIndicator()),
            },
          );

        },
      ),
    );
  }
}

class _ReleaseNotesContentWidget extends StatelessWidget {
  final ReleaseNotesSuccessState state;
  const _ReleaseNotesContentWidget({ required this.state });

  @override
  Widget build(BuildContext context) {

    final theme = Theme.of(context);

    if ( state.notes.isEmpty ) {
      return const _ReleaseNotesMessageWidget(message: "pages.release_notes.empty");
    }

    return ListView.separated(
      padding: const EdgeInsets.only(bottom: 16),
      itemCount: state.notes.length + 1,
      separatorBuilder: ( _, __ ) => const SizedBox(height: 16),
      itemBuilder: ( context, index ) {

        if ( index == 0 ) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 4,
            children: [

              Semantics(
                header: true,
                child: Text(
                  FlutterI18n.translate(context, "pages.release_notes.title"),
                  style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600),
                ),
              ),

              Text(
                FlutterI18n.translate(context, "pages.release_notes.subtitle"),
                style: theme.textTheme.bodyMedium,
              ),

            ],
          );
        }

        final note = state.notes[index - 1];
        return ReleaseNoteCardWidget(
          note: note,
          isCurrent: note.isVersion(state.currentVersion),
        );

      },
    );
  }
}

class _ReleaseNotesMessageWidget extends StatelessWidget {
  final String message;
  final VoidCallback? onRetry;
  const _ReleaseNotesMessageWidget({ required this.message, this.onRetry });

  @override
  Widget build(BuildContext context) {

    final retry = onRetry;

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 12,
        children: [

          Text(
            FlutterI18n.translate(context, message),
            style: Theme.of(context).textTheme.bodyMedium,
            textAlign: TextAlign.center,
          ),

          if ( retry != null )
            FilledButton(
              onPressed: retry,
              style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
              child: Text(FlutterI18n.translate(context, "shared.try_again")),
            ),

        ],
      ),
    );
  }
}
