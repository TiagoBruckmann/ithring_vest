import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:ithring_vest/core/domain/entities/coin_entity.dart';
import 'package:ithring_vest/core/domain/usecases/category_use_case.dart';
import 'package:ithring_vest/design_system/widgets/default_button.dart';
import 'package:ithring_vest/design_system/widgets/toast_widget.dart';
import 'package:ithring_vest/modules/categories/app/cubit/category_form_cubit.dart';
import 'package:ithring_vest/modules/categories/app/widgets/category_icon_picker_widget.dart';
import 'package:ithring_vest/modules/categories/app/widgets/category_type_chips_widget.dart';
import 'package:ithring_vest/session.dart';
import 'package:material_ui/material_ui.dart';

/// Single page form of a category. In the edition only the monthly limit can be changed.
class CategoryFormWidget extends StatefulWidget {
  final CategoryFormCubit cubit;
  final CategoryFormReadyState state;
  const CategoryFormWidget({ super.key, required this.cubit, required this.state });

  @override
  State<CategoryFormWidget> createState() => _CategoryFormWidgetState();
}

class _CategoryFormWidgetState extends State<CategoryFormWidget> {

  final _formKey = GlobalKey<FormState>();

  CategoryFormCubit get cubit => widget.cubit;

  CategoryFormReadyState get state => widget.state;

  void _submit() {
    if ( !( _formKey.currentState?.validate() ?? false ) ) {
      return showError("toast.error.invalid_fields_red_validations");
    }

    cubit.save();
  }

  String? _validateName( String? value ) {
    final error = cubit.validateName(value ?? "");
    if ( error == null ) {
      return null;
    }

    return FlutterI18n.translate(context, error);
  }

  OutlineInputBorder _border( { BorderSide? side } ) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: side ?? const BorderSide(),
    );
  }

  @override
  Widget build(BuildContext context) {

    final theme = Theme.of(context);
    final isUpdating = state.isUpdating;
    final errorSide = theme.inputDecorationTheme.errorBorder?.borderSide;

    return SingleChildScrollView(
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            if ( isUpdating )
              Padding(
                padding: const EdgeInsets.only( left: 12, bottom: 12 ),
                child: Text(
                  FlutterI18n.translate(context, "pages.categories.form.update_info"),
                  style: theme.textTheme.bodyMedium,
                ),
              ),

            _SectionTitle( text: "fields.category_name.label" ),

            TextFormField(
              controller: cubit.nameController,
              keyboardType: TextInputType.text,
              textInputAction: TextInputAction.next,
              textCapitalization: TextCapitalization.sentences,
              maxLength: ( isUpdating ) ? null : CategoryUseCase.nameMaxLength,
              validator: _validateName,
              enabled: !isUpdating,
              decoration: InputDecoration(
                hintText: FlutterI18n.translate(context, "fields.category_name.hint"),
                border: _border(),
                enabledBorder: _border(),
                focusedBorder: _border(),
                errorBorder: _border(side: errorSide),
                focusedErrorBorder: _border(),
              ),
            ),

            _SectionTitle( text: "pages.categories.form.type" ),

            Padding(
              padding: const EdgeInsets.symmetric( horizontal: 12 ),
              child: CategoryTypeChipsWidget(
                selected: state.type,
                onSelected: ( isUpdating ) ? null : cubit.selectType,
              ),
            ),

            _SectionTitle( text: "pages.categories.form.coin" ),

            // The currency of an existing category cannot be changed (it may already have expenses).
            PopupMenuButton<CoinEntity>(
              enabled: !isUpdating,
              initialValue: state.coin,
              onSelected: cubit.selectCoin,
              tooltip: FlutterI18n.translate(context, "pages.categories.form.coin"),
              child: Card(
                elevation: 0,
                color: theme.inputDecorationTheme.fillColor,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                  side: theme.inputDecorationTheme.border?.borderSide ?? const BorderSide(),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  child: Row(
                    children: [

                      Expanded(
                        child: Text(
                          "${state.coin.acronym} - ${FlutterI18n.translate(context, state.coin.name)}",
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),

                      const SizedBox(width: 8),

                      const Icon(
                        Icons.keyboard_arrow_down,
                      ),

                    ],
                  ),
                ),
              ),
              itemBuilder: ( builder ) {

                return state.coins.map(( coin ) {
                  return PopupMenuItem<CoinEntity>(
                    value: coin,
                    child: Text(
                      "${coin.acronym} - ${FlutterI18n.translate(context, coin.name)}",
                    ),
                  );
                }).toList();

              },
            ),

            _SectionTitle( text: "pages.categories.form.monthly_limit" ),

            TextFormField(
              controller: state.limitController,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.done,
              validator: ( value ) => Session.fieldsValidation.validateValueLimitCategory(
                value ?? "",
                thousandSeparator: state.coin.thousandSeparator,
                decimalSeparator: state.coin.decimalSeparator,
              ),
              decoration: InputDecoration(
                border: _border(),
                enabledBorder: _border(),
                focusedBorder: _border(),
                errorBorder: _border(side: errorSide),
                focusedErrorBorder: _border(),
              ),
            ),

            if ( !isUpdating && state.icons.isNotEmpty ) ...[

              _SectionTitle( text: "pages.categories.form.icon" ),

              Padding(
                padding: const EdgeInsets.symmetric( horizontal: 12 ),
                child: CategoryIconPickerWidget(
                  icons: state.icons,
                  selected: state.icon,
                  onSelected: cubit.selectIcon,
                ),
              ),

            ],

            DefaultButton(
              function: _submit,
              text: "pages.categories.form.${( isUpdating ) ? "btn_update" : "btn_create"}",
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
      padding: const EdgeInsets.fromLTRB( 12, 16, 0, 5 ),
      child: Text(
        FlutterI18n.translate(context, text),
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
