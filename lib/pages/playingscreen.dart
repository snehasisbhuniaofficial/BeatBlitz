import 'dart:math';
import 'package:audio_session/audio_session.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_sliding_box/flutter_sliding_box.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:music_streaming_app/main.dart';
import 'package:music_streaming_app/models/common.dart';
import 'package:music_streaming_app/models/globalclass.dart' as globalclass;
import 'package:music_streaming_app/models/song.dart';
import 'package:music_streaming_app/pages/homepage.dart';
import 'package:readmore/readmore.dart';
import 'package:rxdart/rxdart.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PlayingScreen extends StatefulWidget {
  // ignore: deprecated_member_use
  ConcatenatingAudioSource playlist;
  int musicindex;
  int id;
  List<Song> listsong = [];

  PlayingScreen(
    this.playlist,
    this.musicindex,
    this.id,
    this.listsong, {
    super.key,
  });

  @override
  State<PlayingScreen> createState() => PlayingScreenState(playlist);
}

class PlayingScreenState extends State<PlayingScreen>
    with WidgetsBindingObserver {
  static bool isPlayerInitialized = false;
  // ignore: deprecated_member_use
  ConcatenatingAudioSource playlist;
  PlayingScreenState(this.playlist);

  static int beforeid = 0;
  static int beforeindex = 0;

  late SharedPreferences sp;

  Future playmusic() async {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (beforeid == widget.id &&
          beforeindex == widget.musicindex &&
          isPlayerInitialized == true) {
        // player.play();
      } else {
        isPlayerInitialized = true;
        beforeid = widget.id;
        beforeindex = widget.musicindex;
        _init().whenComplete(() => null);
      }
    });
  }

  @override
  void dispose() {
    globalclass.controller.add(true);
    super.dispose();
  }

  Future<void> _init() async {
    final session = await AudioSession.instance;
    await session.configure(const AudioSessionConfiguration.speech());

    player.playbackEventStream.listen(
      (event) {},
      onError: (Object e, StackTrace stackTrace) {
        print('A stream error occurred: $e');
      },
    );
    try {
      setState(() async {
        sp = await SharedPreferences.getInstance();
        bool suffle = sp.getBool('suffle') ?? false;
        int loop = sp.getInt('loop') ?? 0;
        await player
            .setAudioSource(
              playlist,
              preload: true,
              initialIndex: widget.musicindex,
              initialPosition: Duration.zero,
            )
            .whenComplete(() {
              if (loop == 0) {
                player.setLoopMode(LoopMode.all);
              } else if (loop == 2) {
                player.setLoopMode(LoopMode.off);
              } else {
                player.setLoopMode(LoopMode.one);
              }

              suffle == true ? player.setShuffleModeEnabled(suffle) : null;
              player.play();
            });
      });
      // ignore: unused_catch_stack
    } catch (e, stackTrace) {
      // Catch load errors: 404, invalid url ...
      print("Error loading playlist: $e");
    }
  }

  Stream<PositionData> get _positionDataStream =>
      Rx.combineLatest3<Duration, Duration, Duration?, PositionData>(
        player.positionStream,
        player.bufferedPositionStream,
        player.durationStream,
        (position, bufferedPosition, duration) =>
            PositionData(position, bufferedPosition, duration ?? Duration.zero),
      );

  late MediaItem metadata = MediaItem(id: ' ', title: ' ');

  Widget imageProfile() {
    return Container(
      color: Colors.transparent,
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      child: StreamBuilder<SequenceState?>(
        stream: player.sequenceStateStream,
        builder: (context, snapshot) {
          final state = snapshot.data;

          if (state?.sequence.isEmpty ?? true) {
            return const SizedBox();
          }
          metadata = state?.currentSource!.tag as MediaItem;

          return LayoutBuilder(
            builder: (context, constraints) {
              double screenWidth = constraints.maxWidth;
              double screenHeight = constraints.maxHeight;

              double imageSize = screenWidth * 0.15;
              double titleFont = screenWidth < 400 ? 16 : 20;
              double artistFont = screenWidth < 400 ? 14 : 17;

              return SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: SizedBox(
                            width: imageSize,
                            height: imageSize,
                            child: CachedNetworkImage(
                              fit: BoxFit.cover,
                              imageUrl: metadata.artUri.toString(),
                              placeholder: (context, url) => const Center(
                                child: CircularProgressIndicator(),
                              ),
                              errorWidget: (context, url, error) =>
                                  const Icon(Icons.error),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                metadata.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Colors.cyan,
                                  fontSize: titleFont,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                '${metadata.artist}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Colors.grey,
                                  fontSize: artistFont,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),

                    const Divider(color: Colors.grey),

                    /// GENRE
                    _infoRow("Genre:", metadata.genre ?? "Unknown"),

                    /// DURATION
                    _infoRow(
                      "Duration:",
                      metadata.duration != null
                          ? "${metadata.duration?.inMinutes} min ${metadata.duration?.inSeconds.remainder(60)} sec"
                          : "None",
                    ),

                    /// LYRICS
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            "Lyrics:",
                            style: TextStyle(
                              fontSize: 18,
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: ReadMoreText(
                              metadata.album ?? "No lyrics available",
                              style: const TextStyle(color: Colors.cyanAccent),
                              textAlign: TextAlign.justify,
                              trimLines: 2,
                              colorClickableText: Colors.pink,
                              trimMode: TrimMode.Line,
                              trimCollapsedText: ' Show more',
                              trimExpandedText: ' Show less',
                              moreStyle: const TextStyle(
                                color: Colors.red,
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    /// CANCEL BUTTON
                    InkWell(
                      onTap: () => Navigator.pop(context),
                      child: Row(
                        children: const [
                          Icon(Icons.close, color: Colors.white),
                          SizedBox(width: 6),
                          Text(
                            "Cancel",
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  /// Extracted helper for cleaner info rows
  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 18,
              fontFamily: 'Inter',
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                color: Colors.cyanAccent,
                fontFamily: 'Inter',
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  static int musiccount = 0;

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;
    final isMobile = screenWidth < 600;

    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: SingleChildScrollView(
          // ✅ scrollable body
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // 🔹 Top Bar
              Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: screenWidth * 0.04,
                  vertical: screenHeight * 0.02,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(
                        Icons.keyboard_arrow_down,
                        color: Colors.white,
                      ),
                      iconSize: isMobile ? 28 : 34,
                    ),
                    const Text(
                      "Now Playing",
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.more_vert, color: Colors.white),
                      iconSize: isMobile ? 24 : 30,
                      onPressed: () {
                        showSlidingBox(
                          context: context,
                          box: SlidingBox(
                            color: Colors.grey.shade900,
                            maxHeight: 500,
                            collapsed: true,
                            backdrop: const Backdrop(),
                            body: imageProfile(),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),

              // 🔹 Album Artwork
              StreamBuilder<SequenceState?>(
                stream: player.sequenceStateStream,
                builder: (context, snapshot) {
                  final state = snapshot.data;
                  if (state?.sequence.isEmpty ?? true) {
                    return const SizedBox();
                  }
                  final metadata = state!.currentSource!.tag as MediaItem;

                  return Column(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(15),
                        child: SizedBox(
                          height: isMobile ? 280 : 400,
                          width: isMobile ? 280 : 400,
                          child: Image.network(
                            metadata.artUri.toString(),
                            fit: BoxFit.cover,
                            loadingBuilder: (context, child, loadingProgress) {
                              if (loadingProgress == null) return child;
                              return const Center(
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                ),
                              );
                            },
                            errorBuilder: (context, error, stackTrace) {
                              return const Center(
                                child: Icon(
                                  Icons.music_note,
                                  color: Colors.white,
                                  size: 50,
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        metadata.title,
                        textAlign: TextAlign.center,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: isMobile ? 20 : 26,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        metadata.artist ?? "Unknown Artist",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: isMobile ? 14 : 18,
                        ),
                      ),
                    ],
                  );
                },
              ),

              const SizedBox(height: 20),
              // 🔹 Slider + Duration
              StreamBuilder<PositionData>(
                stream: _positionDataStream,
                builder: (context, snapshot) {
                  final positionData = snapshot.data;
                  return Container(
                    color: Colors.transparent,
                    child: Column(
                      children: [
                        SliderTheme(
                          data: SliderTheme.of(context).copyWith(
                            thumbColor: const Color.fromARGB(255, 79, 243, 33),
                            overlayColor: const Color.fromARGB(
                              255,
                              79,
                              243,
                              33,
                            ),
                            activeTrackColor: const Color.fromARGB(
                              255,
                              79,
                              243,
                              33,
                            ),
                            inactiveTrackColor: Colors.white,
                          ),

                          child: Slider(
                            min: 0.0,
                            max:
                                positionData?.duration.inSeconds.toDouble() ??
                                Duration.zero.inSeconds.toDouble(),
                            divisions: 1000,
                            label: positionData?.position.inSeconds
                                .toString()
                                .padLeft(2, '0'),
                            value:
                                (positionData?.position.inSeconds.toDouble()) ==
                                    null
                                ? Duration.zero.inSeconds.toDouble()
                                : (min(
                                    (positionData!.position.inSeconds
                                        .toDouble()),
                                    (positionData.duration.inSeconds
                                        .toDouble()),
                                  )),
                            onChanged: (double newPosition) {
                              positionData!.duration.inSeconds
                                      .toString()
                                      .isNotEmpty
                                  ? player.seek(
                                      Duration(seconds: newPosition.toInt()),
                                    )
                                  : player.seek(const Duration(seconds: 0));
                            },
                            semanticFormatterCallback: (double value) {
                              return '${positionData?.position.inSeconds.toString().padLeft(2, '0')} / ${positionData?.bufferedPosition ?? Duration.zero}';
                            },
                          ),
                        ),
                        // start time, end time
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(left: 25),
                              child: positionData?.position.inSeconds != null
                                  ? Text(
                                      '${positionData?.position.inMinutes.toString().padLeft(2, '0')}.${positionData?.position.inSeconds.remainder(60).toString().padLeft(2, '0')}',
                                      style: const TextStyle(
                                        color: Colors.white,
                                      ),
                                    )
                                  : Text(
                                      '${Duration.zero.inMinutes.toString().padLeft(2, '0')}.${Duration.zero.inSeconds.toString().padLeft(2, '0')}',
                                      style: const TextStyle(
                                        color: Colors.white,
                                      ),
                                    ),
                            ),
                            IconButton(
                              icon: const Icon(
                                Icons.volume_up,
                                color: Colors.white,
                                size: 20,
                              ),
                              onPressed: () {
                                setState(() {
                                  showSliderDialog(
                                    context: context,
                                    title: "Adjust volume",
                                    divisions: 10,
                                    min: 0.0,
                                    max: 1.0,
                                    value: player.volume,
                                    stream: player.volumeStream,
                                    onChanged: player.setVolume,
                                  );
                                });
                              },
                            ),
                            StreamBuilder<LoopMode>(
                              stream: player.loopModeStream,
                              builder: (context, snapshot) {
                                final loopMode = snapshot.data ?? LoopMode.off;

                                const icons = [
                                  Icon(Icons.repeat, color: Colors.orange),
                                  Icon(Icons.repeat, color: Colors.white),
                                  Icon(Icons.repeat_one, color: Colors.orange),
                                ];
                                const cycleModes = [
                                  LoopMode.off,
                                  LoopMode.all,
                                  LoopMode.one,
                                ];
                                final index = cycleModes.indexOf(loopMode);
                                return IconButton(
                                  icon: icons[index],
                                  onPressed: () async {
                                    sp = await SharedPreferences.getInstance();
                                    player.setLoopMode(
                                      cycleModes[(cycleModes.indexOf(loopMode) +
                                              1) %
                                          cycleModes.length],
                                    );
                                    sp.setInt('loop', index);
                                    if (index == 0) {
                                      Fluttertoast.showToast(
                                        msg: 'Loopmode all',
                                      );
                                    } else if (index == 1)
                                      Fluttertoast.showToast(
                                        msg: 'Loopmode one',
                                      );
                                    else
                                      Fluttertoast.showToast(
                                        msg: 'Loopmode off',
                                      );
                                  },
                                );
                              },
                            ),
                            StreamBuilder<bool>(
                              stream: player.shuffleModeEnabledStream,
                              builder: (context, snapshot) {
                                final shuffleModeEnabled =
                                    snapshot.data ?? false;
                                return IconButton(
                                  icon: shuffleModeEnabled
                                      ? const Icon(
                                          Icons.shuffle,
                                          color: Colors.orange,
                                        )
                                      : const Icon(
                                          Icons.shuffle,
                                          color: Colors.white,
                                        ),
                                  onPressed: () async {
                                    sp = await SharedPreferences.getInstance();
                                    final enable = !shuffleModeEnabled;
                                    sp.setBool('suffle', enable);
                                    if (enable) {
                                      await player.shuffle();
                                    }

                                    await player.setShuffleModeEnabled(enable);
                                    Fluttertoast.showToast(
                                      msg: 'Shuffle mode ' + enable.toString(),
                                    );
                                  },
                                );
                              },
                            ),
                            StreamBuilder<double>(
                              stream: player.speedStream,
                              builder: (context, snapshot) => IconButton(
                                icon: Text(
                                  "${snapshot.data?.toStringAsFixed(1)}x",
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                                onPressed: () {
                                  showSliderDialog(
                                    context: context,
                                    title: "Adjust speed",
                                    divisions: 10,
                                    min: 0.5,
                                    max: 1.5,
                                    value: player.speed,
                                    stream: player.speedStream,
                                    onChanged: player.setSpeed,
                                  );
                                },
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.only(right: 25),
                              child: positionData?.duration.inSeconds != null
                                  ? Text(
                                      '${positionData?.duration.inMinutes.toString().padLeft(2, '0')}.${positionData?.duration.inSeconds.remainder(60).toString().padLeft(2, '0')}',
                                      style: const TextStyle(
                                        color: Colors.white,
                                      ),
                                    )
                                  : Text(
                                      '${Duration.zero.inMinutes.toString().padLeft(2, '0')}.${Duration.zero.inSeconds.toString().padLeft(2, '0')}',
                                      style: const TextStyle(
                                        color: Colors.white,
                                      ),
                                    ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),

              const SizedBox(height: 20),

              // 🔹 Controls
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  StreamBuilder<SequenceState?>(
                    stream: player.sequenceStateStream,
                    builder: (context, snapshot) {
                      return IconButton(
                        iconSize: 32,
                        splashRadius: 28,
                        color: Colors.white,
                        icon: player.hasPrevious
                            ? Visibility(
                                visible: player.hasPrevious,
                                child: const Icon(Icons.skip_previous_rounded),
                              )
                            : Visibility(
                                visible: player.hasPrevious,
                                child: const Icon(Icons.skip_previous_rounded),
                              ),
                        onPressed: () {
                          player.hasPrevious ? player.seekToPrevious() : null;
                        },
                      );
                    },
                  ),
                  const SizedBox(width: 24),
                  StreamBuilder<PlayerState>(
                    stream: player.playerStateStream,
                    builder: (context, snapshot) {
                      final playerState = snapshot.data;
                      final processingState = playerState?.processingState;
                      final playing = playerState?.playing;
                      WidgetsBinding.instance.addPostFrameCallback((_) async {
                        globalclass.controller.add(true);
                      });
                      if (processingState == ProcessingState.loading ||
                          processingState == ProcessingState.buffering) {
                        return Container(
                          width: 64,
                          height: 64,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: Color(0xFF1DB954),
                          ),
                          child: const Padding(
                            padding: EdgeInsets.all(16.0),
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 3,
                            ),
                          ),
                        );
                      } else if (playing != true) {
                        return InkWell(
                          onTap: () {
                            player.play();
                          },
                          borderRadius: BorderRadius.circular(50),
                          child: Container(
                            width: 64,
                            height: 64,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: Color(0xFF1DB954),
                            ),
                            child: const Icon(
                              Icons.play_arrow_rounded,
                              size: 40,
                              color: Colors.white,
                            ),
                          ),
                        );
                      } else if (processingState != ProcessingState.completed) {
                        return InkWell(
                          onTap: () {
                            player.pause();
                          },
                          borderRadius: BorderRadius.circular(50),
                          child: Container(
                            width: 64,
                            height: 64,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: Color(0xFF1DB954),
                            ),
                            child: const Icon(
                              Icons.pause_rounded,
                              size: 40,
                              color: Colors.white,
                            ),
                          ),
                        );
                      } else {
                        return InkWell(
                          onTap: () {
                            player.seek(
                              Duration.zero,
                              index: player.effectiveIndices!.first,
                            );
                          },
                          borderRadius: BorderRadius.circular(50),
                          child: Container(
                            width: 64,
                            height: 64,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: Color(0xFF1DB954),
                            ),
                            child: const Icon(
                              Icons.replay,
                              size: 36,
                              color: Colors.white,
                            ),
                          ),
                        );
                      }
                    },
                  ),
                  const SizedBox(width: 24),
                  StreamBuilder<SequenceState?>(
                    stream: player.sequenceStateStream,
                    builder: (context, snapshot) {
                      return IconButton(
                        iconSize: 32,
                        color: Colors.white,
                        icon: player.hasNext
                            ? Visibility(
                                visible: player.hasNext,
                                child: const Icon(Icons.skip_next_rounded),
                              )
                            : Visibility(
                                visible: player.hasNext,
                                child: const Icon(Icons.skip_next_rounded),
                              ),
                        onPressed: () {
                          player.hasNext ? player.seekToNext() : null;
                        },
                      );
                    },
                  ),
                ],
              ),
              const SizedBox(height: 20),
              // 🔹 Playlist
              Container(
                padding: const EdgeInsets.only(top: 12),
                decoration: BoxDecoration(
                  color: Colors.grey.shade900,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(20),
                  ),
                ),
                child: StreamBuilder<SequenceState?>(
                  stream: player.sequenceStateStream,
                  builder: (context, snapshot) {
                    final state = snapshot.data;
                    final sequence = state?.sequence ?? [];
                    globalclass.controller.add(true);
                    return ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: sequence.length,
                      itemBuilder: (context, index) {
                        final tag = sequence[index].tag as MediaItem;
                        return ListTile(
                          leading: CircleAvatar(
                            backgroundImage: NetworkImage(
                              tag.artUri.toString(),
                            ),
                          ),
                          title: Text(
                            tag.title,
                            style: const TextStyle(color: Colors.white),
                          ),
                          subtitle: Text(
                            tag.artist ?? "",
                            style: const TextStyle(color: Colors.white54),
                          ),
                          trailing: index == state?.currentIndex
                              ? const Text(
                                  "Playing",
                                  style: TextStyle(color: Colors.greenAccent),
                                )
                              : null,
                          onTap: () {
                            setState(() {
                              HomePageState.songclass = widget.listsong[index];
                              globalclass.controller.add(true);
                            });
                            player.seek(Duration.zero, index: index);
                          },
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
