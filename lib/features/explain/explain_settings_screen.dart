import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/theme.dart';
import 'explain_settings.dart';
import 'gemini_client.dart';

/// Settings → AI explain: turn it on and paste a Gemini API key.
class ExplainSettingsScreen extends ConsumerStatefulWidget {
  const ExplainSettingsScreen({super.key});

  @override
  ConsumerState<ExplainSettingsScreen> createState() => _State();
}

class _State extends ConsumerState<ExplainSettingsScreen> {
  final _key = TextEditingController();
  var _keyLoaded = false;
  var _showKey = false;

  /// Null: not run. Otherwise the result line and whether it passed.
  (String, bool)? _test;
  var _testing = false;

  @override
  void initState() {
    super.initState();
    ref.read(explainApiKeyProvider.future).then((k) {
      if (!mounted) return;
      _key.text = k;
      setState(() => _keyLoaded = true);
    });
  }

  @override
  void dispose() {
    _key.dispose();
    super.dispose();
  }

  void _setKey(String value) {
    setState(() => _test = null);
    ref.read(explainApiKeyProvider.notifier).set(value);
  }

  Future<void> _paste() async {
    final text = (await Clipboard.getData(Clipboard.kTextPlain))?.text?.trim();
    if (text == null || text.isEmpty) return;
    _key.text = text;
    _setKey(text);
  }

  Future<void> _runTest() async {
    setState(() {
      _testing = true;
      _test = null;
    });
    (String, bool) result;
    try {
      final key = await ref.read(explainApiKeyProvider.future);
      final problem = explainSetupProblem(apiKey: key);
      if (problem != null) throw ExplainException(ExplainError.other, problem);
      final client = await ref.read(
        geminiClientProvider(ref.read(explainModelsProvider).first).future,
      );
      await client.checkKey();
      await ref.read(explainKeyTestedProvider.notifier).passed(key);
      result = (_passed(geminiModelFor(client.model)), true);
    } on ExplainException catch (e) {
      result = (explainErrorMessage(e), false);
    } on Object {
      result = ('Something went wrong.', false);
    }
    if (mounted) {
      setState(() {
        _testing = false;
        _test = result;
      });
    }
  }

