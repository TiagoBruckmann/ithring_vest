import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:ithring_vest/core/domain/entities/account_entity.dart';
import 'package:ithring_vest/core/domain/usecases/goal_use_case.dart';
import 'package:ithring_vest/design_system/widgets/default_button.dart';
import 'package:ithring_vest/design_system/widgets/toast_widget.dart';
import 'package:ithring_vest/modules/categories/app/cubit/goal_form_cubit.dart';
import 'package:ithring_vest/modules/categories/app/widgets/goal_importance_chips_widget.dart';
import 'package:ithring_vest/session.dart';
import 'package:material_ui/material_ui.dart';

/// Single page form of a goal. The linked account is fixed in the edition.
class GoalFormWidget extends StatefulWidget {
  final GoalFormCubit cubit;
  final GoalFormReadyState state;
  final DateTime today;
  const GoalFormWidget({ super.key, required this.cubit, required this.state, required this.today });

  @override
  State<GoalFormWidget> createState() => _GoalFormWidgetState();
}

class _GoalFormWidgetState extends State<GoalFormWidget> {

  final _formKey = GlobalKey<FormState>();

  /// Furthest deadline offered by the calendar.
  static const int maxDeadlineYears = 50;

  GoalFormCubit get cubit => widget.cubit;

  GoalFormReadyState get state => widget.state;

  void _submit() {
    if ( !( _formKey.currentState?.validate() ?? false ) || state.account == null ) {
      return showError("toast.error.invalid_fields_red_validations");
    }

    cubit.save();
  }

  String? _validateName( String? value ) {
    final error = cubit.validateName(value ?? "");
    return ( error == null ) ? null : FlutterI18n.translate(context, error);
  }

  String? _validateTarget( String? value ) {
    final account = state.account;
    final text = value ?? "";
    final thousandSeparator = account?.thousandSeparator;
    final decimalSeparator = account?.decimalSeparator;
    if ( Session.coinFormatter.exceedsMaxAmount(text, thousandSeparator: thousandSeparator, decimalSeparator: decimalSeparator) ) {
      return FlutterI18n.translate(context, "validations.invalid.amount_above_max");
    }

    final amount = text.trim().isEmpty ? 0 : Session.coinFormatter.maskToInt(text, thousandSeparator: thousandSeparator, decimalSeparator: decimalSeparator);
    return ( amount <= 0 ) ? FlutterI18n.translate(context, "validations.invalid.goal_target") : null;
  }

  String? _validateContribution( String? value ) {
    final account = state.account;
    final isAbove = Session.coinFormatter.exceedsMaxAmount(
      value ?? "",
      thousandSeparator: account?.thousandSeparator,
      decimalSeparator: account?.decimalSeparator,
    );
    return isAbove ? FlutterI18n.translate(context, "validations.invalid.amount_above_max") : null;
  }

  Future<void> _pickDeadline() async {
    final tomorrow = DateTime(widget.today.year, widget.today.month, widget.today.day + 1);
    final current = state.deadline;
    final date = await showDatePicker(
      context: context,
      initialDate: ( current != null && current.isAfter(tomorrow) ) ? current : tomorrow,
      firstDate: tomorrow,
      lastDate: DateTime(widget.today.year + maxDeadlineYears),
    );

    if ( date != null ) {
      cubit.selectDeadline(date);
    }
  }

  OutlineInputBorder _border( { BorderSide? side } ) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: side ?? const BorderSide(),
    );
  }

  InputDecoration _decoration( String? hint ) {
    final errorSide = Theme.of(context).inputDecorationTheme.errorBorder?.borderSide;
    return InputDecoration(
      hintText: ( hint == null ) ? null : FlutterI18n.translate(context, hint),
      border: _border(),
      enabledBorder: _border(),
      focusedBorder: _border(),
      errorBorder: _border(side: errorSide),
      focusedErrorBorder: _border(),
    );
  }

  @override
  Widget build(BuildContext context) {

    final theme = Theme.of(context);
    final deadline = state.deadline;
    final localizations = MaterialLocalizations.of(context);
    final isEnabled = !state.isSaving;

    return SingleChildScrollView(
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [

            const _SectionTitle( text: "pages.goals.form.name" ),

            TextFormField(
              controller: cubit.nameController,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.next,
              maxLength: GoalUseCase.nameMaxLength,
              validator: _validateName,
              enabled: isEnabled,
              decoration: _decoration("pages.goals.form.name_hint"),
            ),

            const _SectionTitle( text: "pages.goals.form.account" ),

            if ( state.accounts.isEmpty )
              Text(
                FlutterI18n.translate(context, "pages.goals.form.no_accounts"),
                style: theme.textTheme.bodyMedium,
              )
            else
              DropdownButtonFormField<AccountEntity>(
                initialValue: state.account,
                isExpanded: true,
                decoration: _decoration(null),
                onChanged: ( state.isUpdating || !isEnabled ) ? null : ( account ) {
                  if ( account != null ) {
                    cubit.selectAccount(account);
                  }
                },
                items: [
                  for ( final account in state.accounts )
                    DropdownMenuItem<AccountEntity>(
                      value: account,
                      child: Text(
                        "${account.name} (${account.coinAcronym ?? ""})",
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
              ),

            Padding(
              padding: const EdgeInsets.only( top: 4, left: 12 ),
              child: Text(
                FlutterI18n.translate(context, "pages.goals.form.account_help"),
                style: theme.textTheme.bodySmall,
              ),
            ),

            const _SectionTitle( text: "pages.goals.form.target" ),

            TextFormField(
              key: ObjectKey(state.targetController),
              controller: state.targetController,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.next,
              validator: _validateTarget,
              enabled: isEnabled,
              decoration: _decoration(null),
            ),

            const _SectionTitle( text: "pages.goals.form.contribution" ),

            TextFormField(
              key: ObjectKey(state.contributionController),
              controller: state.contributionController,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.done,
              validator: _validateContribution,
              enabled: isEnabled,
              decoration: _decoration(null),
            ),

            const _SectionTitle( text: "pages.goals.form.deadline" ),

            Row(
              spacing: 8,
              children: [

                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: isEnabled ? _pickDeadline : null,
                    style: OutlinedButton.styleFrom(minimumSize: const Size(48, 48)),
                    icon: const Icon(Icons.event_outlined),
                    label: Text(
                      ( deadline == null )
                        ? FlutterI18n.translate(context, "pages.goals.form.no_deadline")
                        : localizations.formatMediumDate(deadline),
                    ),
                  ),
                ),

                if ( deadline != null )
                  IconButton(
                    tooltip: FlutterI18n.translate(context, "pages.goals.form.clear_deadline"),
                    onPressed: isEnabled ? () => cubit.selectDeadline(null) : null,
                    icon: const Icon(Icons.close),
                  ),

              ],
            ),

            const _SectionTitle( text: "pages.goals.form.importance" ),

            GoalImportanceChipsWidget(
              selected: state.importance,
              onSelected: isEnabled ? cubit.selectImportance : null,
            ),

            const SizedBox(height: 16),

            DefaultButton(
              function: _submit,
              text: "pages.goals.form.${( state.isUpdating ) ? "btn_update" : "btn_create"}",
            ),

          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle({ required this.text });

  @override
  Widget build(BuildContext context) {

    return Padding(
      padding: const EdgeInsets.only( top: 16, bottom: 8, left: 12 ),
      child: Text(
        FlutterI18n.translate(context, text),
        style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
      ),
    );
  }
}
