import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gal/gal.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:video_player/video_player.dart';
import '../../core/analytics.dart';
import '../../core/l10n.dart';
import '../../core/models.dart';
import '../../core/storage.dart';

const _channel = MethodChannel('com.radonshadow.freestockvideo/editor');

/// Quick editor: trim, 9:16 crop, text overlay, optional music. Export runs on-device (Media3 Transformer).
class EditorScreen extends ConsumerStatefulWidget {
  const EditorScreen({super.key, required this.item});
  final VideoItem item; // must have localPath

  @override
  ConsumerState<EditorScreen> createState() => _EditorScreenState();
}

class _EditorScreenState extends ConsumerState<EditorScreen> {
  late final VideoPlayerController _c = VideoPlayerController.file(File(widget.item.localPath!));
  RangeValues _range = const RangeValues(0, 1);
  double _max = 1;
  final _text = TextEditingController();
  String _pos = 'bottom';
  bool _crop = true;
  String? _audio;
  bool _ready = false;
  double? _progress; // non-null while exporting
  String _mode = 'edit'; // edit | compress | audio
  double _speed = 1;
  String _filter = 'none';
  double _videoVol = 1, _musicVol = 1;
  int _compressHeight = 720;

  @override
  void initState() {
    super.initState();
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'progress' && mounted) setState(() => _progress = (call.arguments as num).toDouble());
    });
    _c.initialize().then((_) {
      if (!mounted) return;
      _max = _c.value.duration.inMilliseconds / 1000.0;
      setState(() {
        _range = RangeValues(0, _max);
        _ready = true;
      });
      _c.setLooping(true);
      _c.play();
    });
  }

  @override
  void dispose() {
    _channel.setMethodCallHandler(null);
    _c.dispose();
    _text.dispose();
    super.dispose();
  }

  Future<void> _pickAudio() async {
    try {
      final r = await FilePicker.pickFiles(type: FileType.audio);
      final path = r.isEmpty ? null : r.first.path;
      if (path != null && mounted) setState(() => _audio = path);
    } catch (_) {
      // picker cancelled
    }
  }

  Future<void> _export() async {
    final l10n = AppL10n.of(context);
    final messenger = ScaffoldMessenger.of(context);
    _c.pause();
    setState(() => _progress = 0);
    final dir = await getApplicationDocumentsDirectory();
    final id = -DateTime.now().millisecondsSinceEpoch; // negative id = user-made clip
    final isAudio = _mode == 'audio';
    final out = '${dir.path}/downloads/${_mode}_${-id}.${isAudio ? 'm4a' : 'mp4'}';
    try {
      await _channel.invokeMethod('export', {
        'input': widget.item.localPath,
        'output': out,
        'startMs': (_range.start * 1000).round(),
        'endMs': (_range.end * 1000).round(),
        'text': _text.text,
        'position': _pos,
        'crop916': _crop,
        'audio': _audio,
        'mode': _mode,
        'speed': _speed,
        'filter': _filter,
        'videoVolume': _videoVol,
        'musicVolume': _musicVol,
        'compressHeight': _compressHeight,
        'compressBitrate': _compressHeight >= 720 ? 2500000 : 1200000,
      });
      if (isAudio) {
        Analytics.log('editor_audio_extract');
        messenger.showSnackBar(SnackBar(content: Text(l10n.t('audio_ready'))));
        await Share.shareXFiles([XFile(out)]);
        if (mounted) Navigator.of(context).pop();
        return;
      }
      try {
        await Gal.putVideo(out, album: 'Free Stock Video');
      } catch (_) {}
      final v = widget.item;
      ref.read(downloadsProvider.notifier).add(DownloadedVideo(
            item: VideoItem(id: id, tags: v.tags, user: v.user, pageUrl: v.pageUrl, thumb: v.thumb, duration: (_range.end - _range.start).round(), files: const {}),
            path: out,
            quality: Quality.hd,
            at: DateTime.now(),
          ));
      Analytics.log('editor_export', {'mode': _mode});
      messenger.showSnackBar(SnackBar(content: Text(l10n.t('export_done'))));
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.t('export_failed'))));
      if (mounted) setState(() => _progress = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final exporting = _progress != null;
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('editor_title'))),
      body: !_ready
          ? const Center(child: CircularProgressIndicator())
          : ListView(padding: const EdgeInsets.all(16), children: [
              Center(
                child: SizedBox(
                  height: 320,
                  child: AspectRatio(
                    aspectRatio: _crop ? 9 / 16 : _c.value.aspectRatio,
                    child: ClipRect(
                      child: FittedBox(
                        fit: BoxFit.cover,
                        child: SizedBox(width: _c.value.size.width, height: _c.value.size.height, child: VideoPlayer(_c)),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              SegmentedButton<String>(
                segments: [
                  ButtonSegment(value: 'edit', label: Text(context.tr('mode_edit'))),
                  ButtonSegment(value: 'compress', label: Text(context.tr('mode_compress'))),
                  ButtonSegment(value: 'audio', label: Text(context.tr('mode_audio'))),
                ],
                selected: {_mode},
                onSelectionChanged: exporting ? null : (s) => setState(() => _mode = s.first),
              ),
              const SizedBox(height: 8),
              if (_mode == 'edit') ..._editControls(exporting),
              if (_mode == 'compress') ...[
                Text(context.tr('compress_to')),
                const SizedBox(height: 4),
                SegmentedButton<int>(
                  segments: const [ButtonSegment(value: 720, label: Text('720p')), ButtonSegment(value: 480, label: Text('480p')), ButtonSegment(value: 360, label: Text('360p'))],
                  selected: {_compressHeight},
                  onSelectionChanged: exporting ? null : (s) => setState(() => _compressHeight = s.first),
                ),
                const SizedBox(height: 4),
                Text(context.tr('compress_note'), style: const TextStyle(fontSize: 11, color: Colors.white54)),
              ],
              if (_mode == 'audio') Text(context.tr('audio_note'), style: const TextStyle(fontSize: 12, color: Colors.white54)),
              _trimControls(exporting),
              const SizedBox(height: 16),
              if (exporting) ...[
                LinearProgressIndicator(value: _progress == 0 ? null : _progress),
                const SizedBox(height: 8),
                Center(child: Text(context.tr('exporting'))),
              ] else
                FilledButton.icon(
                  onPressed: _export,
                  icon: const Icon(Icons.movie_creation_outlined),
                  label: Text(context.tr(_mode == 'edit' ? 'export' : _mode == 'compress' ? 'export_compress' : 'export_audio')),
                ),
            ]),
    );
  }

  Widget _trimControls(bool exporting) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('${context.tr('trim')}: ${_range.start.toStringAsFixed(1)}s – ${_range.end.toStringAsFixed(1)}s'),
        RangeSlider(
          values: _range,
          min: 0,
          max: _max,
          onChanged: exporting
              ? null
              : (r) {
                  setState(() => _range = r);
                  _c.seekTo(Duration(milliseconds: (r.start * 1000).round()));
                },
        ),
      ]);

  List<Widget> _editControls(bool exporting) {
    return [
      SwitchListTile(contentPadding: EdgeInsets.zero, title: Text(context.tr('crop916')), value: _crop, onChanged: exporting ? null : (v) => setState(() => _crop = v)),
      Text(context.tr('speed')),
      Wrap(spacing: 8, children: [
        for (final v in [0.5, 1.0, 1.5, 2.0])
          ChoiceChip(label: Text('${v}x'), selected: _speed == v, onSelected: exporting ? null : (_) => setState(() => _speed = v)),
      ]),
      const SizedBox(height: 8),
      Text(context.tr('filter')),
      Wrap(spacing: 8, children: [
        for (final f in ['none', 'grayscale', 'vivid', 'warm', 'cool'])
          ChoiceChip(label: Text(context.tr('f_$f')), selected: _filter == f, onSelected: exporting ? null : (_) => setState(() => _filter = f)),
      ]),
      const SizedBox(height: 8),
      TextField(controller: _text, enabled: !exporting, maxLength: 60, decoration: InputDecoration(hintText: context.tr('caption_hint'), border: const OutlineInputBorder())),
      SegmentedButton<String>(
        segments: [
          ButtonSegment(value: 'top', label: Text(context.tr('pos_top'))),
          ButtonSegment(value: 'middle', label: Text(context.tr('pos_middle'))),
          ButtonSegment(value: 'bottom', label: Text(context.tr('pos_bottom'))),
        ],
        selected: {_pos},
        onSelectionChanged: exporting ? null : (s) => setState(() => _pos = s.first),
      ),
      const SizedBox(height: 12),
      if (_audio == null) ...[
        OutlinedButton.icon(onPressed: exporting ? null : _pickAudio, icon: const Icon(Icons.music_note), label: Text(context.tr('add_music'))),
        Text(context.tr('vol_video')),
        Slider(value: _videoVol, onChanged: exporting ? null : (v) => setState(() => _videoVol = v)),
      ] else ...[
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.music_note),
          title: Text(_audio!.split('/').last, maxLines: 1, overflow: TextOverflow.ellipsis),
          trailing: IconButton(tooltip: context.tr('remove_music'), icon: const Icon(Icons.close), onPressed: exporting ? null : () => setState(() => _audio = null)),
        ),
        Text(context.tr('vol_music')),
        Slider(value: _musicVol, onChanged: exporting ? null : (v) => setState(() => _musicVol = v)),
      ],
      Text(context.tr('music_note'), style: const TextStyle(fontSize: 11, color: Colors.white38)),
    ];
  }
}
