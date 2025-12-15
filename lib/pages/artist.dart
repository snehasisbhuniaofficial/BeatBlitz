import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:just_audio/just_audio.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:music_streaming_app/main.dart';
import 'package:music_streaming_app/models/globalclass.dart' as globalclass;
import 'package:music_streaming_app/models/song.dart';
import 'package:music_streaming_app/pages/playingscreen.dart';
import 'homepage.dart';

class Artist extends StatefulWidget {
  final String name;
  final String image;

  const Artist(this.name, this.image, {super.key});

  @override
  State<Artist> createState() => _ArtistState();
}

class _ArtistState extends State<Artist> {
  Duration totalDuration = Duration.zero;

  @override
  void initState() {
    super.initState();
    _filterSongs(widget.name);
    _buildPlaylist(globalclass.artist);
  }

  void _filterSongs(String name) {
    globalclass.artist = globalclass.songs
        .where((song) => song.singer.toLowerCase().contains(name.toLowerCase()))
        .toList();
  }

  void _buildPlaylist(List<Song> songs) {
    if (songs.isEmpty) return;

    final playlist = songs.map((song) {
      return AudioSource.uri(
        Uri.parse(song.filepath),
        tag: MediaItem(
          id: song.id,
          title: song.title,
          artist: song.singer,
          genre: song.genre,
          album: song.lyrics,
          displayDescription: song.filepath,
          duration: Duration(seconds: int.tryParse(song.duration) ?? 0),
          artUri: Uri.parse(song.image),
        ),
      );
    }).toList();

    final totalSecs = songs.fold<int>(
      0,
      (sum, song) => sum + (int.tryParse(song.duration) ?? 0),
    );

    setState(() {
      HomePageState.playlist = ConcatenatingAudioSource(children: playlist);
      totalDuration = Duration(seconds: totalSecs);
    });
  }

  String _formatDuration(Duration d) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final minutes = twoDigits(d.inMinutes.remainder(60));
    final seconds = twoDigits(d.inSeconds.remainder(60));
    return "${d.inHours > 0 ? '${twoDigits(d.inHours)}:' : ''}$minutes:$seconds";
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        color: const Color(0xFF121212),
        child: CustomScrollView(
          slivers: [
            SliverAppBar(
              floating: true,
              snap: true,
              toolbarHeight: 70,
              centerTitle: true,
              backgroundColor: Colors.cyan,
              leading: IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(
                  Icons.arrow_back_ios_sharp,
                  color: Colors.white,
                ),
              ),
              expandedHeight: 400,
              pinned: true,
              flexibleSpace: FlexibleSpaceBar(
                stretchModes: const [StretchMode.zoomBackground],
                centerTitle: true,
                titlePadding: const EdgeInsets.only(left: 60, bottom: 10),
                title: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Row(
                      children: [
                        Text(
                          widget.name,
                          style: const TextStyle(color: Colors.white),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        Text(
                          'Total Duration: ${_formatDuration(totalDuration)}',
                          style: const TextStyle(
                            fontSize: 10,
                            color: Colors.white70,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                background: CachedNetworkImage(
                  imageUrl: widget.image,
                  fit: BoxFit.cover,
                  placeholder: (context, url) =>
                      const Center(child: CircularProgressIndicator()),
                  errorWidget: (context, url, error) =>
                      const Icon(Icons.error, color: Colors.white),
                ),
              ),
            ),
            globalclass.artist.isNotEmpty
                ? SliverList(
                    delegate: SliverChildBuilderDelegate((context, index) {
                      final song = globalclass.artist[index];
                      return ListTile(
                        textColor: Colors.white,
                        iconColor: Colors.white,
                        onTap: () {
                          setState(() {
                            HomePageState.songclass = globalclass.artist[index];
                            HomePageState.listsong = globalclass.artist;
                            HomePageState.id =
                                int.tryParse(HomePageState.songclass.id) ?? 0;
                            HomePageState.musicindex = index;
                            player.setAudioSource(
                              HomePageState.playlist,
                              initialIndex: index,
                              initialPosition: Duration.zero,
                            );
                            Get.back();
                            Get.to(
                              () => PlayingScreen(
                                HomePageState.playlist,
                                index,
                                HomePageState.id,
                                HomePageState.listsong,
                              ),
                              transition: Transition.downToUp,
                            );
                          });
                        },
                        title: Text(
                          song.title,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Text(
                          song.singer,
                          overflow: TextOverflow.ellipsis,
                        ),
                        leading: ClipOval(
                          child: CachedNetworkImage(
                            imageUrl: song.image,
                            height: 50,
                            width: 50,
                            fit: BoxFit.cover,
                            placeholder: (context, url) => const Center(
                              child: CircularProgressIndicator(),
                            ),
                            errorWidget: (context, url, error) =>
                                const Icon(Icons.error, color: Colors.white),
                          ),
                        ),
                      );
                    }, childCount: globalclass.artist.length),
                  )
                : SliverFillRemaining(
                    child: Center(
                      child: Text(
                        'No Music Found',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 25,
                        ),
                      ),
                    ),
                  ),
          ],
        ),
      ),
    );
  }
}
