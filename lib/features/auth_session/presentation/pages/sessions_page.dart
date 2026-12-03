import 'package:cobrago_driver/core/error/failure.dart';
import 'package:cobrago_driver/core/l10n/failure_messages.dart';
import 'package:cobrago_driver/core/l10n/l10n.dart';
import 'package:cobrago_driver/core/time/iqaluit_time.dart';
import 'package:cobrago_driver/features/auth_session/presentation/auth_bloc.dart';
import 'package:cobrago_driver/features/auth_session/presentation/sessions_bloc.dart';
import 'package:cobrago_driver/features/auth_session/presentation/widgets/sign_out_confirmation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// The device-sessions page of `DRV-F01` section 3.2.
///
/// Shows the account's device sessions in Iqaluit time and the two sign-out
/// actions. A failed sign-out-everywhere keeps the session (O-5): the failure
/// is shown on the page and the guard does not redirect (O-10).
class SessionsPage extends StatelessWidget {
  const SessionsPage({required this.iqaluitTime, super.key});

  final IqaluitTime iqaluitTime;

  Future<void> _signOutThisDevice(BuildContext context) async {
    final confirmed = await confirmSignOut(context, everywhere: false);
    if (!context.mounted) return;
    if (confirmed) {
      context.read<AuthBloc>().add(const SignOutRequested());
    }
  }

  Future<void> _signOutEverywhere(BuildContext context) async {
    final confirmed = await confirmSignOut(context, everywhere: true);
    if (!context.mounted) return;
    if (confirmed) {
      context.read<AuthBloc>().add(const SignOutEverywhereRequested());
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.sessionsTitle)),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                BlocBuilder<AuthBloc, AuthBlocState>(
                  buildWhen: (_, state) => state is AuthFailed,
                  builder: (context, state) {
                    if (state is! AuthFailed) return const SizedBox.shrink();
                    return Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        l10n.messageFor(state.failure),
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    );
                  },
                ),
                Expanded(child: _SessionList(iqaluitTime: iqaluitTime)),
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      FilledButton.tonal(
                        key: const Key('signOutThisDevice'),
                        onPressed: () => _signOutThisDevice(context),
                        child: Text(l10n.signOutThisDevice),
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton(
                        key: const Key('signOutEverywhere'),
                        onPressed: () => _signOutEverywhere(context),
                        child: Text(l10n.signOutEverywhere),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SessionList extends StatelessWidget {
  const _SessionList({required this.iqaluitTime});

  final IqaluitTime iqaluitTime;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return BlocBuilder<SessionsBloc, SessionsState>(
      builder: (context, state) {
        return switch (state) {
          SessionsInitial() || SessionsLoading() => const Center(
            child: CircularProgressIndicator(),
          ),
          SessionsFailed(:final failure) => _LoadFailed(failure: failure),
          SessionsLoaded(:final sessions) =>
            sessions.isEmpty
                ? Center(child: Text(l10n.sessionsEmpty))
                : ListView(
                    children: [
                      for (final session in sessions)
                        ListTile(
                          title: Text(session.name),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l10n.sessionCreated(
                                  iqaluitTime.format(session.createdAt),
                                ),
                              ),
                              Text(
                                session.lastUsedAt == null
                                    ? l10n.sessionNeverUsed
                                    : l10n.sessionLastUsed(
                                        iqaluitTime.format(session.lastUsedAt!),
                                      ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
        };
      },
    );
  }
}

class _LoadFailed extends StatelessWidget {
  const _LoadFailed({required this.failure});

  final AppFailure failure;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            l10n.messageFor(failure),
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
          const SizedBox(height: 16),
          FilledButton(
            key: const Key('retry'),
            onPressed: () =>
                context.read<SessionsBloc>().add(const LoadSessions()),
            child: Text(l10n.retryButton),
          ),
        ],
      ),
    );
  }
}
