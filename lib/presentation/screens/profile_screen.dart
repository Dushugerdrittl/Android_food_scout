import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/result.dart';
import '../../domain/entities/auth_user.dart';
import '../../shared/enums/auth_provider.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../providers/auth_providers.dart';
import '../providers/synced_history_providers.dart';
import '../widgets/auth_sheet.dart';

/// Profile tab: account status, optional sign-in (guest / Google / email)
/// and device stats. Sign-in is optional and never blocks the app.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authAsync = ref.watch(authStateProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: authAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => const _SignedOutView(),
        data: (user) =>
            user == null ? const _SignedOutView() : _SignedInView(user: user),
      ),
    );
  }
}

class _SignedInView extends ConsumerWidget {
  const _SignedInView({required this.user});

  final AuthUser user;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final scansAsync = ref.watch(authAwareScanHistoryProvider);

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        Row(
          children: [
            CircleAvatar(
              radius: 36,
              backgroundColor: AppColors.primary,
              foregroundImage: user.photoUrl == null
                  ? null
                  : NetworkImage(user.photoUrl!),
              child: Text(
                _initials(user),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    user.displayName ?? user.email ?? 'Guest user',
                    style: textTheme.titleLarge,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (user.email != null)
                    Text(
                      user.email!,
                      style: textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  const SizedBox(height: AppSpacing.xs),
                  _ProviderBadge(provider: user.provider),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        Card(
          child: ListTile(
            leading: Icon(Icons.qr_code_2_rounded, color: scheme.primary),
            title: Text('Products scanned', style: textTheme.titleMedium),
            trailing: scansAsync.when(
              loading: () => const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              error: (_, _) => const Text('—'),
              data: (scans) => Text(
                '${scans.length}',
                style: textTheme.titleLarge,
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Card(
          child: ListTile(
            leading: Icon(Icons.offline_pin_rounded, color: scheme.primary),
            title: Text(
              'Scan history is stored on this device',
              style: textTheme.titleMedium,
            ),
            subtitle: Text(
              'Works offline — no account needed.',
              style: textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        OutlinedButton.icon(
          onPressed: () async {
            final result =
                await ref.read(authenticationServiceProvider).signOut();
            if (result case Failure(:final error)) {
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(error.message)),
                );
              }
            }
          },
          icon: const Icon(Icons.logout_rounded),
          label: const Text('Sign out'),
        ),
      ],
    );
  }

  String _initials(AuthUser user) {
    final name = user.displayName?.trim();
    if (name != null && name.isNotEmpty) {
      final parts = name.split(RegExp(r'\s+'));
      if (parts.length >= 2) {
        return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
      }
      return name[0].toUpperCase();
    }
    if (user.email != null && user.email!.isNotEmpty) {
      return user.email![0].toUpperCase();
    }
    return 'G';
  }
}

class _ProviderBadge extends StatelessWidget {
  const _ProviderBadge({required this.provider});

  final AuthProvider provider;

  @override
  Widget build(BuildContext context) {
    final (label, icon) = switch (provider) {
      AuthProvider.google => ('Google', Icons.g_mobiledata_rounded),
      AuthProvider.email => ('Email', Icons.mail_outline_rounded),
      AuthProvider.anonymous => ('Guest', Icons.person_outline_rounded),
    };
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: 2,
      ),
      decoration: BoxDecoration(
        color: scheme.secondaryContainer,
        borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: scheme.onSecondaryContainer),
          const SizedBox(width: 6),
          Text(
            label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: scheme.onSecondaryContainer,
                  fontWeight: FontWeight.w600,
                ),
          ),
        ],
      ),
    );
  }
}

class _SignedOutView extends ConsumerStatefulWidget {
  const _SignedOutView();

  @override
  ConsumerState<_SignedOutView> createState() => _SignedOutViewState();
}

class _SignedOutViewState extends ConsumerState<_SignedOutView> {
  AuthBusy _busy = AuthBusy.none;
  String? _error;

  Future<void> _run(Future<Result<Object?>> Function() action) async {
    setState(() => _error = null);
    final result = await action();
    if (!mounted) return;
    switch (result) {
      case Failure(:final error):
        setState(() => _error = error.message);
      case Success():
        setState(() => _busy = AuthBusy.none);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final auth = ref.read(authenticationServiceProvider);

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        CircleAvatar(
          radius: 40,
          backgroundColor: scheme.surfaceContainerHighest,
          child: Icon(
            Icons.person_outline_rounded,
            size: 44,
            color: scheme.primary,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          'Sign in to get more from Food Scout',
          textAlign: TextAlign.center,
          style: textTheme.titleLarge,
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Your scans already work offline. Sign in to sync them across '
          'devices and unlock smarter recommendations.',
          textAlign: TextAlign.center,
          style: textTheme.bodyMedium?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        if (_error != null) ...[
          Text(
            _error!,
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium?.copyWith(
              color: scheme.error,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
        FilledButton.icon(
          onPressed: _busy == AuthBusy.guest
              ? null
              : () async {
                  setState(() => _busy = AuthBusy.guest);
                  await _run(() => auth.signInAnonymously());
                },
          icon: _busy == AuthBusy.guest
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.person_outline_rounded),
          label: const Text('Continue as guest'),
        ),
        const SizedBox(height: AppSpacing.sm),
        OutlinedButton.icon(
          onPressed: _busy == AuthBusy.google
              ? null
              : () async {
                  setState(() => _busy = AuthBusy.google);
                  await _run(() => auth.signInWithGoogle());
                },
          icon: _busy == AuthBusy.google
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.g_mobiledata_rounded),
          label: const Text('Sign in with Google'),
        ),
        const SizedBox(height: AppSpacing.sm),
        TextButton(
          onPressed: _busy == AuthBusy.none
              ? () => showEmailAuthSheet(
                    context,
                    onSubmit: (email, password, {isSignUp = false}) async {
                      final result = isSignUp
                          ? await auth.signUpWithEmail(email, password)
                          : await auth.signInWithEmail(email, password);
                      if (result case Failure(:final error)) {
                        throw error.message;
                      }
                    },
                  )
              : null,
          child: const Text('Sign in with email'),
        ),
      ],
    );
  }
}

enum AuthBusy { none, guest, google }
