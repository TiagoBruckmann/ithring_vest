import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:flutter_mobx/flutter_mobx.dart';
import 'package:ithring_vest/core/domain/entities/coin_entity.dart';
import 'package:ithring_vest/core/domain/source/local/injection/injection.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/user/user_mobx.dart';
import 'package:ithring_vest/core/routes/paths/auth_path.dart';
import 'package:ithring_vest/core/routes/paths/settings_path.dart';
import 'package:ithring_vest/design_system/widgets/dialog_widget.dart';
import 'package:ithring_vest/design_system/widgets/store_result_listener.dart';
import 'package:ithring_vest/design_system/widgets/toast_widget.dart';
import 'package:ithring_vest/design_system/widgets/verify_connection_widget.dart';
import 'package:ithring_vest/modules/settings/app/cubit/settings_cubit.dart';
import 'package:ithring_vest/modules/settings/app/widgets/account_action_widget.dart';
import 'package:ithring_vest/modules/settings/app/widgets/delete_account_dialog.dart';
import 'package:ithring_vest/modules/settings/app/widgets/main_coin_sheet.dart';
import 'package:ithring_vest/modules/settings/app/widgets/profile_header_widget.dart';
import 'package:ithring_vest/modules/settings/app/widgets/settings_section_widget.dart';
import 'package:ithring_vest/modules/settings/app/widgets/settings_tile_widget.dart';
import 'package:ithring_vest/session.dart';
import 'package:material_ui/material_ui.dart';

