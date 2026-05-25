import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../settings/app_settings_controller.dart';
import '../../../theme/app_theme.dart';
import '../../auth/screens/login_screen.dart';
import 'feedback_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = AppSettingsController.instance;

    return AnimatedBuilder(
      animation: settings,
      builder: (context, _) {
        final theme = Theme.of(context);
        final colors = theme.colorScheme;
        final text = theme.textTheme;

        return Scaffold(
          backgroundColor: theme.scaffoldBackgroundColor,
          appBar: AppBar(title: const Text("Settings")),
          body: ListView(
            padding: const EdgeInsets.all(18),
            children: [
              Text(
                "General",
                style: text.headlineLarge?.copyWith(fontSize: 34),
              ),
              const SizedBox(height: 24),
              _SettingsGroup(
                children: [
                  _SettingsRow(
                    color: const Color(0xFF2997E8),
                    icon: Icons.palette_outlined,
                    title: "Appearance",
                    subtitle:
                        "${settings.darkMode ? "Dark" : "Light"} mode, fonts and text size",
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const _AppearanceScreen(),
                        ),
                      );
                    },
                  ),
                ],
              ),
              const SizedBox(height: 18),
              _SettingsGroup(
                children: [
                  _SettingsRow(
                    color: const Color(0xFFB51FD0),
                    icon: Icons.info_outline,
                    title: "About",
                    subtitle: "Learn more about SCP Connect",
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const _AboutScreen()),
                      );
                    },
                  ),
                ],
              ),
              const SizedBox(height: 18),
              _SettingsGroup(
                children: [
                  _SettingsRow(
                    color: const Color(0xFFFFC52E),
                    icon: Icons.feedback_outlined,
                    title: "Send Feedback",
                    subtitle: "Let us know how we can improve",
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const FeedbackScreen(),
                        ),
                      );
                    },
                  ),
                ],
              ),
              const SizedBox(height: 28),
              Text(
                "Account",
                style: text.headlineLarge?.copyWith(fontSize: 26),
              ),
              const SizedBox(height: 10),
              _SettingsGroup(
                children: [
                  _SettingsRow(
                    color: colors.outline,
                    icon: Icons.logout,
                    title: "Sign Out",
                    subtitle: "End this session",
                    onTap: () async {
                      try {
                        await Supabase.instance.client.auth.signOut();
                        if (context.mounted) {
                          Navigator.pushAndRemoveUntil(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const LoginScreen(),
                            ),
                            (route) => false,
                          );
                        }
                      } catch (error) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Sign out failed: ${error.toString()}',
                              ),
                              backgroundColor: Colors.red,
                            ),
                          );
                        }
                      }
                    },
                  ),
                  _SettingsRow(
                    color: colors.outline,
                    icon: Icons.sync_alt,
                    title: "Change email",
                    subtitle: "Update account email",
                    onTap: () {},
                  ),
                  _SettingsRow(
                    color: const Color(0xFFE25050),
                    icon: Icons.delete_outline,
                    title: "Delete account",
                    titleColor: const Color(0xFFE25050),
                    subtitle: "Remove profile data",
                    onTap: () {},
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _AboutScreen extends StatelessWidget {
  const _AboutScreen();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(title: const Text("About")),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: SingleChildScrollView(
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surface,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: AppTheme.powderBlue.withValues(alpha: 0.22),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.05),
                          blurRadius: 18,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const _IconBox(
                          color: Color(0xFFB51FD0),
                          icon: Icons.info_outline,
                        ),
                        const SizedBox(height: 18),
                        Text(
                          "SCP Connect",
                          style: theme.textTheme.headlineLarge?.copyWith(
                            fontSize: 28,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          "SCP Connect provides complete information about Singareni Collieries Polytechnic including branches, laboratories, faculty, and academic resources.",
                          style: theme.textTheme.bodyLarge?.copyWith(
                            height: 1.45,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          "The app is designed to help students access curriculum materials, semester PDFs, and important college information easily.",
                          style: theme.textTheme.bodyLarge?.copyWith(
                            height: 1.45,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          "Developed using modern technologies for a smooth and smart digital experience.",
                          style: theme.textTheme.bodyLarge?.copyWith(
                            height: 1.45,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Center(
                child: Column(
                  children: [
                    Text(
                      "Developed by",
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      "Sathwik Akkenakunta",
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      "Version 1",
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AppearanceScreen extends StatelessWidget {
  const _AppearanceScreen();

  @override
  Widget build(BuildContext context) {
    final settings = AppSettingsController.instance;

    return AnimatedBuilder(
      animation: settings,
      builder: (context, _) {
        final theme = Theme.of(context);

        return Scaffold(
          backgroundColor: theme.scaffoldBackgroundColor,
          appBar: AppBar(title: const Text("Appearance")),
          body: _AppearancePanel(settings: settings),
        );
      },
    );
  }
}

class _AppearancePanel extends StatelessWidget {
  final AppSettingsController settings;

  const _AppearancePanel({required this.settings});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final selectedFont = AppFontOption.options.firstWhere(
      (font) => font.family == settings.fontFamily,
      orElse: () => AppFontOption.options.first,
    );

    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        Text(
          "Appearance",
          style: theme.textTheme.headlineLarge?.copyWith(fontSize: 34),
        ),
        const SizedBox(height: 8),
        Text(
          "Choose the app theme, font and text size.",
          style: theme.textTheme.bodyMedium?.copyWith(fontSize: 15),
        ),
        const SizedBox(height: 20),
        _SettingsGroup(
          children: [
            _SettingsSwitchRow(
              color: const Color(0xFFFF3D32),
              icon: settings.darkMode
                  ? Icons.dark_mode_rounded
                  : Icons.light_mode_rounded,
              title: "Dark mode",
              subtitle: settings.darkMode
                  ? "Enabled across SCP Connect"
                  : "Using light appearance",
              value: settings.darkMode,
              onChanged: settings.setDarkMode,
            ),
          ],
        ),
        const SizedBox(height: 18),
        _PreviewCard(fontFamily: settings.fontFamily),
        const SizedBox(height: 18),
        _SettingsGroup(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 8),
              child: Row(
                children: [
                  const _IconBox(
                    color: AppTheme.powderBlueDark,
                    icon: Icons.format_size,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      "Text size",
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  Text(
                    "${(settings.textScale * 100).round()}%",
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
            Slider(
              min: 0.85,
              max: 1.35,
              divisions: 10,
              value: settings.textScale,
              onChanged: settings.setTextScale,
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
              child: Wrap(
                spacing: 8,
                children: [
                  _SizeChip(label: "Small", value: 0.9, settings: settings),
                  _SizeChip(label: "Normal", value: 1.0, settings: settings),
                  _SizeChip(label: "Large", value: 1.15, settings: settings),
                  _SizeChip(label: "XL", value: 1.3, settings: settings),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        Text(
          "Font family",
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 10),
        ...AppFontOption.options.map(
          (font) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: () => settings.setFontFamily(font.family),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: selectedFont.family == font.family
                        ? AppTheme.powderBlueDark
                        : theme.dividerColor.withValues(alpha: 0.35),
                    width: selectedFont.family == font.family ? 1.6 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        font.label,
                        style: TextStyle(
                          fontFamily: font.family,
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Text(
                      "SCP Connect",
                      style: TextStyle(
                        fontFamily: font.family,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Icon(
                      selectedFont.family == font.family
                          ? Icons.check_circle
                          : Icons.circle_outlined,
                      color: selectedFont.family == font.family
                          ? AppTheme.powderBlueDark
                          : theme.colorScheme.outline,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _PreviewCard extends StatelessWidget {
  final String fontFamily;

  const _PreviewCard({required this.fontFamily});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF2997E8), Color(0xFF9B2FDB)],
        ),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "Live preview",
            style: TextStyle(
              color: Colors.white,
              fontFamily: fontFamily,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            "Singareni Collieries Polytechnic",
            style: TextStyle(
              color: Colors.white,
              fontFamily: fontFamily,
              fontSize: 26,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            "Attendance, timetable, assignments and college details.",
            style: theme.textTheme.bodyMedium?.copyWith(
              color: Colors.white.withValues(alpha: 0.82),
              fontFamily: fontFamily,
            ),
          ),
        ],
      ),
    );
  }
}

class _SettingsGroup extends StatelessWidget {
  final List<Widget> children;

  const _SettingsGroup({required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(children: children),
    );
  }
}

class _SettingsRow extends StatelessWidget {
  final Color color;
  final IconData icon;
  final String title;
  final String subtitle;
  final Color? titleColor;
  final VoidCallback onTap;

  const _SettingsRow({
    required this.color,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.titleColor,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ListTile(
      minVerticalPadding: 14,
      leading: _IconBox(color: color, icon: icon),
      title: Text(
        title,
        style: theme.textTheme.titleMedium?.copyWith(
          color: titleColor,
          fontWeight: FontWeight.w800,
        ),
      ),
      subtitle: Text(subtitle),
      trailing: Icon(Icons.chevron_right, color: theme.colorScheme.outline),
      onTap: onTap,
    );
  }
}

class _SettingsSwitchRow extends StatelessWidget {
  final Color color;
  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _SettingsSwitchRow({
    required this.color,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ListTile(
      minVerticalPadding: 14,
      leading: _IconBox(color: color, icon: icon),
      title: Text(
        title,
        style: theme.textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w800,
        ),
      ),
      subtitle: Text(subtitle),
      trailing: Switch(
        value: value,
        onChanged: onChanged,
        activeThumbColor: Colors.white,
        activeTrackColor: AppTheme.powderBlueDark,
      ),
    );
  }
}

class _IconBox extends StatelessWidget {
  final Color color;
  final IconData icon;

  const _IconBox({required this.color, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icon, color: Colors.white, size: 24),
    );
  }
}

class _SizeChip extends StatelessWidget {
  final String label;
  final double value;
  final AppSettingsController settings;

  const _SizeChip({
    required this.label,
    required this.value,
    required this.settings,
  });

  @override
  Widget build(BuildContext context) {
    final selected = (settings.textScale - value).abs() < 0.03;

    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => settings.setTextScale(value),
    );
  }
}
