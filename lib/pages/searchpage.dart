import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:get/get.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:music_streaming_app/main.dart';
import 'package:music_streaming_app/models/globalclass.dart' as globalclass;
import 'package:music_streaming_app/models/song.dart';
import 'package:music_streaming_app/pages/homepage.dart';
import 'package:music_streaming_app/pages/playingscreen.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:string_similarity/string_similarity.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SearchPage extends StatefulWidget {
  const SearchPage({super.key});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  List<Song> trackUrls = [];
  late stt.SpeechToText _speech;
  bool _isListening = false;
  String _query = "";
  final TextEditingController _controller = TextEditingController();

  List<String> _searchHistory = [];

  @override
  void initState() {
    super.initState();
    _speech = stt.SpeechToText();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _searchHistory = prefs.getStringList("searchHistory") ?? [];
    });
  }

  Future<void> _saveHistory() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList("searchHistory", _searchHistory);
  }

  void _addToHistory(String query) {
    if (query.isEmpty) return;
    setState(() {
      _searchHistory.remove(query);
      _searchHistory.insert(0, query);
      if (_searchHistory.length > 10) {
        _searchHistory = _searchHistory.sublist(0, 10);
      }
    });
    _saveHistory();
  }

  List<AudioSource> buildPlaylist(song) {
    setState(() {
      trackUrls = song;
    });

    List<AudioSource> playlist = [];
    playlist.clear();

    for (int i = 0; i < trackUrls.length; i++) {
      try {
        playlist.add(
          AudioSource.uri(
            Uri.parse(trackUrls[i].filepath),
            tag: MediaItem(
              id: trackUrls[i].id,
              title: trackUrls[i].title,
              artist: trackUrls[i].singer,
              genre: trackUrls[i].genre,
              album: trackUrls[i].lyrics,
              displayDescription: trackUrls[i].filepath,
              duration: Duration(minutes: int.parse(trackUrls[i].duration)),
              artUri: Uri.parse(trackUrls[i].image),
            ),
          ),
        );
      } catch (e) {
        Fluttertoast.showToast(msg: e.toString());
      }
    }
    setState(() {});
    return playlist;
  }

  void _filterItems(String query) {
    globalclass.search.clear();
    query = query.toLowerCase();

    if (query.isEmpty) {
      setState(() => globalclass.search.clear());
      return;
    }

    setState(() {
      globalclass.search = globalclass.songs.where((item) {
        final titleScore = query.similarityTo(item.title.toLowerCase());
        final singerScore = query.similarityTo(item.singer.toLowerCase());
        final genreScore = query.similarityTo(item.genre.toLowerCase());
        final lyricsScore = query.similarityTo(item.lyrics.toLowerCase());

        return titleScore > 0.4 ||
            singerScore > 0.4 ||
            genreScore > 0.4 ||
            lyricsScore > 0.4;
      }).toList();
    });
  }

  String _formatDuration(int totalSeconds) {
    final minutes = totalSeconds ~/ 60;
    final seconds = totalSeconds % 60;
    return "${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}";
  }

  Future<void> _startListening() async {
    bool available = await _speech.initialize(
      onStatus: (status) {
        if (status == "done") {
          _stopListening();
        }
      },
      onError: (error) {
        Fluttertoast.showToast(msg: "Speech error: ${error.errorMsg}");
        _stopListening();
      },
    );

    if (available) {
      setState(() => _isListening = true);
      _speech.listen(
        localeId: "en_US",
        listenFor: const Duration(seconds: 10),
        pauseFor: const Duration(seconds: 3),
        partialResults: false,
        onResult: (val) {
          setState(() {
            _query = val.recognizedWords;
            _controller.text = _query;
            _filterItems(_query);
          });

          _addToHistory(_query);
          _stopListening();
        },
      );
    } else {
      Fluttertoast.showToast(msg: "Voice recognition not available");
    }
  }

  void _stopListening() {
    _speech.stop();
    setState(() => _isListening = false);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        FocusScope.of(context).unfocus();
      },
      child: Scaffold(
        backgroundColor: const Color(0xFF121212),
        appBar: AppBar(
          backgroundColor: const Color(0xFF121212),
          elevation: 0,
          title: const Text(
            "Search",
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
          centerTitle: false,
        ),
        body: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            children: [
              TextField(
                controller: _controller,
                style: const TextStyle(color: Colors.white),
                cursorColor: const Color(0xFF1DB954),
                onChanged: _filterItems,
                onSubmitted: (value) {
                  if (value.trim().isNotEmpty) {
                    _addToHistory(value.trim());
                    _filterItems(value.trim());
                  }
                },
                decoration: InputDecoration(
                  hintText: "What do you want to listen to?",
                  hintStyle: const TextStyle(color: Colors.grey),
                  prefixIcon: const Icon(Icons.search, color: Colors.white70),
                  suffixIcon: _controller.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear, color: Colors.white70),
                          onPressed: () {
                            setState(() {
                              _controller.clear();
                              _query = "";
                              globalclass.search.clear();
                              _stopListening();
                            });
                          },
                        )
                      : GestureDetector(
                          onTap: () {
                            if (_isListening) {
                              _stopListening();
                            } else {
                              _startListening();
                            }
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 300),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: _isListening
                                  ? Colors.green
                                  : Colors.transparent,
                              boxShadow: _isListening
                                  ? [
                                      BoxShadow(
                                        color: Colors.green.withOpacity(0.6),
                                        blurRadius: 12,
                                        spreadRadius: 4,
                                      ),
                                    ]
                                  : [],
                            ),
                            padding: const EdgeInsets.all(6),
                            child: Icon(
                              _isListening ? Icons.mic : Icons.mic_none,
                              color: _isListening
                                  ? Colors.white
                                  : Colors.white70,
                            ),
                          ),
                        ),

                  filled: true,
                  fillColor: const Color(0xFF1E1E1E),
                  contentPadding: const EdgeInsets.symmetric(
                    vertical: 14,
                    horizontal: 16,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(30),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Expanded(
                child: _controller.text.isEmpty
                    ? (_searchHistory.isNotEmpty
                          ? Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    const Text(
                                      "Recent Searches",
                                      style: TextStyle(
                                        color: Colors.white70,
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    TextButton(
                                      onPressed: () {
                                        setState(() {
                                          _searchHistory.clear();
                                        });
                                        _saveHistory();
                                      },
                                      child: const Text(
                                        "Clear All",
                                        style: TextStyle(
                                          color: Colors.redAccent,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Expanded(
                                  child: ListView.builder(
                                    itemCount: _searchHistory.length,
                                    itemBuilder: (context, index) {
                                      final historyItem = _searchHistory[index];
                                      return ListTile(
                                        leading: const Icon(
                                          Icons.history,
                                          color: Colors.white70,
                                        ),
                                        title: Text(
                                          historyItem,
                                          style: const TextStyle(
                                            color: Colors.white,
                                          ),
                                        ),
                                        trailing: IconButton(
                                          icon: const Icon(
                                            Icons.close,
                                            color: Colors.white54,
                                          ),
                                          onPressed: () {
                                            setState(() {
                                              _searchHistory.removeAt(index);
                                            });
                                            _saveHistory();
                                          },
                                        ),
                                        onTap: () {
                                          setState(() {
                                            _controller.text = historyItem;
                                            _query = historyItem;
                                            _filterItems(historyItem);
                                          });
                                        },
                                      );
                                    },
                                  ),
                                ),
                              ],
                            )
                          : Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.music_note,
                                    color: Colors.grey.shade600,
                                    size: 60,
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    "Browse your favorite songs 🎶",
                                    style: TextStyle(
                                      color: Colors.grey.shade400,
                                      fontSize: 16,
                                    ),
                                  ),
                                ],
                              ),
                            ))
                    : globalclass.search.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.music_note,
                              color: Colors.grey.shade600,
                              size: 60,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              "No results for '$_query'",
                              style: TextStyle(
                                color: Colors.grey.shade400,
                                fontSize: 16,
                              ),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        itemCount: globalclass.search.length,
                        itemBuilder: (context, index) {
                          final song = globalclass.search[index];
                          return ListTile(
                            leading: CircleAvatar(
                              backgroundImage: NetworkImage(song.image),
                            ),
                            title: Text(
                              song.title,
                              style: const TextStyle(color: Colors.white),
                            ),
                            subtitle: Text(
                              song.singer,
                              style: const TextStyle(color: Colors.grey),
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
                                HomePageState
                                    .playlist = ConcatenatingAudioSource(
                                  children: buildPlaylist(globalclass.search),
                                );
                                HomePageState.songclass =
                                    globalclass.search[index];
                                HomePageState.listsong = globalclass.search;
                                HomePageState.id =
                                    int.tryParse(HomePageState.songclass.id) ??
                                    0;
                                HomePageState.musicindex = index;
                                player.setAudioSource(
                                  HomePageState.playlist,
                                  initialIndex: index,
                                  initialPosition: Duration.zero,
                                );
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