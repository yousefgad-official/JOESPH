import 'dart:async';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/format/numerals.dart';
import '../../core/errors/guard.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/l10n/screens_strings.dart';
import '../../core/l10n/keys.dart';
import '../../core/theme/tokens.dart';
import '../../domain/models/media_item.dart';
import '../../domain/repositories/media_repository.dart';
import '../../design/design.dart';
import '../common/page_scaffold.dart';
import '../common/section_card.dart';
import '../common/toast.dart';
import '../common/async_view.dart';
import 'video_player_page.dart';

/// The media library: the user's own local audio and video files, with resume
/// positions and speed kept locally. Nothing is copied, uploaded or downloaded.
class MediaPage extends ConsumerStatefulWidget {
  const MediaPage({super.key});

  @override
  ConsumerState<MediaPage> createState() => _MediaPageState();
}

class _MediaPageState extends ConsumerState<MediaPage> {
  final AudioPlayer _player = AudioPlayer();
  StreamSubscription<Duration>? _positionSub;
  StreamSubscription<Duration>? _durationSub;
  StreamSubscription<void>? _completeSub;
  Timer? _sleepTimer;
  Timer? _saveTimer;

  /// Kept as a field because the player writes the resume position while the
  /// page is being disposed, and `ref` is unsafe at that point.
  late final MediaRepository _repository = ref.read(mediaRepositoryProvider);

  MediaItem? _current;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  bool _playing = false;
  bool _favouritesOnly = false;
  int _sleepMinutes = 0;

  @override
  void dispose() {
    _positionSub?.cancel();
    _durationSub?.cancel();
    _completeSub?.cancel();
    _sleepTimer?.cancel();
    _saveTimer?.cancel();
    _saveProgressNow();
    _player.dispose();
    super.dispose();
  }

  void _saveProgressNow() {
    final item = _current;
    if (item == null) return;
    _repository.saveProgress(
      item.id,
      positionMs: _position.inMilliseconds,
      durationMs: _duration.inMilliseconds,
    );
  }

  /// Every call into the player goes through here.
  ///
  /// A player failure is not exceptional: a corrupt file, an unsupported
  /// codec, a revoked permission or a missing platform implementation all
  /// throw from inside `onPressed`. Left uncaught, the button looks dead and
  /// the user presses it again. The failure has to become a sentence.
  Future<bool> _guard(Future<void> Function() action) => guard(
    action,
    onFailure: () {
      if (mounted) showToast(context, context.strings.t(S.mediaPlayFailed));
    },
  );

  Future<void> _open(MediaItem item) async {
    _saveProgressNow();
    _positionSub?.cancel();
    _durationSub?.cancel();
    _completeSub?.cancel();

    setState(() {
      _current = item;
      _position = Duration(milliseconds: item.positionMs);
      _duration = Duration(milliseconds: item.durationMs);
      _playing = false;
    });

    if (item.kind == MediaKind.video) {
      // Stop the audio before the video takes the screen: two things playing at
      // once is not something the user asked for.
      await _player.stop();
      if (!mounted) return;
      setState(() => _playing = false);
      await VideoPlayerPage.open(context, item);
      return;
    }
    if (!File(item.path).existsSync()) {
      showToast(context, context.strings.t(L.emptyMediaHint));
      return;
    }

    final started = await _guard(() async {
      await _player.setReleaseMode(ReleaseMode.stop);
      await _player.setPlaybackRate(item.speed);
      await _player.play(DeviceFileSource(item.path));
      if (item.positionMs > 0) {
        await _player.seek(Duration(milliseconds: item.positionMs));
      }
    });
    if (!started || !mounted) return;
    setState(() => _playing = true);

    // Without this the track length stays at the library's zero, so the seek
    // bar never moves past its first second and the saved progress records a
    // duration of nothing.
    _durationSub = _player.onDurationChanged.listen((value) {
      if (!mounted || value <= Duration.zero) return;
      setState(() => _duration = value);
      final item = _current;
      if (item != null) {
        _repository.saveProgress(
          item.id,
          positionMs: _position.inMilliseconds,
          durationMs: value.inMilliseconds,
        );
      }
    });
    _positionSub = _player.onPositionChanged.listen((value) {
      if (!mounted) return;
      setState(() => _position = value);
      _saveTimer?.cancel();
      _saveTimer = Timer(const Duration(seconds: 3), _saveProgressNow);
    });
    _completeSub = _player.onPlayerComplete.listen((_) {
      if (!mounted) return;
      setState(() => _playing = false);
      final item = _current;
      if (item != null) {
        _repository.saveProgress(
          item.id,
          positionMs: 0,
          durationMs: _duration.inMilliseconds,
          played: true,
        );
      }
    });
  }

