import 'package:cobrago_driver/core/l10n/l10n.dart';
import 'package:cobrago_driver/features/auth_session/presentation/auth_bloc.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// The deactivated screen of `DRV-F01` section 3.3 (Q-021, O-16).
///
/// The driver cannot reactivate themselves, so the message plus sign-out is
/// the whole screen: nothing else is reachable or actionable.
class DeactivatedPage extends StatelessWidget {
  const DeactivatedPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    l10n.deactivatedTitle,
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 16),
                  Text(l10n.deactivatedMessage),
                  const SizedBox(height: 32),
                  FilledButton(
                    key: const Key('signOut'),
                    onPressed: () =>
                        context.read<AuthBloc>().add(const SignOutRequested()),
                    child: Text(l10n.signOutButton),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
