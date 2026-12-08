import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/routes/app_router.dart';
import '../../core/errors/failure.dart';
import '../../core/utils/result.dart';
import '../../domain/entities/auth_user.dart';
import '../../domain/repositories/authentication_service.dart';
import '../../models/scan_history.dart';
import '../../shared/enums/auth_provider.dart';
import '../../shared/enums/dietary_preference.dart';
import '../../theme/app_spacing.dart';
import '../providers/auth_providers.dart';
import '../providers/favorites_provider.dart';
import '../providers/history_providers.dart';
import '../providers/legacy_scan_migration_provider.dart';
import '../providers/merged_scan_history_provider.dart';
import '../providers/streak_provider.dart';
import '../providers/synced_history_providers.dart';
import '../providers/sync_queue_provider.dart';
import '../providers/user_preferences_provider.dart';
import '../widgets/auth_sheet.dart';
import '../utils/food_profile_assessment.dart';
import '../widgets/theme_mode_selector.dart';

/// Profile tab: account status, optional sign-in (guest / Google / email)
/// and device stats. Sign-in is optional and never blocks the app.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authAsync = ref.watch(authStateProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        actions: [
          IconButton(
            tooltip: 'Licences & attributions',
            icon: const Icon(Icons.copyright_rounded),
            onPressed: () => context.push(AppRoutes.licenses),
          ),
        ],
      ),
      body: authAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) {
          final currentUser = ref.watch(currentUserProvider);
          if (currentUser != null) {
            return _SignedInView(
              user: currentUser,
              authWarning: 'Account status could not be refreshed.',
            );
          }
          return _ProfileAuthErrorView(
            onRetry: () => ref.invalidate(authStateProvider),
          );
        },
        data: (user) =>
            user == null ? const _SignedOutView() : _SignedInView(user: user),
      ),
    );
  }
}