  Future<void> _togglePlay() async {
    final item = _current;
    if (item == null) return;
    if (_playing) {
      if (!await _guard(_player.pause)) return;
      _saveProgressNow();
      if (!mounted) return;
      setState(() => _playing = false);
    } else {
      if (_position > Duration.zero) {
        if (!await _guard(_player.resume)) return;
        if (!mounted) return;
        setState(() => _playing = true);
      } else {
        await _open(item);
      }
    }
  }

  Future<void> _addFiles() async {
    final files = await guardValue<List<PlatformFile>>(
      () => FilePicker.pickFiles(
      dialogTitle: context.strings.t(L.addFiles),
      type: FileType.custom,
      allowedExtensions: const [
        'mp3',
        'm4a',
        'aac',
        'wav',
        'ogg',
        'opus',
        'flac',
        'mp4',
        'mkv',
        'mov',
        'webm',
      ],
      ),
      onFailure: () {
        if (mounted) showToast(context, context.strings.t(S.actionFailed));
      },
    );
    if (files == null || files.isEmpty) return;
    final repository = ref.read(mediaRepositoryProvider);
    var added = 0;
    for (final file in files) {
      final path = file.path;
      if (path == null) continue;
      final extension = path.split('.').last.toLowerCase();
      final kind = const {'mp4', 'mkv', 'mov', 'webm'}.contains(extension)
          ? MediaKind.video
          : MediaKind.audio;
      await repository.add(path: path, title: file.name, kind: kind);
      added++;
    }
    if (!mounted || added == 0) return;
    showToast(context, '${context.strings.t(L.addFiles)} · $added');
  }

