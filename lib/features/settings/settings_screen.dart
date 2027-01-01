import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/popup.dart';
import '../../app/theme.dart';
import '../anki/anki_settings_screen.dart';
import '../dictionary/ui/installed_screen.dart';
import '../dictionary/ui/recommended_screen.dart';
import '../explain/explain_settings_screen.dart';
import '../reader/reader_settings_sheet.dart';
import '../update/update_check.dart';
import '../update/update_snack.dart';
import 'appearance_settings.dart';
import 'subtitle_style_screen.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    void open(Widget screen) =>
        Navigator.of(context)
            .push(MaterialPageRoute<void>(builder: (_) => screen));
    Widget link(IconData icon, String title, String subtitle, Widget screen) =>
        ListTile(
          leading: Icon(icon),
          title: Text(title),
          subtitle: Text(subtitle),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => open(screen),
        );
    final mode = ref.watch(themeModeProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: pagePadding(context, top: 0),
        children: [
          // App-wide first, then Anki, then the app's tabs (Player, Reader,
          // Dictionary), then AI explain.
          Section(
            title: 'Appearance',
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                // Phones: full width, no icons, so "System" doesn't wrap.
                child: LayoutBuilder(
                  builder: (context, box) {
                    final icons = box.maxWidth >= 400;
                    return SegmentedButton<ThemeMode>(
                      showSelectedIcon: false,
                      expandedInsets: icons ? null : EdgeInsets.zero,
                      segments: [
                        for (final (value, icon, label) in const [
                          (ThemeMode.dark, Icons.dark_mode_outlined, 'Dark'),
                          (ThemeMode.light, Icons.light_mode_outlined, 'Light'),
                          (
                            ThemeMode.system,
                            Icons.brightness_auto_outlined,
                            'System',
                          ),
                        ])
                          ButtonSegment(
                            value: value,
                            icon: icons ? Icon(icon) : null,
                            label: Text(label, maxLines: 1, softWrap: false),
                          ),
                      ],
                      selected: {mode},
                      onSelectionChanged: (s) =>
                          ref.read(themeModeProvider.notifier).set(s.single),
                    );
                  },
                ),
              ),
            ],
          ),
          Section(
            title: 'Flashcards',
            children: [
              link(
                Icons.style_outlined,
                'Anki',
                'Deck, note type, fields, screenshot and audio',
                const AnkiSettingsScreen(),
              ),
            ],
          ),
          Section(
            title: 'Player',
            children: [
              link(
                Icons.closed_caption_outlined,
                'Subtitle appearance',
                'Size, colour, outline or box',
                const SubtitleStyleScreen(),
              ),
            ],
          ),
          Section(
            title: 'Reader',
            children: [
              link(
                Icons.text_fields,
                'Reading appearance',
                'Theme, font, text size and direction',
                const ReaderSettingsScreen(),
              ),
            ],
          ),
          Section(
            title: 'Dictionaries',
            children: [
              link(
                Icons.library_books_outlined,
                'Installed dictionaries',
                'Turn on or off, reorder, import, update',
                const InstalledScreen(),
              ),
              link(
                Icons.download_outlined,
                'Get dictionaries',
                'Download recommended ones in one tap',
                const RecommendedScreen(),
              ),
            ],
          ),
          Section(
            title: 'AI explain',
            children: [
              link(
                Icons.auto_awesome_outlined,
                'Explain',
                'Configure Gemini AI and enable explains',
                const ExplainSettingsScreen(),
              ),
            ],
          ),
          Section(
            title: 'About',
            children: [
              const _UpdateTile(),
              ListTile(
                leading: const Icon(Icons.code),
                title: const Text('Project page'),
                trailing: const Icon(Icons.open_in_new),
                onTap: () => launchUrl(
                  Uri.parse('https://github.com/$releasesRepo'),
                  mode: LaunchMode.externalApplication,
                ),
              ),
              ListTile(
                leading: const Icon(Icons.info_outline),
                title: const Text('Licenses'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => showLicensePage(
                  context: context,
                  applicationName: 'Kotohori',
                  applicationIcon: Padding(
                    padding: const EdgeInsets.all(8),
                    child: Image.asset(appIconAsset, width: 64, height: 64),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// "Check for updates": busy while checking, then one popup with the result.
class _UpdateTile extends ConsumerStatefulWidget {
  const _UpdateTile();

  @override
  ConsumerState<_UpdateTile> createState() => _UpdateTileState();
}

class _UpdateTileState extends ConsumerState<_UpdateTile> {
  var _checking = false;

  Future<void> _check() async {
    if (_checking) return;
    final messenger = ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar(); // the last result
    setState(() => _checking = true);
    AppRelease? r;
    var message = "You're on the latest version";
    try {
      r = await visibleCheck(ref.read(updateCheckProvider)());
    } on Object catch (_) {
      message = "Couldn't check for updates. Are you online?";
    }
    if (!mounted) return;
    setState(() => _checking = false);
    if (r != null) {
      ref.read(availableUpdateProvider.notifier).set(r);
      showUpdateSnack(context, r);
    } else {
      messenger.say(message);
    }
  }

  @override
  Widget build(BuildContext context) => ListTile(
    leading: _checking
        ? const SizedBox.square(
            dimension: 24,
            child: Padding(
              padding: EdgeInsets.all(3),
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          )
        : const Icon(Icons.system_update_outlined),
    title: Text(_checking ? 'Checking…' : 'Check for updates'),
    subtitle: Text('Version ${ref.watch(appVersionProvider).value ?? '…'}'),
    onTap: _check,
  );
}
