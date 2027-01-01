import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'notice_inbox.dart';
import '../../core/connected/rental_api.dart';
import '../../core/services/pilot_messaging_service.dart';
import '../../l10n/generated/app_localizations.dart';
import 'session_cubit.dart';
import 'workspace_shell.dart';

class AccountGate extends StatelessWidget {
  const AccountGate({super.key, required this.notices, this.messaging});
  final NoticeInbox notices;
  final PilotMessagingService? messaging;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return BlocBuilder<SessionCubit, SessionState>(
      builder: (context, s) {
        final cubit = context.read<SessionCubit>();
        switch (s.phase) {
          case SessionPhase.ready:
            return WorkspaceShell(
              key: ValueKey((s.account!.uid, s.workspace)),
              account: s.account!,
              workspace: s.workspace!,
              api: cubit.api!,
              messaging: messaging,
              notices: notices,
            );
          case SessionPhase.starting:
          case SessionPhase.loadingProfile:
            return Scaffold(
              body: Center(
                child: Semantics(
                  label: l10n.accountSigningIn,
                  child: const CircularProgressIndicator(),
                ),
              ),
            );
          case SessionPhase.signedOut:
            return _Centered(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: AspectRatio(
                    aspectRatio: 1.9,
                    child: Image.asset(
                      'assets/explore/cafe.jpg',
                      fit: BoxFit.cover,
                      excludeFromSemantics: true,
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  l10n.welcomeTitle,
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: const Color(0xff172d28),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  l10n.welcomeBody,
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
                const SizedBox(height: 24),
                if (s.errorCode != null) ...[
                  Text(
                    s.errorCode == 'sign_out_failed'
                        ? l10n.signOutFailed
                        : l10n.accountSignInFailed,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                ],
                FilledButton(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                  ),
                  onPressed: s.errorCode == "sign_out_failed"
                      ? cubit.signOut
                      : cubit.signIn,
                  child: Text(
                    s.errorCode == "sign_out_failed"
                        ? l10n.accountSignOut
                        : l10n.accountContinueGoogle,
                  ),
                ),
              ],
            );
          case SessionPhase.chooseWorkspace:
            return _Centered(
              children: [
                Text(
                  l10n.accountChooseTitle,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 24),
                FilledButton(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                  ),
                  onPressed: () => cubit.enable(Workspace.renter),
                  child: Text(l10n.accountChooseRent),
                ),
                const SizedBox(height: 12),
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                  ),
                  onPressed: () => cubit.enable(Workspace.host),
                  child: Text(l10n.accountChooseHost),
                ),
                TextButton(
                  onPressed: cubit.signOut,
                  child: Text(l10n.accountSignOut),
                ),
              ],
            );
          case SessionPhase.failed:
            return _Centered(
              children: [
                Text(l10n.accountProfileFailed, textAlign: TextAlign.center),
                const SizedBox(height: 16),
                FilledButton(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                  ),
                  onPressed: cubit.refreshProfile,
                  child: Text(l10n.accountRetry),
                ),
                TextButton(
                  onPressed: cubit.signOut,
                  child: Text(l10n.accountSignOut),
                ),
              ],
            );
        }
      },
    );
  }
}

class _Centered extends StatelessWidget {
  const _Centered({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsetsDirectional.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: children,
            ),
          ),
        ),
      ),
    ),
  );
}