  /// A length of a recording, in the digits the interface reads in.
  String _clock(Duration value, AppStrings strings) {
    final minutes = value.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = value.inSeconds.remainder(60).toString().padLeft(2, '0');
    final hours = value.inHours;
    final text = hours > 0 ? '$hours:$minutes:$seconds' : '$minutes:$seconds';
    return Numerals.of(text, isArabic: strings.isArabic);
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final theme = Theme.of(context);
    final mediaAsync = ref.watch(mediaItemsProvider);
    final items = mediaAsync.value ?? const <MediaItem>[];
    final visible = _favouritesOnly
        ? items.where((item) => item.favourite).toList()
        : items;

    return AsyncGate<List<MediaItem>>(
      value: mediaAsync,
      onRetry: () => ref.invalidate(mediaItemsProvider),
      builder: (context, items) => PageScaffold(
        title: strings.t(L.media),
        actions: [
          FilledButton.icon(
            onPressed: _addFiles,
            icon: const Icon(Icons.library_add_outlined, size: 18),
            label: Text(strings.t(L.addFiles)),
          ),
        ],
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_current != null) ...[
              _playerCard(strings, theme),
              const SizedBox(height: Space.m),
            ],
            AppSegmentedTabs(
              expanded: true,
              index: _favouritesOnly ? 1 : 0,
              onChanged: (index) =>
                  setState(() => _favouritesOnly = index == 1),
              items: [strings.t(L.allGroups), strings.t(L.favouritesOnly)],
            ),
            const SizedBox(height: Space.m),
            Expanded(
              child: visible.isEmpty
                  ? Center(
                      child: SectionCard(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.library_music_outlined,
                              size: 42,
                              color: theme.colorScheme.secondary,
                            ),
                            const SizedBox(height: Space.m),
                            Text(
                              strings.t(L.emptyMedia),
                              style: theme.textTheme.titleMedium,
                            ),
                            const SizedBox(height: Space.s),
                            Text(
                              strings.t(L.emptyMediaHint),
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                                height: 1.6,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : ListView.separated(
                      padding: EdgeInsets.only(
                        bottom: MediaQuery.paddingOf(context).bottom + 96,
                      ),
                      itemCount: visible.length,
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: Space.s),
                      itemBuilder: (context, index) =>
                          _mediaTile(strings, theme, visible[index]),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _playerCard(AppStrings strings, ThemeData theme) {
    final item = _current!;
    final total = _duration.inMilliseconds > 0
        ? _duration.inMilliseconds.toDouble()
        : 1.0;
    return SectionCard(
      padding: const EdgeInsets.all(Space.m),
      child: Column(
        children: [
          Row(
            children: [
              Icon(
                Icons.graphic_eq,
                size: 18,
                color: theme.colorScheme.secondary,
              ),
              const SizedBox(width: Space.s),
              Expanded(
                child: Text(
                  item.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              IconButton(
                tooltip: _playing ? strings.t(L.pause) : strings.t(L.play),
                onPressed: _togglePlay,
                icon: Icon(
                  _playing ? Icons.pause_circle : Icons.play_circle,
                  size: 34,
                  color: theme.colorScheme.secondary,
                ),
              ),
            ],
          ),
          Slider(
            value: _position.inMilliseconds.clamp(0, total.toInt()).toDouble(),
            max: total,
            onChanged: (value) async {
              final target = Duration(milliseconds: value.round());
              setState(() => _position = target);
              await _player.seek(target);
            },
          ),
          Row(
            children: [
              Text(
                _clock(_position, strings),
                style: theme.textTheme.bodySmall,
              ),
              const Spacer(),
              Text(
                _clock(_duration, strings),
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
          const SizedBox(height: Space.s),
          Wrap(
            spacing: Space.s,
            runSpacing: Space.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (final speed in const [750, 1000, 1250, 1500, 2000])
                ChoiceChip(
                  label: Text('${(speed / 1000).toStringAsFixed(2)}x'),
                  selected: item.speedPermille == speed,
                  onSelected: (_) async {
                    await ref
                        .read(mediaRepositoryProvider)
                        .setSpeed(item.id, speed);
                    await _player.setPlaybackRate(speed / 1000);
                    if (mounted) setState(() {});
                  },
                ),
              for (final minutes in const [0, 15, 30, 45])
                ActionChip(
                  avatar: Icon(
                    Icons.bedtime_outlined,
                    size: 16,
                    color: minutes == _sleepMinutes
                        ? theme.colorScheme.secondary
                        : theme.colorScheme.onSurfaceVariant,
                  ),
                  label: Text(
                    minutes == 0
                        ? strings.t(L.sleepOff)
                        : '$minutes ${strings.t(L.minutesShort)}',
                  ),
                  onPressed: () {
                    _sleepTimer?.cancel();
                    setState(() => _sleepMinutes = minutes);
                    if (minutes > 0) {
                      _sleepTimer = Timer(Duration(minutes: minutes), () async {
                        await _player.pause();
                        if (mounted) setState(() => _playing = false);
                      });
                    }
                  },
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _mediaTile(AppStrings strings, ThemeData theme, MediaItem item) {
    final isCurrent = _current?.id == item.id;
    return Material(
      color: isCurrent
          ? theme.colorScheme.secondary.withValues(alpha: 0.10)
          : theme.colorScheme.surfaceContainerLow,
      borderRadius: Radii.cardBorder,
      child: InkWell(
        borderRadius: Radii.cardBorder,
        onTap: () => _open(item),
        child: Padding(
          padding: const EdgeInsets.all(Space.m),
          child: Row(
            children: [
              Icon(
                item.kind == MediaKind.video
                    ? Icons.movie_outlined
                    : Icons.music_note_outlined,
                color: theme.colorScheme.secondary,
              ),
              const SizedBox(width: Space.m),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      item.positionMs > 0
                          ? '${strings.t(L.resumeAt)} ${_clock(Duration(milliseconds: item.positionMs), strings)}'
                          : item.path.split('/').last,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontSize: 11,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    if (item.durationMs > 0) ...[
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: item.progress,
                          minHeight: 4,
                          backgroundColor:
                              theme.colorScheme.surfaceContainerHighest,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              IconButton(
                tooltip: context.strings.t(L.favorites),
                onPressed: () =>
                    ref.read(mediaRepositoryProvider).toggleFavourite(item.id),
                icon: Icon(
                  item.favourite ? Icons.star : Icons.star_outline,
                  size: 20,
                  color: item.favourite
                      ? theme.colorScheme.secondary
                      : theme.colorScheme.onSurfaceVariant,
                ),
              ),
              IconButton(
                tooltip: strings.t(L.removeItem),
                onPressed: () =>
                    ref.read(mediaRepositoryProvider).remove(item.id),
                icon: const Icon(Icons.close, size: 18),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
