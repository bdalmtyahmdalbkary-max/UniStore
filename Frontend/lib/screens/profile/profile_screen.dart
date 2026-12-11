import 'package:flutter/material.dart';

import '../../core/constants/app_constants.dart';
import '../../core/services/api_client.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/app_localizations.dart';
import 'edit_profile_screen.dart';

/// Account overview: identity, counters, settings and logout.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _loggingOut = false;

  Future<void> _logout() async {
    final l10n = AppLocalizations.of(context);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.logoutConfirmTitle),
        content: Text(l10n.logoutConfirmBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.logout),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _loggingOut = true);

    // Revokes the Sanctum token server-side, then wipes SharedPreferences.
    // The signed-in shell watches the auth state and moves the student back to
    // Login, so navigation is owned in exactly one place.
    await AppScope.of(context, listen: false).logout();

    if (!mounted) return;
    setState(() => _loggingOut = false);
  }

  Future<void> _openEdit() async {
    final updated = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const EditProfileScreen()),
    );

    if (updated == true && mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final app = AppScope.of(context);
    final user = app.user;

    if (user == null) {
      return const Center(child: CircularProgressIndicator());
    }

    return Scaffold(
      appBar: AppBar(title: Text(l10n.profile)),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () => app.refreshProfile().catchError((_) {}),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [AppColors.primary, Color(0xFF33449B)],
                  ),
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 32,
                      backgroundColor: Colors.white.withValues(alpha: 0.18),
                      child: Text(
                        user.initial,
                        style: const TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            user.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            user.email,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.82),
                              fontSize: 12.5,
                            ),
                          ),
                          if (user.university != null) ...[
                            const SizedBox(height: 6),
                            Text(
                              user.university!,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.7),
                                fontSize: 11.5,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _StatTile(
                      icon: Icons.favorite_rounded,
                      value: '${user.favoritesCount}',
                      label: l10n.favorites,
                      tint: AppColors.danger,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _StatTile(
                      icon: Icons.shopping_cart_rounded,
                      value: '${user.cartItemsCount}',
                      label: l10n.cart,
                      tint: AppColors.primary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              _Group(
                children: [
                  _Tile(
                    icon: Icons.person_outline_rounded,
                    title: l10n.editProfile,
                    subtitle: l10n.editProfileHint,
                    onTap: _openEdit,
                  ),
                  _Tile(
                    icon: Icons.badge_outlined,
                    title: l10n.studentId,
                    subtitle: user.studentId ?? (l10n.isArabic ? 'غير مسجّل' : 'Not set'),
                    trailing: false,
                  ),
                  _Tile(
                    icon: Icons.phone_outlined,
                    title: l10n.phone,
                    subtitle: user.phone ?? (l10n.isArabic ? 'غير مسجّل' : 'Not set'),
                    trailing: false,
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Text(l10n.settings, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 10),
              _Group(
                children: [
                  _Tile(
                    icon: Icons.language_rounded,
                    title: l10n.language,
                    subtitle: app.isArabic ? l10n.arabic : l10n.english,
                    onTap: () async {
                      await app.setLocale(Locale(app.isArabic ? 'en' : 'ar'));
                    },
                  ),
                  SwitchListTile.adaptive(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    secondary: const Icon(Icons.dark_mode_outlined, size: 21),
                    title: Text(
                      l10n.darkMode,
                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                    ),
                    value: app.darkMode,
                    onChanged: app.setDarkMode,
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Text(l10n.appInfo, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 10),
              _Group(
                children: [
                  _Tile(
                    icon: Icons.info_outline_rounded,
                    title: l10n.appName,
                    subtitle: l10n.aboutBody,
                    trailing: false,
                  ),
                  _Tile(
                    icon: Icons.tag_rounded,
                    title: l10n.version,
                    subtitle: AppConstants.appVersion,
                    trailing: false,
                  ),
                ],
              ),
              const SizedBox(height: 24),
              OutlinedButton.icon(
                onPressed: _loggingOut ? null : _logout,
                icon: _loggingOut
                    ? const SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.logout_rounded, size: 19),
                label: Text(l10n.logout),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.danger,
                  side: const BorderSide(color: AppColors.danger, width: 1.3),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.icon,
    required this.value,
    required this.label,
    required this.tint,
  });

  final IconData icon;
  final String value;
  final String label;
  final Color tint;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          Icon(icon, color: tint, size: 22),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
          ),
          Text(
            label,
            style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _Group extends StatelessWidget {
  const _Group({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(children: children),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onTap,
    this.trailing = true,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;
  final bool trailing;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: Icon(icon, size: 21),
      title: Text(
        title,
        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
      ),
      subtitle: Text(
        subtitle,
        style: const TextStyle(fontSize: 12, height: 1.5, color: AppColors.textSecondary),
      ),
      trailing: trailing
          ? const Icon(Icons.chevron_right_rounded, size: 20, color: AppColors.textSecondary)
          : null,
    );
  }
}

