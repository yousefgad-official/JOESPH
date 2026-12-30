import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:record/record.dart';

import '../../core/format/numerals.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/tokens.dart';
import '../common/toast.dart';

/// Records a voice note on a note.
///
/// The recording is written to a file the app owns and handed back as its path
/// when the user stops: the note keeps the file the same way it keeps a picture.
class NoteRecorderPage extends ConsumerStatefulWidget {
  const NoteRecorderPage({super.key, required this.directory});

  /// Where the app keeps the note's files.
  final Directory directory;

  @override
  ConsumerState<NoteRecorderPage> createState() => _NoteRecorderPageState();
}

class _NoteRecorderPageState extends ConsumerState<NoteRecorderPage> {
  final _recorder = AudioRecorder();
  final _watch = Stopwatch();
  Timer? _ticker;
  bool _recording = false;
  bool _started = false;

  @override
  void dispose() {
    _ticker?.cancel();
    _recorder.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    final strings = context.strings;
    try {
      if (!await _recorder.hasPermission()) {
        if (!mounted) return;
        showToast(context, strings.t('micDenied'));
        return;
      }
      final id = DateTime.now().microsecondsSinceEpoch;
      final path = '${widget.directory.path}/voice-$id.m4a';
      await _recorder.start(const RecordConfig(), path: path);
      _watch
        ..reset()
        ..start();
      _ticker = Timer.periodic(
        const Duration(milliseconds: 250),
        (_) => mounted ? setState(() {}) : null,
      );
      setState(() {
        _recording = true;
        _started = true;
      });
    } catch (_) {
      if (!mounted) return;
      showToast(context, strings.t('recordFailed'));
    }
  }

  Future<void> _stop() async {
    _ticker?.cancel();
    _watch.stop();
    final path = await _recorder.stop();
    if (!mounted) return;
    setState(() => _recording = false);
    if (path == null) return;
    Navigator.of(context).pop(path);
  }

  String get _elapsed {
    final seconds = _watch.elapsed.inSeconds;
    final minutes = seconds ~/ 60;
    final rest = seconds % 60;
    return '$minutes:${rest.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(strings.t('voiceNote'))),
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 160,
                height: 160,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: theme.colorScheme.surfaceContainerLow,
                  border: Border.all(
                    color: _recording
                        ? theme.colorScheme.error
                        : context.colors.brand,
                    width: 2,
                  ),
                ),
                child: Icon(
                  _recording ? Icons.mic : Icons.mic_none,
                  size: 64,
                  color: _recording
                      ? theme.colorScheme.error
                      : context.colors.brand,
                ),
              ),
              const SizedBox(height: Space.l),
              Text(
                Numerals.of(_elapsed, isArabic: strings.isArabic),
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: Space.l),
              if (!_recording && !_started)
                FilledButton.icon(
                  onPressed: _start,
                  icon: const Icon(Icons.fiber_manual_record, size: 18),
                  label: Text(strings.t('startRecording')),
                )
              else if (_recording)
                FilledButton.icon(
                  onPressed: _stop,
                  style: FilledButton.styleFrom(
                    backgroundColor: theme.colorScheme.error,
                  ),
                  icon: const Icon(Icons.stop, size: 18),
                  label: Text(strings.t('stopRecording')),
                )
              else
                FilledButton.icon(
                  onPressed: _start,
                  icon: const Icon(Icons.fiber_manual_record, size: 18),
                  label: Text(strings.t('startRecording')),
                ),
              const SizedBox(height: Space.s),
              Text(
                strings.t('voiceNoteHint'),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
