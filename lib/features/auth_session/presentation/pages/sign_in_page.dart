import 'package:cobrago_driver/core/error/failure.dart';
import 'package:cobrago_driver/core/l10n/failure_messages.dart';
import 'package:cobrago_driver/core/l10n/l10n.dart';
import 'package:cobrago_driver/features/auth_session/presentation/auth_bloc.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// The sign-in page of `DRV-F01` sections 2 and 3.1.
///
/// One identifier field and one password field, because the API takes a single
/// login (I-23); no client-side format validation, the server owns that.
class SignInPage extends StatefulWidget {
  const SignInPage({super.key});

  @override
  State<SignInPage> createState() => _SignInPageState();
}

class _SignInPageState extends State<SignInPage> {
  final TextEditingController _identifier = TextEditingController();
  final TextEditingController _password = TextEditingController();

  @override
  void dispose() {
    _identifier.dispose();
    _password.dispose();
    super.dispose();
  }

  bool get _canSubmit =>
      _identifier.text.isNotEmpty && _password.text.isNotEmpty;

  void _submit() {
    context.read<AuthBloc>().add(
      SignInSubmitted(identifier: _identifier.text, password: _password.text),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final state = context.watch<AuthBloc>().state;
    final submitting = state is AuthSubmitting;
    final expired = state is AuthSessionExpired;
    final failure = switch (state) {
      AuthFailed(:final failure) => failure,
      _ => null,
    };
    // A 422 marks the fields, not the page (I-16): the backend text is never
    // shown, and the failure type carries no field identity.
    final fieldErrors = failure is ValidationFailure;
    // A 401 answering this form means the details were wrong; the same code
    // on a protected route arrives as `AuthSessionExpired` instead
    // (`DRV-F01` sections 3.4 and 8).
    final pageFailure = failure != null && !fieldErrors ? failure : null;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      l10n.signInTitle,
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    if (expired) ...[
                      const SizedBox(height: 8),
                      Text(l10n.sessionExpiredMessage),
                    ],
                    const SizedBox(height: 24),
                    TextField(
                      key: const Key('identifierField'),
                      controller: _identifier,
                      enabled: !submitting,
                      autofocus: true,
                      decoration: InputDecoration(
                        labelText: l10n.identifierLabel,
                        errorText: fieldErrors
                            ? l10n.validationFieldError
                            : null,
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      key: const Key('passwordField'),
                      controller: _password,
                      enabled: !submitting,
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: l10n.passwordLabel,
                        errorText: fieldErrors
                            ? l10n.validationFieldError
                            : null,
                      ),
                      onChanged: (_) => setState(() {}),
                      onSubmitted: _canSubmit && !submitting
                          ? (_) => _submit()
                          : null,
                    ),
                    if (pageFailure != null) ...[
                      const SizedBox(height: 16),
                      Text(
                        pageFailure is UnauthenticatedFailure
                            ? l10n.signInInvalid
                            : l10n.messageFor(pageFailure),
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ],
                    const SizedBox(height: 24),
                    FilledButton(
                      key: const Key('signInButton'),
                      onPressed: _canSubmit && !submitting ? _submit : null,
                      child: submitting
                          ? const SizedBox(
                              height: 24,
                              width: 24,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                              ),
                            )
                          : Text(l10n.signInButton),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      l10n.signInNoRecovery,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
