import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:ithring_vest/design_system/style/theme/app_semantic_colors.dart';
import 'package:ithring_vest/design_system/widgets/default_button.dart';
import 'package:ithring_vest/design_system/widgets/release_tile_widget.dart';
import 'package:ithring_vest/modules/releases/app/cubit/release_detail_cubit.dart';
import 'package:ithring_vest/modules/releases/app/widgets/release_notice_widget.dart';
import 'package:material_ui/material_ui.dart';

/// Data of a release, with the actions allowed for it.
class ReleaseDetailWidget extends StatelessWidget {
  final ReleaseDetailReadyState state;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  const ReleaseDetailWidget({ super.key, required this.state, required this.onEdit, required this.onDelete });

  @override
  Widget build(BuildContext context) {

    final theme = Theme.of(context);
    final release = state.release;
    final type = release.type;
    final notice = state.access.messageKey;
    final categoryName = state.categoryName;
    final paymentMethodName = state.paymentMethodName;
    // An inactive account or card, or a deleted category, has no name to show.
    final unavailable = FlutterI18n.translate(context, "pages.releases.detail.unavailable");

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 16,
        children: [

          // Icon, description, date and the signed amount, as in the lists.
          ReleaseTileWidget(release: release),

          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: theme.cardColor,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppSemanticColors.of(context).subtleBorder),
            ),
            child: Column(
              children: [

                _DetailRow(label: "type", value: FlutterI18n.translate(context, "pages.releases.types.${type.key}")),

                if ( release.isCredit )
                  _DetailRow(label: "card", value: state.cardName ?? unavailable)
                else
                  _DetailRow(label: ( type.isTransfer ) ? "origin" : "account", value: state.accountName ?? unavailable),

                if ( type.isTransfer || type.isInvestment )
                  _DetailRow(label: ( type.isTransfer ) ? "destination" : "asset", value: state.destinationName ?? unavailable),

                if ( type.hasCategory )
                  _DetailRow(label: "category", value: ( categoryName == null ) ? unavailable : FlutterI18n.translate(context, categoryName)),

                if ( type.isExpense )
                  _DetailRow(label: "payment", value: ( paymentMethodName == null ) ? unavailable : FlutterI18n.translate(context, paymentMethodName)),

              ],
            ),
          ),

          if ( notice != null )
            ReleaseNoticeWidget(text: notice),

          if ( state.access.canEdit )
            DefaultButton(
              function: onEdit,
              text: "pages.releases.detail.edit",
            ),

          if ( state.access.canDelete )
            Center(
              child: TextButton.icon(
                onPressed: onDelete,
                style: TextButton.styleFrom(
                  foregroundColor: theme.colorScheme.error,
                  minimumSize: const Size(48, 48),
                ),
                icon: const Icon(Icons.delete_outline),
                label: Text(FlutterI18n.translate(context, "pages.releases.detail.delete")),
              ),
            ),

        ],
      ),
    );
  }
}

/// [label] is the last part of `pages.releases.detail.fields.<label>`.
class _DetailRow extends StatelessWidget {
  final String label;
  final String value;
  const _DetailRow({ required this.label, required this.value });

  @override
  Widget build(BuildContext context) {

    final theme = Theme.of(context);

    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 16,
          children: [

            Expanded(
              child: Text(
                FlutterI18n.translate(context, "pages.releases.detail.fields.$label"),
                style: theme.textTheme.bodyMedium,
              ),
            ),

            Expanded(
              child: Text(
                value,
                textAlign: TextAlign.end,
                style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
            ),

          ],
        ),
      ),
    );
  }
}