  Future<void> _pickModel() async {
    final id = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _ModelList(ref.read(explainModelProvider)),
    );
    if (id == null || !mounted) return;
    setState(() => _test = null);
    await ref.read(explainModelProvider.notifier).set(id);
  }

  /// The test can't tell whether billing is on: that takes a real question.
  static String _passed(GeminiModel m) => m.paid
      ? "Key accepted. This model also needs billing, which isn't checked"
      : 'Working';

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final model = geminiModelFor(ref.watch(explainModelProvider));
    final tested = ref.watch(explainKeyTestedProvider);
    // A pass from an earlier visit still shows as passed.
    final test = _test ?? (tested ? (_passed(model), true) : null);
    final muted = t.textTheme.bodyMedium?.copyWith(
      color: t.colorScheme.onSurfaceVariant,
    );
    return Scaffold(
      appBar: AppBar(title: const Text('AI explain')),
      body: ListView(
        padding: pagePadding(context, top: 0),
        children: [
          Section(
            title: 'Explain',
            children: [
              SwitchListTile(
                secondary: const Icon(Icons.auto_awesome_outlined),
                title: const Text('Turn on Explain'),
                subtitle: Text(
                  tested
                      ? 'Adds a ✨ button to the player'
                      : 'Test your key below first',
                ),
                value: ref.watch(explainEnabledProvider),
                onChanged: tested
                    ? ref.read(explainEnabledProvider.notifier).set
                    : null,
              ),
            ],
          ),
          Section(
            title: 'API key',
            footer:
                'Stored encrypted on this device. On the free plan, Google '
                'may use what you send to improve its products.',
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
                child: TextField(
                  controller: _key,
                  enabled: _keyLoaded,
                  obscureText: !_showKey,
                  autocorrect: false,
                  enableSuggestions: false,
                  onChanged: _setKey,
                  decoration: InputDecoration(
                    labelText: 'Gemini API key',
                    border: const OutlineInputBorder(),
                    suffixIcon: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: _showKey ? 'Hide key' : 'Show key',
                          icon: Icon(
                            _showKey
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                          ),
                          onPressed: () => setState(() => _showKey = !_showKey),
                        ),
                        IconButton(
                          tooltip: 'Paste',
                          icon: const Icon(Icons.content_paste_rounded),
                          onPressed: _paste,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Container(
                // Section centres its rows; the guide reads from the left.
                alignment: AlignmentDirectional.centerStart,
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('How to get a key', style: t.textTheme.titleSmall),
                    const SizedBox(height: 8),
                    for (final (i, step) in const [
                      'Open Google AI Studio and sign in with your Google account.',
                      'Tap "Create API key" and follow the steps.',
                      'Copy the key, come back here and tap the paste button above.',
                    ].indexed)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Text('${i + 1}. $step', style: muted),
                      ),
                    const SizedBox(height: 4),
                    FilledButton.tonalIcon(
                      icon: const Icon(Icons.open_in_new_rounded),
                      label: const Text('Open Google AI Studio'),
                      onPressed: () => launchUrl(
                        Uri.parse('https://aistudio.google.com/apikey'),
                        mode: LaunchMode.externalApplication,
                      ),
                    ),
                  ],
                ),
              ),
              ListTile(
                leading: _testing
                    ? const SizedBox.square(
                        dimension: 24,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Icon(
                        switch (test) {
                          (_, true) => Icons.check_circle_outline_rounded,
                          (_, false) => Icons.error_outline_rounded,
                          null => Icons.wifi_tethering_rounded,
                        },
                        color: switch (test) {
                          (_, true) => Colors.green,
                          (_, false) => t.colorScheme.error,
                          null => null,
                        },
                      ),
                title: const Text('Test your key'),
                subtitle: Text(
                  _testing
                      ? 'Checking with Google…'
                      : test?.$1 ?? 'Checks your key and model',
                ),
                onTap: _testing ? null : _runTest,
              ),
            ],
          ),
          Section(
            title: 'Model',
            children: [
              ListTile(
                title: Text(model.label),
                subtitle: Text(
                  model.paid
                      ? 'Needs a paid key · ${model.summary}'
                      : model.summary,
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: _pickModel,
              ),
            ],
          ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              icon: const Icon(Icons.open_in_new_rounded, size: 18),
              label: const Text('See your usage in Google AI Studio'),
              onPressed: () => launchUrl(
                Uri.parse('https://aistudio.google.com/rate-limit'),
                mode: LaunchMode.externalApplication,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Every model, free ones first; pops with the picked model's id.
class _ModelList extends StatelessWidget {
  const _ModelList(this.selected);
  final String selected;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final gold = t.colorScheme.primary;
    Widget heading(String text) => Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Text(text, style: t.textTheme.titleSmall?.copyWith(color: gold)),
    );
    Widget row(GeminiModel m) => ListTile(
      leading: Icon(
        m.id == selected
            ? Icons.radio_button_checked_rounded
            : Icons.radio_button_unchecked_rounded,
        color: m.id == selected ? gold : null,
      ),
      title: Wrap(
        spacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(m.label),
          if (m == geminiModels.first)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
              decoration: BoxDecoration(
                color: gold,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                'Recommended',
                style: t.textTheme.labelSmall?.copyWith(
                  color: t.colorScheme.onPrimary,
                ),
              ),
            ),
        ],
      ),
      subtitle: Text(m.summary),
      selected: m.id == selected,
      onTap: () => Navigator.of(context).pop(m.id),
    );
    return ListView(
      shrinkWrap: true,
      // The sheet reaches under the system's navigation bar.
      padding: EdgeInsets.only(
        bottom: 16 + MediaQuery.paddingOf(context).bottom,
      ),
      children: [
        heading('Works with a free key'),
        for (final m in geminiModels)
          if (!m.paid) row(m),
        heading('Needs a paid key'),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
          child: Text(
            'Turn on billing for your key in Google AI Studio. A Google AI '
            "Pro or Ultra plan alone isn't enough.",
            style: t.textTheme.bodySmall?.copyWith(
              color: t.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        for (final m in geminiModels)
          if (m.paid) row(m),
      ],
    );
  }
}
