import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:ithring_vest/core/domain/source/local/injection/injection.dart';
import 'package:ithring_vest/design_system/widgets/dialog_widget.dart';
import 'package:ithring_vest/design_system/widgets/ithring_vest_widget.dart';
import 'package:ithring_vest/design_system/widgets/toast_widget.dart';
import 'package:ithring_vest/design_system/widgets/verify_connection_widget.dart';
import 'package:ithring_vest/modules/auth/app/login/cubit/login_cubit.dart';
import 'package:ithring_vest/modules/auth/routes/auth_path.dart';
import 'package:ithring_vest/modules/dashboard/routes/dash_path.dart';
import 'package:ithring_vest/session.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {

  @override
  Widget build(BuildContext context) {

    final theme = Theme.of(context);

    return BlocProvider(
      create: (create) => getIt<LoginCubit>(),
      child: BlocConsumer<LoginCubit, LoginState>(
        listener: ( context, state ) {
          if ( state is LoginSuccessState ) {
            return Session.navigation.go(
              ( state.isRegisterFinished )
                ? DashPath().dashboard
                : AuthPath.registerPath.register,
            );
          }

          if ( state is LoginInitialState && state.info != null ) {
            showSuccess(state.info ?? "");
          }
        },
        builder: ( builder, state ) {

          final cubit = BlocProvider.of<LoginCubit>(builder);
          final obscurePassword = (state is LoginInitialState) ? state.obscurePassword : true;
          final rememberMe = (state is LoginInitialState) ? state.rememberMe : true;
          final String? error = (state is LoginInitialState) ? state.error : null;

          return VerifyConnectionWidget(
            isLoading: state is LoginLoadingState,
            child: SingleChildScrollView(
              child: Form(
                key: cubit.formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [

                    const SizedBox(height: 40),

                    Center(
                      child: const IthringVestWidget(),
                    ),

                    const SizedBox(height: 40),

                    Text(
                      FlutterI18n.translate(context, "pages.login.login.welcome"),
                      style: theme.textTheme.headlineSmall,
                    ),

                    const SizedBox(height: 12),

                    Text(
                      FlutterI18n.translate(context, "pages.login.login.subtitle"),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        height: 1.5,
                      ),
                    ),

                    const SizedBox(height: 32),

                    TextFormField(
                      controller: cubit.emailController,
                      keyboardType: TextInputType.emailAddress,
                      validator: (value) => Session.fieldsValidation.validateEmail(value ?? ""),
                      textInputAction: TextInputAction.next,
                      decoration: InputDecoration(
                        labelText: FlutterI18n.translate(context, "fields.email.label"),
                        hintText: FlutterI18n.translate(context, "fields.email.hint"),
                        suffixIcon: Padding(
                          padding: const EdgeInsets.only(right: 16),
                          child: Icon(
                            Icons.mail_outline,
                            color: theme.colorScheme.tertiary,
                          ),
                        ),
                      ),
                      style: theme.textTheme.bodyLarge,
                    ),

                    const SizedBox(height: 16),

                    TextFormField(
                      controller: cubit.passwordController,
                      obscureText: obscurePassword,
                      validator: (value) => Session.fieldsValidation.validatePassword(value ?? ""),
                      decoration: InputDecoration(
                        labelText: FlutterI18n.translate(context, "fields.password.label"),
                        hintText: FlutterI18n.translate(context, "fields.password.hint"),
                        suffixIcon: GestureDetector(
                          onTap: cubit.togglePwdVisibility,
                          child: Padding(
                            padding: const EdgeInsets.only(right: 16),
                            child: Icon(
                              obscurePassword
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                              color: theme.colorScheme.tertiary,
                            ),
                          ),
                        ),
                      ),
                      style: theme.textTheme.bodyLarge,
                    ),

                    Visibility(
                      visible: error != null,
                      child: Padding(
                        padding: EdgeInsets.only( top: 16 ),
                        child: Text(
                          FlutterI18n.translate(context, error ?? ""),
                          style: theme.textTheme.labelMedium!.apply(
                            color: theme.colorScheme.error,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 16),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [

                        Row(
                          children: [

                            Checkbox(
                              value: rememberMe,
                              onChanged: (value) => cubit.toggleRemember(value ?? false),
                            ),

                            Text(
                              FlutterI18n.translate(context, "pages.login.login.remember_me"),
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: theme.colorScheme.onPrimary,
                              ),
                            ),

                          ],
                        ),

                        GestureDetector(
                          onTap: () => _showForgotPasswordDialog(context, cubit),
                          child: Text(
                            FlutterI18n.translate(context, "pages.login.login.forgot_password"),
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.primaryColor,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),

                      ],
                    ),

                    const SizedBox(height: 32),

                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: cubit.validateFields,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: theme.primaryColor,
                        ),
                        child: Text(
                          FlutterI18n.translate(context, "pages.login.login.enter_button"),
                          style: theme.textTheme.bodyLarge?.copyWith(
                            color: theme.scaffoldBackgroundColor,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 24),

                    GestureDetector(
                      onTap: () => Session.navigation.push(AuthPath.registerPath.register),
                      child: Center(
                        child: RichText(
                          text: TextSpan(
                            text: FlutterI18n.translate(context, "pages.login.login.no_account"),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurface,
                            ),
                            children: [

                              TextSpan(
                                text: FlutterI18n.translate(context, "pages.login.login.create_account"),
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.primaryColor,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),

                            ],
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 40),

                  ],
                ),
              ),
            ),
          );

        },
      ),
    );
  }

  Future<void> _showForgotPasswordDialog( BuildContext context, LoginCubit cubit ) async {
    await showCustomDialog(
      _ForgotPasswordDialog(
        initialEmail: cubit.emailController.text,
        onConfirm: cubit.forgotPassword,
      ),
    );
  }
}

/// Owns its e-mail controller and disposes it only when the dialog leaves the tree
/// (disposing right after `showCustomDialog` broke the closing animation).
class _ForgotPasswordDialog extends StatefulWidget {
  const _ForgotPasswordDialog({ required this.initialEmail, required this.onConfirm });

  final String initialEmail;
  final Future<void> Function( String email ) onConfirm;

  @override
  State<_ForgotPasswordDialog> createState() => _ForgotPasswordDialogState();
}

class _ForgotPasswordDialogState extends State<_ForgotPasswordDialog> {

  late final TextEditingController _emailController = TextEditingController(text: widget.initialEmail);

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return showDefaultDialog(
        title: "pages.login.login.forgot_password",
        body: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            Text(
              FlutterI18n.translate(context, "pages.login.login.forgot_password_subtitle"),
              style: Theme.of(context).textTheme.bodyMedium,
            ),

            const SizedBox(height: 12),

            TextField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(
                labelText: FlutterI18n.translate(context, "fields.email.label"),
                hintText: FlutterI18n.translate(context, "fields.email.hint"),
              ),
            ),

          ],
        ),
        confirmFunction: () => widget.onConfirm(_emailController.text),
    );
  }
}