class _ProfileAuthErrorView extends StatelessWidget {
  const _ProfileAuthErrorView({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.sync_problem_rounded, size: 40, color: scheme.error),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Could not check your account status.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.sm),
            const Text(
              'You have not been signed out. Try again to refresh your profile.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.md),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}

class _SignedInView extends ConsumerStatefulWidget {
  const _SignedInView({required this.user, this.authWarning});

  final AuthUser user;
  final String? authWarning;

  @override
  ConsumerState<_SignedInView> createState() => _SignedInViewState();
}

class _SignedInViewState extends ConsumerState<_SignedInView> {
  AuthBusy _busy = AuthBusy.none;
  bool _migrationInProgress = false;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final scansAsync = ref.watch(authAwareScanHistoryProvider);
    final preferences = ref.watch(userPreferencesProvider).valueOrNull;
    final user = widget.user;

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        if (widget.authWarning != null)
          Card(
            child: ListTile(
              leading: Icon(Icons.sync_problem_rounded, color: scheme.error),
              title: const Text('Account status could not refresh'),
              subtitle: Text(widget.authWarning!),
              trailing: TextButton(
                onPressed: () => ref.invalidate(authStateProvider),
                child: const Text('Retry'),
              ),
            ),
          ),
        Row(
          children: [
            CircleAvatar(
              radius: 36,
              backgroundColor: scheme.primary,
              foregroundImage: user.photoUrl == null
                  ? null
                  : NetworkImage(user.photoUrl!),
              child: Text(
                _initials(user),
                style: TextStyle(
                  color: scheme.onPrimary,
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
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'UID: ${user.uid}',
                    style: textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                      fontFamily: 'mono',
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        // Link Google account button for anonymous/guest users
        if (user.provider == AuthProvider.anonymous) ...[
          const SizedBox(height: AppSpacing.lg),
          Card(
            child: ListTile(
              leading: Icon(Icons.link_rounded, color: scheme.primary),
              title: Text('Continue with Google', style: textTheme.titleMedium),
              subtitle: Text(
                user.hasCloudIdentity
                    ? 'A new Google account keeps this history. Existing '
                          'accounts sign in separately, with separate scan '
                          'history.'
                    : 'This local guest history stays separate when you sign '
                          'in with Google.',
                style: textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              trailing: _busy == AuthBusy.google
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.chevron_right_rounded),
              onTap: _busy == AuthBusy.google
                  ? null
                  : () async {
                      setState(() => _busy = AuthBusy.google);
                      final messenger = ScaffoldMessenger.maybeOf(context);
                      final auth = ref.read(authenticationServiceProvider);
                      final result = await auth.signInWithGoogle(
                        confirmAccountSwitch: user.isAnonymous,
                      );
                      if (!mounted || messenger == null) return;
                      if (result case Failure(:final error)) {
                        messenger.showSnackBar(
                          SnackBar(content: Text(error.message)),
                        );
                      }
                      if (mounted) setState(() => _busy = AuthBusy.none);
                    },
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        const ThemeModeSelector(),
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
              error: (_, _) => IconButton(
                tooltip: 'Could not load scan count. Tap to retry.',
                onPressed: () {
                  ref.invalidate(mergedScanHistoryProvider);
                  ref.invalidate(scanHistoryControllerProvider);
                },
                icon: Icon(Icons.refresh_rounded, color: scheme.error),
              ),
              data: (scans) =>
                  Text('${scans.length}', style: textTheme.titleLarge),
            ),
          ),
        ),
        if (user.hasCloudIdentity)
          ref
              .watch(legacyUnownedScansProvider(user.uid))
              .when(
                loading: () => const SizedBox.shrink(),
                error: (error, _) => Card(
                  child: ListTile(
                    leading: Icon(
                      Icons.warning_amber_rounded,
                      color: scheme.error,
                    ),
                    title: const Text('Could not check previous scans'),
                    subtitle: Text(
                      error is AppFailure ? error.message : error.toString(),
                    ),
                  ),
                ),
                data: (legacyScans) {
                  if (legacyScans.isEmpty) return const SizedBox.shrink();
                  return Card(
                    child: ListTile(
                      leading: Icon(
                        Icons.history_rounded,
                        color: scheme.primary,
                      ),
                      title: Text(
                        '${legacyScans.length} previous '
                        '${legacyScans.length == 1 ? 'scan' : 'scans'} found',
                        style: textTheme.titleMedium,
                      ),
                      subtitle: Text(
                        'Unowned scans on this device. Review before importing '
                        'to ${user.email ?? 'this account'}.',
                        style: textTheme.bodyMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      trailing: _migrationInProgress
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.chevron_right_rounded),
                      onTap: _migrationInProgress
                          ? null
                          : () => _confirmLegacyScanImport(legacyScans),
                    ),
                  );
                },
              ),
        if (user.hasCloudIdentity)
          ref
              .watch(scanStoreDiagnosticsProvider(user.uid))
              .when(
                loading: () => const SizedBox.shrink(),
                error: (error, _) => Card(
                  child: ListTile(
                    leading: Icon(
                      Icons.warning_amber_rounded,
                      color: scheme.error,
                    ),
                    title: const Text('Could not inspect on-device history'),
                    subtitle: Text(
                      error is AppFailure ? error.message : error.toString(),
                    ),
                  ),
                ),
                data: (diagnostics) => Card(
                  child: ListTile(
                    leading: Icon(
                      diagnostics.unreadableCount > 0
                          ? Icons.warning_amber_rounded
                          : Icons.info_outline_rounded,
                      color: diagnostics.unreadableCount > 0
                          ? scheme.error
                          : scheme.primary,
                    ),
                    title: const Text('On-device history status'),
                    subtitle: Text(
                      '${diagnostics.accountOwnedCount} for this account; '
                      '${diagnostics.legacyUnownedCount} older scans available '
                      'to review; ${diagnostics.unreadableCount} unreadable '
                      'scan entries.',
                    ),
                  ),
                ),
              ),
        const SizedBox(height: AppSpacing.lg),
        Card(
          child: ListTile(
            leading: Icon(Icons.favorite_rounded, color: Colors.red),
            title: Text('Favorites', style: textTheme.titleMedium),
            trailing: ref
                .watch(favoritesProvider)
                .when(
                  loading: () => const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  error: (_, _) => IconButton(
                    tooltip: 'Could not load favorites count. Tap to retry.',
                    onPressed: () => ref.invalidate(userPreferencesProvider),
                    icon: Icon(Icons.refresh_rounded, color: scheme.error),
                  ),
                  data: (favorites) =>
                      Text('${favorites.length}', style: textTheme.titleLarge),
                ),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const _FavoritesListScreen()),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Card(
          child: ListTile(
            leading: Icon(Icons.offline_pin_rounded, color: scheme.primary),
            title: Text(
              user.isAnonymous
                  ? user.hasCloudIdentity
                        ? 'Guest history is tied to this session'
                        : 'Scan history is stored on this device'
                  : user.hasCloudIdentity
                  ? 'Scan history syncs across devices'
                  : 'Scan history is stored on this device',
              style: textTheme.titleMedium,
            ),
            subtitle: Text(
              user.isAnonymous
                  ? user.hasCloudIdentity
                        ? 'Link a new account to keep access across devices. '
                              'Existing accounts keep separate history.'
                        : 'This guest history stays on this device when you '
                              'sign in to an existing account.'
                  : user.hasCloudIdentity
                  ? 'Pending scans upload when a connection is available.'
                  : 'Works offline — no account needed.',
              style: textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Card(
          child: SwitchListTile(
            title: Text('Enable weekly streak', style: textTheme.titleMedium),
            subtitle: Text(
              'Track consecutive weeks with at least one scan.',
              style: textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            value: ref.watch(streakEnabledProvider),
            onChanged: (value) async {
              await ref.read(streakEnabledProvider.notifier).set(value);
              unawaited(ref.read(syncQueueServiceProvider.notifier).syncNow());
            },
            secondary: Icon(
              Icons.local_fire_department_rounded,
              color: scheme.primary,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Card(
          child: ExpansionTile(
            leading: Icon(Icons.restaurant_menu_rounded, color: scheme.primary),
            title: Text('Dietary preferences', style: textTheme.titleMedium),
            subtitle: Text(
              user.isAnonymous
                  ? user.hasCloudIdentity
                        ? 'Saved to this guest session. Link a new account to '
                              'sync across devices.'
                        : 'Saved on this device and kept separate from '
                              'existing accounts.'
                  : 'Saved to your account when signed in',
            ),
            children: [
              for (final preference in DietaryPreference.values)
                CheckboxListTile(
                  title: Text(_dietaryPreferenceLabel(preference)),
                  value:
                      preferences?.dietaryPreferences.contains(
                        preference.name,
                      ) ??
                      false,
                  onChanged: (enabled) async {
                    if (enabled == null) return;
                    await ref
                        .read(userPreferencesProvider.notifier)
                        .setDietaryPreference(preference.name, enabled);
                    unawaited(
                      ref.read(syncQueueServiceProvider.notifier).syncNow(),
                    );
                  },
                ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Card(
          child: ExpansionTile(
            leading: Icon(
              Icons.health_and_safety_rounded,
              color: scheme.primary,
            ),
            title: Text('Food & health profile', style: textTheme.titleMedium),
            subtitle: Text(
              user.hasCloudIdentity
                  ? 'Synced with your signed-in account'
                  : 'Saved on this device',
            ),
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  0,
                  AppSpacing.md,
                  AppSpacing.sm,
                ),
                child: Text(
                  'Use these as reminders, not safety guarantees. Product '
                  'ingredient data may be incomplete; always check the package '
                  'label, especially for allergies.',
                ),
              ),
              for (final entry in foodProfileAllergenLabels.entries)
                CheckboxListTile(
                  title: Text(entry.value),
                  value: preferences?.allergens.contains(entry.key) ?? false,
                  onChanged: (enabled) async {
                    if (enabled == null) return;
                    await ref
                        .read(userPreferencesProvider.notifier)
                        .setAllergen(entry.key, enabled);
                    unawaited(
                      ref.read(syncQueueServiceProvider.notifier).syncNow(),
                    );
                  },
                ),
              const Divider(),
              for (final entry in foodProfileNutritionGoalLabels.entries)
                CheckboxListTile(
                  title: Text(entry.value),
                  value:
                      preferences?.nutritionGoals.contains(entry.key) ?? false,
                  onChanged: (enabled) async {
                    if (enabled == null) return;
                    await ref
                        .read(userPreferencesProvider.notifier)
                        .setNutritionGoal(entry.key, enabled);
                    unawaited(
                      ref.read(syncQueueServiceProvider.notifier).syncNow(),
                    );
                  },
                ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        if (!user.isAnonymous && user.hasCloudIdentity)
          OutlinedButton.icon(
            onPressed: () async {
              final shouldSwitch = await showDialog<bool>(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('Switch to guest?'),
                  content: const Text(
                    'You will be signed out. Your account data will remain with '
                    'that account, and guest data on this device will stay separate.',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context, false),
                      child: const Text('Cancel'),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.pop(context, true),
                      child: const Text('Switch'),
                    ),
                  ],
                ),
              );
              if (shouldSwitch != true || !context.mounted) return;

              final result = await ref
                  .read(authenticationServiceProvider)
                  .switchToGuest();
              if (!context.mounted) return;
              switch (result) {
                case Failure(:final error):
                  ScaffoldMessenger.of(
                    context,
                  ).showSnackBar(SnackBar(content: Text(error.message)));
                case Success():
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Switched to guest mode')),
                  );
              }
            },
            icon: const Icon(Icons.person_outline_rounded),
            label: const Text('Switch to guest'),
          ),
        if (!user.isAnonymous && user.hasCloudIdentity) ...[
          const SizedBox(height: AppSpacing.sm),
          OutlinedButton.icon(
            onPressed: _busy == AuthBusy.none ? _signOut : null,
            icon: _busy == AuthBusy.signOut
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.logout_rounded),
            label: const Text('Sign out'),
          ),
        ],
      ],
    );
  }

  Future<void> _signOut() async {
    setState(() => _busy = AuthBusy.signOut);
    final result = await ref.read(authenticationServiceProvider).signOut();
    if (!mounted) return;
    setState(() => _busy = AuthBusy.none);
    switch (result) {
      case Failure(:final error):
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.message)));
      case Success():
        ref.invalidate(authStateProvider);
        ref.invalidate(currentUserProvider);
        context.go(AppRoutes.onboarding);
    }
  }

  Future<void> _confirmLegacyScanImport(List<ScanHistory> legacyScans) async {
    final user = widget.user;
    final shouldImport = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          'Import ${legacyScans.length} '
          '${legacyScans.length == 1 ? 'scan' : 'scans'}?',
        ),
        content: Text(
          'This will assign these unowned scans on this device to '
          '${user.email ?? 'your account'} and queue them for sync. Scans '
          'already assigned to a guest or another account will not be changed.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Import scans'),
          ),
        ],
      ),
    );
    if (shouldImport != true || !mounted) return;

    final activeUser = ref.read(authStateProvider).valueOrNull;
    if (activeUser?.uid != user.uid || activeUser?.hasCloudIdentity != true) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Account changed; no previous scans were imported.'),
        ),
      );
      return;
    }

    setState(() => _migrationInProgress = true);
    try {
      final result = await ref
          .read(legacyScanMigrationServiceProvider)
          .migrateUnownedScans(user.uid);
      if (!mounted) return;

      switch (result) {
        case Failure(:final error):
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(error.message)));
        case Success(:final value):
          ref.invalidate(legacyUnownedScansProvider(user.uid));
          ref.invalidate(mergedScanHistoryProvider);
          await ref.read(syncQueueServiceProvider.notifier).syncNow();
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Imported $value ${value == 1 ? 'scan' : 'scans'}. '
                'Sync will retry automatically if you are offline.',
              ),
            ),
          );
      }
    } finally {
      if (mounted) setState(() => _migrationInProgress = false);
    }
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

