import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:ithring_vest/core/domain/entities/category_entity.dart';
import 'package:ithring_vest/core/domain/source/local/injection/injection.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/categories/category_mobx.dart';
import 'package:ithring_vest/design_system/widgets/dialog_widget.dart';
import 'package:ithring_vest/design_system/widgets/toast_widget.dart';
import 'package:ithring_vest/design_system/widgets/verify_connection_widget.dart';
import 'package:ithring_vest/modules/categories/app/cubit/category_form_cubit.dart';
import 'package:ithring_vest/modules/categories/app/widgets/category_form_widget.dart';
import 'package:ithring_vest/session.dart';
import 'package:material_ui/material_ui.dart';

/// Creates a category ([category] null) or edits the monthly limit of [category].
class CreateUpdCategoryPage extends StatelessWidget {
  final CategoryEntity? category;
  const CreateUpdCategoryPage({ super.key, this.category });

  /// Names shown in the month, used to block a repeated name (default categories store an i18n key).
  List<String> _takenNames( BuildContext context ) {
    return getIt<CategoryMobx>().categoriesList
        .map((item) => FlutterI18n.translate(context, item.name))
        .toList();
  }

  Future<void> _confirmDelete( BuildContext context, CategoryFormCubit cubit ) async {
    await showCustomDialog(
      showDefaultDialog(
        title: "modal.delete_category.title",
        body: Text(
          FlutterI18n.translate(context, "modal.delete_category.subtitle"),
          style: Theme.of(context).textTheme.titleSmall,
        ),
        confirmFunction: cubit.delete,
      ),
    );
  }

  void _onState( BuildContext context, CategoryFormState state ) {
    if ( state is CategoryFormErrorState ) {
      return showError(state.message);
    }

    if ( state is CategoryFormSuccessState ) {
      showSuccess(state.message);
      unawaited(getIt<CategoryMobx>().getCategories(forceRefresh: true));
      Session.navigation.pop();
    }
  }

  @override
  Widget build(BuildContext context) {

    final current = category;
    // Translated here: the provider `create` cannot depend on inherited widgets (localizations).
    final categoryName = ( current == null ) ? "" : FlutterI18n.translate(context, current.name);
    final takenNames = ( current == null ) ? _takenNames(context) : const <String>[];

    return BlocProvider(
      create: ( _ ) => getIt<CategoryFormCubit>()..load(
        category: current,
        categoryName: categoryName,
        takenNames: takenNames,
      ),
      child: BlocConsumer<CategoryFormCubit, CategoryFormState>(
        listener: _onState,
        buildWhen: ( previous, next ) => next is! CategoryFormErrorState,
        builder: ( context, state ) {

          final cubit = BlocProvider.of<CategoryFormCubit>(context);
          final isSaving = state is CategoryFormReadyState && state.isSaving;

          return VerifyConnectionWidget(
            isLoading: state is! CategoryFormReadyState || isSaving,
            keyAppBar: "pages.categories.form.${( current == null ) ? "create_title" : "update_title"}",
            actionWidgets: [

              if ( current != null )
                IconButton(
                  tooltip: FlutterI18n.translate(context, "modal.delete_category.title"),
                  onPressed: () => _confirmDelete(context, cubit),
                  icon: const Icon(
                    Icons.delete_outline,
                  ),
                ),

            ],
            child: ( state is CategoryFormReadyState )
              ? CategoryFormWidget(cubit: cubit, state: state)
              : const SizedBox.shrink(),
          );

        },
      ),
    );
  }
}
