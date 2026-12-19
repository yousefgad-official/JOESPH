import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';

import '../../app/providers.dart';
import '../../core/errors/guard.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/l10n/keys.dart';
import '../../core/l10n/screens_strings.dart';
import '../../core/theme/tokens.dart';
import '../../domain/models/media_item.dart';
import '../common/toast.dart';
import '../../domain/repositories/media_repository.dart';

/// The in-app video player.
///
/// Everything happens on the device: media_kit decodes the file locally, the
/// position is written back to the library so the next session resumes where
/// this one stopped, and nothing is uploaded anywhere.
class VideoPlayerPage extends ConsumerStatefulWidget {
  const VideoPlayerPage({super.key, required this.item});

  final MediaItem item;

  static Future<void> open(BuildContext context, MediaItem item) {
    return Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => VideoPlayerPage(item: item)),
    );
  }

  @override
  ConsumerState<VideoPlayerPage> createState() => _VideoPlayerPageState();
}

class _VideoPlayerPageState extends ConsumerState<VideoPlayerPage> {
  /// Held as a field because dispose() runs after the widget is deactivated,
  /// and reading a provider through `ref` there throws.
  late final MediaRepository _mediaRepository =
      ref.read(mediaRepositoryProvider);
  late final Player _player;
  late final VideoController _controller;
  final List<StreamSubscription<dynamic>> _subscriptions = [];
  Timer? _saveTimer;

  bool _opened = false;
  bool _playing = false;
  bool _failed = false;
  bool _controlsVisible = true;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  double _speed = 1;
  double _volume = 1;
  double _dim = 0;
  List<AudioTrack> _audioTracks = const <AudioTrack>[];
  String? _subtitleName;

  @override
  void initState() {
    super.initState();
    _speed = widget.item.speed.clamp(0.5, 2.0);
    _player = Player();
    _controller = VideoController(_player);
    _listen();
    _open();
  }

  void _listen() {
    _subscriptions.add(
      _player.stream.playing.listen((value) {
        if (mounted) setState(() => _playing = value);
      }),
    );
    _subscriptions.add(
      _player.stream.position.listen((value) {
        if (mounted) setState(() => _position = value);
        _scheduleSave();
      }),
    );
    _subscriptions.add(
      _player.stream.duration.listen((value) {
        if (mounted) setState(() => _duration = value);
      }),
    );
    _subscriptions.add(
      _player.stream.tracks.listen((tracks) {
        if (mounted) setState(() => _audioTracks = tracks.audio);
      }),
    );
    _subscriptions.add(
      _player.stream.error.listen((_) {
        if (mounted) setState(() => _failed = true);
      }),
    );
    // The end of the file: the player stopped, but nothing told the screen, so
    // it kept showing a pause button over a finished clip and saved a position
    // at the very end. Rewind to the start and show it as not playing, ready to
    // play again from the beginning.
    _subscriptions.add(
      _player.stream.completed.listen((done) async {
        if (!done || !mounted) return;
        await _guard(_player.pause);
        await _guard(() => _player.seek(Duration.zero));
        if (!mounted) return;
        setState(() {
          _playing = false;
          _position = Duration.zero;
        });
        await _mediaRepository.saveProgress(
          widget.item.id,
          positionMs: 0,
          durationMs: _duration.inMilliseconds,
          speedPermille: (_speed * 1000).round(),
          played: true,
        );
      }),
    );
  }