/// User settings, opened from the user's name in the dashboard: profile, preferences (main
/// currency), support, about the app, account deletion and sign out.
class SettingsPage extends StatefulWidget {
  const SettingsPage({ super.key });

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {

  final _userMobx = getIt<UserMobx>();
  bool _isDeleting = false;

  void _onState( BuildContext context, SettingsState state ) {
    if ( state is! SettingsMessageState ) {
      return;
    }

    if ( state.isError ) {
      return showError(state.message);
    }

    showSuccess(state.message);
  }

  Future<void> _chooseCoin( BuildContext context, SettingsCubit cubit, List<CoinEntity> coins ) async {
    final currentAcronym = _userMobx.user.coinAcronym;
    final coin = await MainCoinSheet.show(context, coins: coins, currentAcronym: currentAcronym);
    if ( coin == null || coin.acronym == currentAcronym || !context.mounted ) {
      return;
    }

    await showCustomDialog(
      showDefaultDialog(
        title: "pages.settings.preferences.confirm_title",
        body: Text(
          FlutterI18n.translate(context, "pages.settings.preferences.confirm_body", translationParams: { "coin": coin.acronym }),
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        confirmFunction: () => cubit.changeCoin(coin),
      ),
    );
  }

  Future<void> _deleteAccount() async {
    await showCustomDialog(
      DeleteAccountDialog(onConfirm: _confirmDeletion),
    );
  }

  Future<void> _confirmDeletion( String password ) async {
    setState(() => _isDeleting = true);
    await _userMobx.deleteAccount(password);
    if ( mounted ) {
      setState(() => _isDeleting = false);
    }
  }

  Future<void> _logout( BuildContext context ) async {
    await showCustomDialog(
      showDefaultDialog(
        title: "modal.logout.title",
        body: Text(
          FlutterI18n.translate(context, "modal.logout.subtitle"),
          style: Theme.of(context).textTheme.titleSmall,
          textAlign: TextAlign.start,
        ),
        confirmFunction: _userMobx.logout,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {

    return StoreResultListener(
      select: () => _userMobx.result,
      onSuccess: ( _ ) => Session.navigation.go(AuthPath.loginPath.presentation),
      child: BlocProvider(
        create: ( _ ) => getIt<SettingsCubit>()..load(),
        child: BlocConsumer<SettingsCubit, SettingsState>(
          listener: _onState,
          buildWhen: ( previous, next ) => next is! SettingsMessageState,
          builder: ( context, state ) {

            final cubit = BlocProvider.of<SettingsCubit>(context);
            final isSaving = ( state is SettingsSuccessState ) && state.isSaving;

            return VerifyConnectionWidget(
              keyAppBar: "pages.settings.app_bar",
              isLoading: isSaving || _isDeleting,
              child: switch ( state ) {
                SettingsSuccessState() => _SettingsContentWidget(
                  userMobx: _userMobx,
                  version: state.version,
                  onChooseCoin: () => _chooseCoin(context, cubit, state.coins),
                  onDeleteAccount: _deleteAccount,
                  onLogout: () => _logout(context),
                ),
                SettingsErrorState() => _SettingsErrorWidget(onRetry: cubit.load),
                _ => const Center(child: CircularProgressIndicator()),
              },
            );

          },
        ),
      ),
    );
  }
}

class _SettingsContentWidget extends StatelessWidget {
  final UserMobx userMobx;
  final String version;
  final VoidCallback onChooseCoin;
  final VoidCallback onDeleteAccount;
  final VoidCallback onLogout;
  const _SettingsContentWidget({ required this.userMobx, required this.version, required this.onChooseCoin, required this.onDeleteAccount, required this.onLogout });

  @override
  Widget build(BuildContext context) {

    final theme = Theme.of(context);

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [

          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 4,
            children: [

              Semantics(
                header: true,
                child: Text(
                  FlutterI18n.translate(context, "pages.settings.title"),
                  style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600),
                ),
              ),

              Text(
                FlutterI18n.translate(context, "pages.settings.subtitle"),
                style: theme.textTheme.bodyMedium,
              ),

            ],
          ),

          Observer(
            builder: ( _ ) => ProfileHeaderWidget(user: userMobx.user),
          ),

          SettingsSectionWidget(
            title: "pages.settings.preferences.title",
            icon: Icons.tune_rounded,
            children: [

              Observer(
                builder: ( _ ) {
                  final user = userMobx.user;
                  return SettingsTileWidget(
                    title: "pages.settings.preferences.main_coin",
                    subtitle: "pages.settings.preferences.main_coin_subtitle",
                    icon: Icons.currency_exchange_rounded,
                    value: "${user.coinAcronym} · ${user.coinSymbol}",
                    onTap: onChooseCoin,
                  );
                },
              ),

            ],
          ),

          const SettingsSectionWidget(
            title: "pages.settings.support.title",
            icon: Icons.headset_mic_outlined,
            children: [

              SettingsTileWidget(
                title: "pages.settings.support.help_center",
                subtitle: "pages.settings.support.help_center_subtitle",
                icon: Icons.help_outline_rounded,
                isComingSoon: true,
              ),

              SettingsTileWidget(
                title: "pages.settings.support.contact",
                subtitle: "pages.settings.support.contact_subtitle",
                icon: Icons.chat_bubble_outline_rounded,
                isComingSoon: true,
              ),

              SettingsTileWidget(
                title: "pages.settings.support.feedback",
                subtitle: "pages.settings.support.feedback_subtitle",
                icon: Icons.rate_review_outlined,
                isComingSoon: true,
              ),

              SettingsTileWidget(
                title: "pages.settings.support.report_problem",
                subtitle: "pages.settings.support.report_problem_subtitle",
                icon: Icons.report_problem_outlined,
                isComingSoon: true,
              ),

            ],
          ),

          SettingsSectionWidget(
            title: "pages.settings.about.title",
            icon: Icons.info_outline_rounded,
            children: [

              SettingsTileWidget(
                title: "pages.settings.about.version",
                icon: Icons.verified_outlined,
                value: version,
              ),

              SettingsTileWidget(
                title: "pages.settings.about.news",
                subtitle: "pages.settings.about.news_subtitle",
                icon: Icons.new_releases_outlined,
                onTap: () => unawaited(Session.navigation.push(SettingsPath().releaseNotes)),
              ),

              const SettingsTileWidget(
                title: "pages.settings.about.privacy_policy",
                icon: Icons.privacy_tip_outlined,
                isComingSoon: true,
              ),

              const SettingsTileWidget(
                title: "pages.settings.about.terms_of_use",
                icon: Icons.description_outlined,
                isComingSoon: true,
              ),

            ],
          ),

          AccountActionWidget(
            title: "pages.settings.delete_account.title",
            subtitle: "pages.settings.delete_account.subtitle",
            icon: Icons.delete_outline_rounded,
            onTap: onDeleteAccount,
          ),

          AccountActionWidget(
            title: "pages.settings.logout.title",
            subtitle: "pages.settings.logout.subtitle",
            icon: Icons.logout_rounded,
            onTap: onLogout,
          ),

          const SizedBox(height: 8),

        ],
      ),
    );
  }
}

class _SettingsErrorWidget extends StatelessWidget {
  final VoidCallback onRetry;
  const _SettingsErrorWidget({ required this.onRetry });

  @override
  Widget build(BuildContext context) {

    final theme = Theme.of(context);

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 12,
        children: [

          Text(
            FlutterI18n.translate(context, "pages.settings.load_error"),
            style: theme.textTheme.bodyMedium,
            textAlign: TextAlign.center,
          ),

          FilledButton(
            onPressed: onRetry,
            style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
            child: Text(FlutterI18n.translate(context, "shared.try_again")),
          ),

        ],
      ),
    );
  }
}
