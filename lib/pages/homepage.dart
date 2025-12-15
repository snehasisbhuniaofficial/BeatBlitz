import 'package:circular_profile_avatar/circular_profile_avatar.dart';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:get/get.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:loading_animation_widget/loading_animation_widget.dart';
import 'package:music_streaming_app/main.dart';
import 'package:music_streaming_app/models/song.dart';
import 'package:music_streaming_app/pages/artist.dart';
import 'package:music_streaming_app/pages/playingscreen.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:music_streaming_app/models/globalclass.dart' as globalclass;

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => HomePageState();
}

class HomePageState extends State<HomePage> with WidgetsBindingObserver {
  final supabase = Supabase.instance.client;

  bool isLoading = true;
  bool hasFetched = false;

  static int musicindex = 0;
  static int id = 0;

  // ignore: deprecated_member_use
  static late ConcatenatingAudioSource playlist;

  List<Song> trackUrls = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    fetchSongsOnce();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      debugPrint("App moved to background");
    } else if (state == AppLifecycleState.resumed) {
      debugPrint("App resumed");
    }
  }

  Future<void> fetchSongsOnce() async {
    if (hasFetched) return;
    await _fetchSongs();
  }

  Future<void> _fetchSongs() async {
    setState(() => isLoading = true);

    try {
      final response = await supabase
          .from('Songs')
          .select()
          .order('created_at', ascending: false);

      globalclass.songs.clear();

      for (var item in response) {
        globalclass.songs.add(
          Song(
            id: item['id'].toString(),
            title: item['title'].toString(),
            singer: item['singer'].toString(),
            genre: item['genre'].toString(),
            filepath: item['filepath'].toString(),
            duration: item['duration'].toString(),
            image: item['image'].toString(),
            lyrics: item['lyrics'].toString(),
          ),
        );
      }

      _filterItems();
    } catch (e, st) {
      debugPrint("❌ Error fetching songs: $e\n$st");
      Fluttertoast.showToast(msg: "Failed to fetch songs");
    } finally {
      setState(() {
        isLoading = false;
        hasFetched = true;
      });
    }
  }

  void _filterItems() {
    globalclass.bengali = globalclass.songs
        .where((item) => item.genre.toLowerCase().contains('bengali'))
        .toList();
    globalclass.hindi = globalclass.songs
        .where((item) => item.genre.toLowerCase().contains('hindi'))
        .toList();
  }

  List<AudioSource> buildPlaylist(List<Song> songs) {
    trackUrls = songs;
    List<AudioSource> playlist = [];

    for (final track in trackUrls) {
      try {
        playlist.add(
          AudioSource.uri(
            Uri.parse(track.filepath),
            tag: MediaItem(
              id: track.id,
              album: track.lyrics,
              title: track.title,
              artist: track.singer,
              genre: track.genre,
              displayDescription: track.filepath,
              duration: Duration(seconds: int.tryParse(track.duration) ?? 0),
              artUri: Uri.tryParse(track.image),
            ),
          ),
        );
      } catch (e) {
        Fluttertoast.showToast(msg: "Invalid song: ${track.title}");
      }
    }
    return playlist;
  }

  static List<Song> listsong = [];

  static Song songclass = Song(
    id: 'id',
    title: 'title',
    singer: 'singer',
    genre: 'genre',
    duration: '0',
    filepath: 'filepath',
    image: 'image',
    lyrics: 'lyrics',
  );

  List singerUri = [
    'https://vjqrhwqrnzypbmnmwjbi.supabase.co/storage/v1/object/public/artists/Arijit-Singh.jpg',
    'https://vjqrhwqrnzypbmnmwjbi.supabase.co/storage/v1/object/public/artists/Shreya-Ghoshal.jpg',
    'https://vjqrhwqrnzypbmnmwjbi.supabase.co/storage/v1/object/public/artists/king.jpg',
    'https://vjqrhwqrnzypbmnmwjbi.supabase.co/storage/v1/object/public/artists/kk.jpg',
  ];

  List singerName = ['Arijit Singh', 'Shreya Ghoshal', 'King', 'KK'];

  String _formatDuration(int totalSeconds) {
    final minutes = totalSeconds ~/ 60;
    final seconds = totalSeconds % 60;
    return "${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}";
  }

  Widget _buildHorizontalList(String title, List<Song> songs) {
    if (songs.isEmpty) return const SizedBox();

    final screenWidth = MediaQuery.of(context).size.width;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 16),
        Text(
          title,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: screenWidth * 0.45,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            shrinkWrap: false,
            itemCount: songs.length,
            itemBuilder: (context, index) {
              final song = songs[index];
              final cardWidth = screenWidth * 0.32;
              return InkWell(
                onTap: () {
                  PlayingScreenState.beforeid = 0;
                  setState(() {
                    // ignore: deprecated_member_use
                    playlist = ConcatenatingAudioSource(
                      children: buildPlaylist(songs),
                    );
                    songclass = songs[index];
                    listsong = songs;
                    id = int.tryParse(songclass.id) ?? 0;
                    musicindex = index;
                    player.setAudioSource(
                      playlist,
                      initialIndex: index,
                      initialPosition: Duration.zero,
                    );
                    Get.to(
                      () => PlayingScreen(
                        HomePageState.playlist,
                        index,
                        id,
                        HomePageState.listsong,
                      ),
                      transition: Transition.downToUp,
                    );
                  });
                },
                child: Container(
                  width: cardWidth,
                  margin: const EdgeInsets.only(right: 12),
                  child: Column(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.network(
                          song.image,
                          width: cardWidth,
                          height: cardWidth,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const Icon(
                            Icons.music_note,
                            size: 40,
                            color: Colors.grey,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        song.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14,
                          color: Colors.white,
                        ),
                      ),
                      Text(
                        song.singer,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.white70,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      body: SafeArea(
        child: RefreshIndicator(
          color: const Color(0xFF1DB954),
          onRefresh: _fetchSongs,
          child: isLoading
              ? Center(
                  child: LoadingAnimationWidget.staggeredDotsWave(
                    color: Colors.green,
                    size: 70,
                  ),
                )
              : globalclass.songs.isEmpty
              ? const Center(
                  child: Text(
                    "No songs found",
                    style: TextStyle(color: Colors.white),
                  ),
                )
              : SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Padding(
                            padding: EdgeInsets.only(
                              top: 3,
                              bottom: 10,
                              left: 5,
                            ),
                            child: Text(
                              'Recommended Artists Stations',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                fontFamily: "Inter",
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(
                        height: 130,
                        child: ListView.builder(
                          scrollDirection: Axis.horizontal,
                          itemCount: singerUri.length,
                          itemBuilder: (context, index) {
                            return Column(
                              children: [
                                Container(
                                  decoration: const BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: Colors.red,
                                  ),
                                  margin: const EdgeInsets.only(
                                    right: 10,
                                    top: 0,
                                    bottom: 5,
                                  ),
                                  child: CircularProfileAvatar(
                                    singerUri[index],
                                    borderWidth: 5,
                                    backgroundColor: Colors.transparent,
                                    imageFit: BoxFit.cover,
                                    showInitialTextAbovePicture: true,
                                    elevation: 5.0,
                                    progressIndicatorBuilder:
                                        (context, url, progress) =>
                                            const Center(
                                              child:
                                                  CircularProgressIndicator(),
                                            ),
                                    cacheImage: true,
                                    errorWidget: (context, url, error) =>
                                        const Icon(Icons.error),
                                    onTap: () {
                                      Get.to(
                                        () => Artist(
                                          singerName[index],
                                          singerUri[index],
                                        ),
                                        transition:
                                            Transition.rightToLeftWithFade,
                                      );
                                    },
                                  ),
                                ),
                                Text(
                                  singerName[index],
                                  style: TextStyle(color: Colors.white),
                                ),
                              ],
                            );
                          },
                        ),
                      ),
                      SizedBox(height: 10),
                      _buildHorizontalList(
                        "🎶 Bengali Songs",
                        globalclass.bengali,
                      ),
                      _buildHorizontalList("🎵 Hindi Songs", globalclass.hindi),

                      const SizedBox(height: 20),
                      const Text(
                        "All Songs",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 10),
                      ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: globalclass.songs.length,
                        separatorBuilder: (context, index) =>
                            const Divider(color: Colors.white24),
                        itemBuilder: (context, index) {
                          final song = globalclass.songs[index];
                          return ListTile(
                            leading: ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.network(
                                song.image,
                                width: 50,
                                height: 50,
                                fit: BoxFit.cover,
                              ),
                            ),
                            title: Text(
                              song.title,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            subtitle: Text(
                              song.singer,
                              style: const TextStyle(color: Colors.white70),
                            ),
                            trailing: Text(
                              song.duration.isNotEmpty
                                  ? _formatDuration(
                                      int.tryParse(song.duration) ?? 0,
                                    )
                                  : "--",
                              style: const TextStyle(
                                fontSize: 12,
                                color: Colors.white70,
                              ),
                            ),
                            onTap: () {
                              PlayingScreenState.beforeid = 0;
                              setState(() {
                                // ignore: deprecated_member_use
                                playlist = ConcatenatingAudioSource(
                                  children: buildPlaylist(globalclass.songs),
                                );
                                songclass = globalclass.songs[index];
                                listsong = globalclass.songs;
                                id = int.tryParse(songclass.id) ?? 0;
                                musicindex = index;
                                player.setAudioSource(
                                  playlist,
                                  initialIndex: index,
                                  initialPosition: Duration.zero,
                                );
                                Get.to(
                                  () => PlayingScreen(
                                    HomePageState.playlist,
                                    index,
                                    id,
                                    HomePageState.listsong,
                                  ),
                                  transition: Transition.downToUp,
                                );
                              });
                            },
                          );
                        },
                      ),
                    ],
                  ),
                ),
        ),
      ),
    );
  }
}
