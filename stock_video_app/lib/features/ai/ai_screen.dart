import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../core/analytics.dart';
import '../../core/api.dart';
import '../../core/l10n.dart';
import '../../core/storage.dart';

const _tools = ['script', 'hashtags', 'translate', 'captions', 'voice'];
const _outLangs = {'en': 'English', 'hi': 'हिन्दी', 'bn': 'বাংলা', 'es': 'Español', 'ar': 'العربية', 'pt': 'Português', 'id': 'Indonesia', 'fr': 'Français', 'de': 'Deutsch'};

class AiScreen extends ConsumerStatefulWidget {
  const AiScreen({super.key});
  @override
  ConsumerState<AiScreen> createState() => _AiScreenState();
}

class _AiScreenState extends ConsumerState<AiScreen> {
  String _tool = 'script';
  String _lang = 'en';
  final _input = TextEditingController();
  String? _output;
  bool _busy = false;
  String? _error;
  int? _remaining;
  final _tts = FlutterTts();
  bool _speaking = false;

  @override
  void initState() {
    super.initState();
    _tts.setCompletionHandler(() => mounted ? setState(() => _speaking = false) : null);
    _tts.setCancelHandler(() => mounted ? setState(() => _speaking = false) : null);
  }

  @override
  void dispose() {
    _tts.stop();
    _input.dispose();
    super.dispose();
  }

  Future<void> _generate() async {
    final text = _input.text.trim();
    if (text.isEmpty || _busy) return;
    final l10n = AppL10n.of(context);
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
      _output = null;
    });
    try {
      final res = await ref.read(dioProvider).post('/ai', data: {'tool': _tool, 'input': text, 'lang': _lang, 'device': Store.deviceId});
      final data = res.data as Map<String, dynamic>;
      Analytics.log('ai_generate', {'tool': _tool});
      setState(() {
        _output = data['text'] as String;
        _remaining = data['remaining'] as int?;
      });
    } on DioException catch (e) {
      final code = (e.response?.data is Map) ? (e.response!.data as Map)['error'] : null;
      setState(() => _error = l10n.t(code == 'ai_not_configured' || code == 'busy'
          ? 'ai_unavailable'
          : code == 'daily_limit'
              ? 'ai_limit'
              : 'ai_failed'));
    } catch (_) {
      setState(() => _error = l10n.t('ai_failed'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _speak() async {
    final text = _input.text.trim();
    if (text.isEmpty) return;
    if (_speaking) {
      await _tts.stop();
      return;
    }
    setState(() => _speaking = true);
    await _tts.setLanguage(_ttsLocale(Localizations.localeOf(context).languageCode));
    await _tts.speak(text);
  }

  String _ttsLocale(String l) => switch (l) { 'hi' => 'hi-IN', 'bn' => 'bn-BD', _ => 'en-US' };

  Future<void> _saveVoice() async {
    final text = _input.text.trim();
    if (text.isEmpty) return;
    final failed = context.tr('ai_failed');
    final locale = _ttsLocale(Localizations.localeOf(context).languageCode);
    final dir = await getTemporaryDirectory();
    final name = 'voiceover_${DateTime.now().millisecondsSinceEpoch}.wav';
    await _tts.setLanguage(locale);
    await _tts.awaitSynthCompletion(true);
    await _tts.synthesizeToFile(text, name);
    // flutter_tts writes into the app's external files dir on Android.
    final candidates = [File('${dir.path}/$name')];
    final ext = await getExternalStorageDirectory();
    if (ext != null) candidates.add(File('${ext.path}/$name'));
    for (final f in candidates) {
      if (await f.exists()) {
        Analytics.log('ai_voice_saved');
        await Share.shareXFiles([XFile(f.path)]);
        return;
      }
    }
    if (mounted) setState(() => _error = failed);
  }

  @override
  Widget build(BuildContext context) {
    final isVoice = _tool == 'voice';
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('ai_title'))),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Wrap(spacing: 8, children: [
          for (final t in _tools)
            ChoiceChip(
              label: Text(context.tr('ai_$t')),
              selected: _tool == t,
              onSelected: (_) => setState(() {
                _tool = t;
                _output = null;
                _error = null;
              }),
            ),
        ]),
        const SizedBox(height: 12),
        TextField(
          controller: _input,
          minLines: 3,
          maxLines: 6,
          maxLength: 1000,
          decoration: InputDecoration(hintText: context.tr('ai_hint_$_tool'), border: const OutlineInputBorder()),
        ),
        if (!isVoice) ...[
          Row(children: [
            Text(context.tr('ai_output_lang')),
            const SizedBox(width: 12),
            DropdownButton<String>(
              value: _lang,
              items: [for (final e in _outLangs.entries) DropdownMenuItem(value: e.key, child: Text(e.value))],
              onChanged: (v) => setState(() => _lang = v ?? 'en'),
            ),
          ]),
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: _busy ? null : _generate,
            icon: _busy ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.auto_awesome),
            label: Text(context.tr('ai_generate')),
          ),
        ] else ...[
          Row(children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: _speak,
                icon: Icon(_speaking ? Icons.stop : Icons.play_arrow),
                label: Text(context.tr(_speaking ? 'voice_stop' : 'voice_speak')),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(child: OutlinedButton.icon(onPressed: _saveVoice, icon: const Icon(Icons.save_alt), label: Text(context.tr('voice_save')))),
          ]),
          const SizedBox(height: 6),
          Text(context.tr('voice_note'), style: const TextStyle(fontSize: 11, color: Colors.white54)),
        ],
        if (_error != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error))),
        if (_output != null) ...[
          const SizedBox(height: 16),
          Card(child: Padding(padding: const EdgeInsets.all(14), child: SelectableText(_output!))),
          Row(children: [
            TextButton.icon(
              icon: const Icon(Icons.copy, size: 18),
              label: Text(context.tr('ai_copy')),
              onPressed: () {
                Clipboard.setData(ClipboardData(text: _output!));
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.tr('ai_copied'))));
              },
            ),
            TextButton.icon(icon: const Icon(Icons.share, size: 18), label: Text(context.tr('ai_share')), onPressed: () => Share.share(_output!)),
            const Spacer(),
            if (_remaining != null) Text(context.tr('ai_remaining', {'n': '$_remaining'}), style: const TextStyle(fontSize: 11, color: Colors.white54)),
          ]),
          Text(context.tr('ai_note'), style: const TextStyle(fontSize: 11, color: Colors.white38)),
        ],
      ]),
    );
  }
}
