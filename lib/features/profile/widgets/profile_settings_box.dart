import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:just_lost_and_found/features/auth/login_screen.dart';
import 'package:just_lost_and_found/helpers/theme_provider.dart';
import 'package:just_lost_and_found/services/theme_manager.dart';
import 'package:onesignal_flutter/onesignal_flutter.dart';

class ProfileSettingsBox extends StatelessWidget {
  final ThemeProvider themeProvider;

  const ProfileSettingsBox({super.key, required this.themeProvider});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 15),
      child: Container(
        decoration: BoxDecoration(
          color: theme.cardColor,
          borderRadius: BorderRadius.circular(30),
        ),
        child: Column(
          children: [
            _buildListTile(
              context,
              "profile_screen.language".tr(),
              Icons.language,
              () => _showLanguageSheet(context),
            ),
            const Divider(height: 0, thickness: 0.5, endIndent: 20, indent: 20),
            ListTile(
              title: Text(
                themeProvider.isDark
                    ? "profile_screen.dark_mode".tr()
                    : "profile_screen.light_mode".tr(),
              ),
              leading: Icon(
                themeProvider.isDark
                    ? Icons.nightlight_round
                    : Icons.wb_sunny_rounded,
                color: themeProvider.isDark
                    ? ThemeManager.primaryBlue
                    : ThemeManager.primaryYellow,
              ),
              trailing: Switch(
                value: themeProvider.isDark,
                activeColor: ThemeManager.primaryYellow,
                onChanged: (_) => themeProvider.toggleTheme(),
              ),
            ),
            const Divider(height: 0, thickness: 0.5, endIndent: 20, indent: 20),
            _buildListTile(
              context,
              "profile_screen.log_out".tr(),
              Icons.logout,
              () => _showLogoutDialog(context),
              isRed: true,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildListTile(
    BuildContext context,
    String title,
    IconData icon,
    VoidCallback onTap, {
    bool isRed = false,
  }) {
    final theme = Theme.of(context);
    return ListTile(
      title: Text(
        title,
        style: TextStyle(
          color: isRed
              ? ThemeManager.errorRed
              : theme.textTheme.bodyLarge?.color,
          fontWeight: FontWeight.w500,
        ),
      ),
      leading: Icon(
        icon,
        color: isRed ? ThemeManager.errorRed : theme.textTheme.bodyLarge?.color,
      ),
      trailing: const Icon(
        Icons.arrow_forward_ios,
        color: ThemeManager.primaryYellow,
        size: 18,
      ),
      onTap: onTap,
    );
  }

  void _showLanguageSheet(BuildContext context) {
    final theme = Theme.of(context);
    showModalBottomSheet(
      context: context,
      backgroundColor: theme.cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 10),
              Container(
                width: 40,
                height: 5,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              const SizedBox(height: 20),
              ListTile(
                title: Text(
                  "English",
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: theme.textTheme.bodyLarge?.color,
                  ),
                ),
                onTap: () {
                  context.setLocale(const Locale('en'));
                  OneSignal.User.setLanguage('en');
                  Navigator.pop(sheetContext);
                },
                trailing: context.locale.languageCode == 'en'
                    ? const Icon(
                        Icons.check_circle,
                        color: ThemeManager.primaryBlue,
                      )
                    : null,
              ),
              ListTile(
                title: Text(
                  "العربية",
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: theme.textTheme.bodyLarge?.color,
                  ),
                ),
                trailing: context.locale.languageCode == 'ar'
                    ? const Icon(
                        Icons.check_circle,
                        color: ThemeManager.primaryBlue,
                      )
                    : null,
                onTap: () {
                  context.setLocale(const Locale('ar'));
                  OneSignal.User.setLanguage('ar');
                  Navigator.pop(sheetContext);
                },
              ),
              const SizedBox(height: 10),
            ],
          ),
        );
      },
    );
  }

  void _showLogoutDialog(BuildContext context) {
    final theme = Theme.of(context);
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: theme.cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            const Icon(Icons.logout, color: ThemeManager.errorRed),
            const SizedBox(width: 9),
            Text(
              "profile_screen.log_out".tr(),
              style: TextStyle(color: theme.textTheme.bodyLarge?.color),
            ),
          ],
        ),
        content: Text(
          "profile_screen.logout_confirmation".tr(),
          style: TextStyle(color: theme.textTheme.bodyMedium?.color),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(
              "profile_screen.cancel".tr(),
              style: const TextStyle(color: Colors.grey),
            ),
          ),
          TextButton(
            onPressed: () async {
              OneSignal.logout();
              await FirebaseAuth.instance.signOut();
              if (!context.mounted) return;
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (context) => const LoginScreen()),
                (r) => false,
              );
            },
            child: Text(
              "profile_screen.log_out".tr(),
              style: const TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
  }
}