  Future<void> _open() async {
    if (!File(widget.item.path).existsSync()) {
      if (mounted) setState(() => _failed = true);
      return;
    }
    try {
      await _player.open(Media(widget.item.path));
      await _player.setRate(_speed);
      if (widget.item.positionMs > 0) {
        await _player.seek(Duration(milliseconds: widget.item.positionMs));
      }
      // Open does not always start playback on every platform, so start it
      // explicitly and then take the state the player actually reports.
      await _player.play();
      debugPrint(
        'JOESPH player: playing=${_player.state.playing} '
        'position=${_player.state.position} '
        'duration=${_player.state.duration} '
        'completed=${_player.state.completed} '
        'buffering=${_player.state.buffering}',
      );
      if (!_player.state.playing) {
        // One retry, then report the state so the failure is diagnosable
        // instead of looking like a black screen.
        await Future<void>.delayed(const Duration(milliseconds: 600));
        await _player.play();
        debugPrint(
          'JOESPH player retry: playing=${_player.state.playing} '
          'position=${_player.state.position} '
          'completed=${_player.state.completed} '
          'buffering=${_player.state.buffering}',
        );
      }
      if (mounted) {
        setState(() {
          _opened = true;
          // play() was called, so the intent is playing; the stream corrects
          // this if the decoder refuses.
          _playing = true;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  void _scheduleSave() {
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(seconds: 3), _saveProgress);
  }

  void _saveProgress() {
    if (!_opened) return;
    final position = _position.inMilliseconds;
    final duration = _duration.inMilliseconds;
    if (duration <= 0) return;
    _mediaRepository
        .saveProgress(
          widget.item.id,
          positionMs: position,
          durationMs: duration,
          speedPermille: (_speed * 1000).round(),
          played: true,
        );
  }

  @override
  void dispose() {
    _saveTimer?.cancel();
    _saveProgress();
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
    _player.dispose();
    super.dispose();
  }

  /// A decoder that refuses the file, a missing codec or a platform without
  /// the plugin all throw. Left unguarded the button looks dead, the user
  /// presses it again, and the second press makes it worse.
  Future<bool> _guard(Future<void> Function() action) => guard(
    action,
    onFailure: () {
      if (mounted) showToast(context, context.strings.t(S.actionFailed));
    },
  );

  Future<void> _togglePlay() async {
    await _guard(_player.playOrPause);
  }

  Future<void> _seekRelative(int seconds) async {
    final target = _position + Duration(seconds: seconds);
    final clamped = target < Duration.zero
        ? Duration.zero
        : (target > _duration ? _duration : target);
    await _guard(() => _player.seek(clamped));
  }

  Future<void> _seekTo(int milliseconds) async {
    await _guard(() => _player.seek(Duration(milliseconds: milliseconds)));
  }

  Future<void> _setVolume(double volume) async {
    await _guard(() => _player.setVolume(volume));
  }

  Future<void> _setSpeed(double speed) async {
    setState(() => _speed = speed);
    await _guard(() => _player.setRate(speed));
  }

  Future<void> _pickSubtitle() async {
    final strings = context.strings;
    final files = await guardValue<List<PlatformFile>>(
      () => FilePicker.pickFiles(
        dialogTitle: strings.t(L.videoSubtitle),
        type: FileType.custom,
        allowedExtensions: const ['srt', 'vtt'],
      ),
      onFailure: () {
        if (mounted) showToast(context, strings.t(S.actionFailed));
      },
    );
    if (files == null || files.isEmpty) return;
    final path = files.single.path;
    if (path == null) return;
    final loaded = await _guard(
      () => _player.setSubtitleTrack(SubtitleTrack.uri(path)),
    );
    if (loaded && mounted) {
      setState(() => _subtitleName = files.single.name);
      showToast(context, strings.t(L.videoSubtitleLoaded));
    }
  }

  Future<void> _pickAudioTrack() async {
    if (_audioTracks.length < 2) return;
    final strings = context.strings;
    final chosen = await showDialog<AudioTrack>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        title: Text(strings.t(L.videoAudioTrack)),
        children: [
          for (final track in _audioTracks)
            SimpleDialogOption(
              onPressed: () => Navigator.of(dialogContext).pop(track),
              child: Text(
                (track.title?.isNotEmpty ?? false)
                    ? track.title!
                    : (track.language ?? strings.t(L.videoAudioTrack)),
              ),
            ),
        ],
      ),
    );
    if (chosen != null) await _guard(() => _player.setAudioTrack(chosen));
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(
          widget.item.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          IconButton(
            tooltip: strings.t(L.videoSubtitle),
            onPressed: _opened ? _pickSubtitle : null,
            icon: const Icon(Icons.subtitles_outlined),
          ),
          if (_audioTracks.length > 1)
            IconButton(
              tooltip: strings.t(L.videoAudioTrack),
              onPressed: _pickAudioTrack,
              icon: const Icon(Icons.graphic_eq),
            ),
        ],
      ),
      body: SafeArea(
        child: _failed
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(Space.l),
                  child: Text(
                    strings.t(L.videoUnsupported),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: Colors.white70,
                    ),
                  ),
                ),
              )
            : Column(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () => setState(
                        () => _controlsVisible = !_controlsVisible,
                      ),
                      onVerticalDragUpdate: (details) {
                        // Drag on the right half sets the volume, on the left
                        // half dims the picture. Both stay inside the player,
                        // so nothing else on the device changes.
                        final width = MediaQuery.sizeOf(context).width;
                        final onRight =
                            details.globalPosition.dx > width / 2;
                        setState(() {
                          if (onRight) {
                            _volume = (_volume - details.delta.dy / 300)
                                .clamp(0.0, 1.0);
                          } else {
                            _dim = (_dim + details.delta.dy / 400)
                                .clamp(0.0, 0.8);
                          }
                        });
                        if (onRight) _setVolume(_volume * 100);
                      },
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Center(
                            child: AspectRatio(
                              aspectRatio: 16 / 9,
                              child: Video(
                                controller: _controller,
                                controls: NoVideoControls,
                              ),
                            ),
                          ),
                          if (_dim > 0)
                            IgnorePointer(
                              child: Container(color: Colors.black.withValues(alpha: _dim)),
                            ),
                          if (_controlsVisible)
                            _controlsOverlay(context, strings, theme),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _controlsOverlay(
    BuildContext context,
    AppStrings strings,
    ThemeData theme,
  ) {
    return Align(
      alignment: Alignment.bottomCenter,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: Space.m,
          vertical: Space.s,
        ),
        color: Colors.black.withValues(alpha: 0.55),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Slider(
              value: _duration.inMilliseconds <= 0
                  ? 0
                  : _position.inMilliseconds
                        .clamp(0, _duration.inMilliseconds)
                        .toDouble(),
              max: _duration.inMilliseconds <= 0
                  ? 1
                  : _duration.inMilliseconds.toDouble(),
              onChanged: (value) => _seekTo(value.round()),
            ),
            Row(
              children: [
                Text(
                  '${_clock(_position)} / ${_clock(_duration)}',
                  textDirection: TextDirection.ltr,
                  style: const TextStyle(color: Colors.white, fontSize: 12),
                ),
                const Spacer(),
                IconButton(
                  tooltip: strings.t(L.videoBack10),
                  onPressed: () => _seekRelative(-10),
                  icon: const Icon(Icons.replay_10, color: Colors.white),
                ),
                IconButton(
                  tooltip: _playing ? strings.t(L.pause) : strings.t(L.play),
                  onPressed: _opened ? _togglePlay : null,
                  icon: Icon(
                    _playing ? Icons.pause_circle : Icons.play_circle,
                    color: Colors.white,
                    size: 40,
                  ),
                ),
                IconButton(
                  tooltip: strings.t(L.videoForward10),
                  onPressed: () => _seekRelative(10),
                  icon: const Icon(Icons.forward_10, color: Colors.white),
                ),
                const Spacer(),
                PopupMenuButton<double>(
                  tooltip: strings.t(L.videoSpeed),
                  initialValue: _speed,
                  onSelected: _setSpeed,
                  itemBuilder: (menuContext) => [
                    for (final value in const [0.5, 0.75, 1.0, 1.25, 1.5, 2.0])
                      PopupMenuItem<double>(
                        value: value,
                        child: Text('${value}x'),
                      ),
                  ],
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Text(
                      '${_speed}x',
                      textDirection: TextDirection.ltr,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                IconButton(
                  tooltip: strings.t(L.videoFullscreen),
                  onPressed: () => _openFullscreen(context),
                  icon: const Icon(Icons.fullscreen, color: Colors.white),
                ),
              ],
            ),
            if (_subtitleName != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  '${strings.t(L.videoSubtitle)}: $_subtitleName',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white70, fontSize: 11),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _openFullscreen(BuildContext context) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          backgroundColor: Colors.black,
          body: Stack(
            children: [
              Center(
                child: AspectRatio(
                  aspectRatio: 16 / 9,
                  child: Video(
                    controller: _controller,
                    controls: NoVideoControls,
                  ),
                ),
              ),
              Positioned(
                top: 8,
                left: 8,
                child: SafeArea(
                  child: IconButton(
                    tooltip: context.strings.t(L.videoFullscreen),
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(
                      Icons.fullscreen_exit,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _clock(Duration value) {
    final minutes = value.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = value.inSeconds.remainder(60).toString().padLeft(2, '0');
    final hours = value.inHours;
    return hours > 0 ? '$hours:$minutes:$seconds' : '$minutes:$seconds';
  }
}