String _dietaryPreferenceLabel(DietaryPreference preference) {
  final words = preference.name
      .replaceAllMapped(RegExp(r'([A-Z])'), (match) => ' ${match[1]}')
      .split(' ');
  return words
      .map(
        (word) => word.isEmpty
            ? word
            : '${word[0].toUpperCase()}${word.substring(1)}',
      )
      .join(' ');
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
        setState(() {
          _busy = AuthBusy.none;
          _error = error.message;
        });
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
          style: textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
        ),
        const SizedBox(height: AppSpacing.lg),
        const ThemeModeSelector(),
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
                  final isGuest =
                      ref.read(currentUserProvider)?.isAnonymous == true;
                  await _run(
                    () => auth.signInWithGoogle(confirmAccountSwitch: isGuest),
                  );
                },
          icon: _busy == AuthBusy.google
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.g_mobiledata_rounded),
          label: const Text('Continue with Google'),
        ),
        const SizedBox(height: AppSpacing.sm),
        const Text(
          'Guest scans stay separate when you sign in to an existing account.',
          textAlign: TextAlign.center,
        ),
        Row(
          children: [
            Expanded(
              child: TextButton(
                onPressed: _busy == AuthBusy.none
                    ? () => _openEmailSheet(auth, initialIsSignUp: false)
                    : null,
                child: const Text('Sign in with email'),
              ),
            ),
            Expanded(
              child: TextButton(
                onPressed: _busy == AuthBusy.none
                    ? () => _openEmailSheet(auth, initialIsSignUp: true)
                    : null,
                child: const Text('Create account'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _openEmailSheet(
    AuthenticationService auth, {
    required bool initialIsSignUp,
  }) {
    final confirmAccountSwitch =
        ref.read(currentUserProvider)?.isAnonymous == true;
    return showEmailAuthSheet(
      context,
      initialIsSignUp: initialIsSignUp,
      onSubmit: (email, password, {isSignUp = false}) async {
        final result = isSignUp
            ? await auth.signUpWithEmail(
                email,
                password,
                confirmAccountSwitch: confirmAccountSwitch,
              )
            : await auth.signInWithEmail(
                email,
                password,
                confirmAccountSwitch: confirmAccountSwitch,
              );
        if (result case Failure(:final error)) throw error.message;
      },
    );
  }
}

class _FavoritesListScreen extends ConsumerWidget {
  const _FavoritesListScreen();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favoritesAsync = ref.watch(favoritesProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Favorites')),
      body: favoritesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Text(
              'Could not load favorites.',
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        ),
        data: (favorites) {
          if (favorites.isEmpty) {
            return Center(
              child: Text(
                'No favorites yet. Tap the heart on any product to save it here.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            );
          }
          return ListView.builder(
            itemCount: favorites.length,
            itemBuilder: (context, index) {
              final barcode = favorites[index];
              return ListTile(
                leading: const Icon(Icons.favorite_rounded, color: Colors.red),
                title: Text(barcode),
                subtitle: const Text('Tap to view product'),
                onTap: () => context.push(AppRoutes.productOf(barcode)),
              );
            },
          );
        },
      ),
    );
  }
}

enum AuthBusy { none, guest, google, signOut }
