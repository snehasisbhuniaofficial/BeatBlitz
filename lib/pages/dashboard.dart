import 'package:cached_network_image/cached_network_image.dart';
import 'package:get/get.dart';
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:music_streaming_app/main.dart';
import 'package:music_streaming_app/models/globalclass.dart' as globalclass;
import 'package:music_streaming_app/models/user.dart';
import 'package:music_streaming_app/pages/homepage.dart';
import 'package:music_streaming_app/pages/playingscreen.dart';
import 'package:music_streaming_app/pages/searchpage.dart';
import 'package:music_streaming_app/pages/profilepage.dart';

// ignore: must_be_immutable
class DashboardPage extends StatefulWidget {
  Users user;
  late Stream<bool> controller;
  DashboardPage(this.user, this.controller, {super.key});

  @override
  State<DashboardPage> createState() =>
      DashboardPageState(user, this.controller);
}

class DashboardPageState extends State<DashboardPage> {
  Users user;
  late Stream<bool> controller;
  DashboardPageState(this.user, this.controller);
  DashboardController bottomController = Get.put(DashboardController());

  List<Widget> pages = [];
  bool isplayervisible = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // do something
      controller.listen((event) {
        refresh(event);
      });
    });
    pages = [const HomePage(), const SearchPage(), ProfilePage(user)];
  }

  static int id = -1;

  refresh(bool a) {
    setState(() {
      isplayervisible = a;
      id = HomePageState.id;
    });
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;

    final isMobile = screenWidth < 600;
    final isTablet = screenWidth >= 600 && screenWidth < 1024;

    final double fontSize = isMobile ? 10 : (isTablet ? 12 : 14);
    final double iconSize = isMobile ? 20 : (isTablet ? 26 : 30);

    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      body: SafeArea(
        top: true,
        bottom: false,
        child: Obx(
          () => IndexedStack(
            index: bottomController.currentIndex.value,
            children: pages,
          ),
        ),
      ),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Visibility(
            visible: isplayervisible,
            child: Container(
              margin: const EdgeInsets.only(bottom: 1),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  StreamBuilder<SequenceState?>(
                    stream: player.sequenceStateStream,
                    builder: (context, snapshot) {
                      final state = snapshot.data;
                      final sequence = state?.sequence ?? [];

                      int index = state?.currentIndex != null
                          ? int.parse('${state?.currentIndex}')
                          : -1;

                      if (index == -1) {
                        WidgetsBinding.instance.addPostFrameCallback((_) {
                          setState(() {
                            isplayervisible = false;
                          });
                        });
                      }
                      return Container(
                        key: ValueKey(state?.currentIndex),
                        height: 70,
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment(0.00, -1.00),
                            end: Alignment(0, 1),
                            colors: [
                              Color(0xFF065574),
                              Color(0xFF074D67),
                              Color(0xFF0A3E53),
                              Color(0xFF0E242F),
                              Color(0xFF111619),
                            ],
                          ),
                        ),
                        width: MediaQuery.of(context).size.width,
                        child: ListTile(
                          onTap: () {
                            Future.delayed(Duration.zero, () {
                              Get.to(
                                () => PlayingScreen(
                                  HomePageState.playlist,
                                  HomePageState.musicindex,
                                  id,
                                  HomePageState.listsong,
                                ),
                                transition: Transition.downToUp,
                              );
                            });
                          },
                          leading: CircleAvatar(
                            radius: 30,
                            child: CachedNetworkImage(
                              imageUrl:
                                  (sequence.isNotEmpty &&
                                      state?.currentIndex != null)
                                  ? '${sequence[state!.currentIndex!].tag.artUri}'
                                  : HomePageState.listsong[0].image,
                              placeholder: (context, url) => const Center(
                                child: CircularProgressIndicator(),
                              ),
                              errorWidget: (context, url, error) =>
                                  const Icon(Icons.error),
                              imageBuilder: (context, imageProvider) {
                                return Container(
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    image: DecorationImage(
                                      image: imageProvider,
                                      fit: BoxFit.fill,
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),

                          title: SizedBox(
                            width: 50,
                            child: sequence.isNotEmpty
                                ? Text(
                                    sequence[index].tag.title,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      color: Colors.white,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  )
                                : const Text(
                                    'Title',
                                    style: TextStyle(color: Colors.grey),
                                  ),
                          ),
                          subtitle: SizedBox(
                            width: 50,
                            child: Text(
                              sequence.isNotEmpty
                                  ? sequence[index].tag.artist
                                  : 'Artist',
                              style: const TextStyle(
                                color: Colors.grey,
                                fontSize: 12,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                          trailing: SizedBox(
                            width: 170,
                            child: Row(
                              children: [
                                StreamBuilder<SequenceState?>(
                                  stream: player.sequenceStateStream,
                                  builder: (context, snapshot) {
                                    return Flexible(
                                      child: IconButton(
                                        iconSize: 32.0,
                                        color: Colors.white,
                                        icon: player.hasPrevious
                                            ? Visibility(
                                                visible: player.hasPrevious,
                                                child: const Icon(
                                                  Icons.skip_previous_rounded,
                                                ),
                                              )
                                            : Visibility(
                                                visible: player.hasPrevious,
                                                child: const Icon(
                                                  Icons.skip_previous_rounded,
                                                ),
                                              ),
                                        onPressed: () {
                                          player.hasPrevious
                                              ? player.seekToPrevious()
                                              : null;
                                        },
                                      ),
                                    );
                                  },
                                ),
                                StreamBuilder<PlayerState>(
                                  stream: player.playerStateStream,
                                  builder: (context, snapshot) {
                                    final playerState = snapshot.data;
                                    final processingState =
                                        playerState?.processingState;
                                    final playing = playerState?.playing;
                                    if (processingState ==
                                            ProcessingState.loading ||
                                        processingState ==
                                            ProcessingState.buffering) {
                                      return Flexible(
                                        child: Container(
                                          margin: const EdgeInsets.all(8.0),
                                          width: 27.0,
                                          height: 27.0,
                                          child: const Center(
                                            child: CircularProgressIndicator(),
                                          ),
                                        ),
                                      );
                                    } else if (playing != true) {
                                      return Flexible(
                                        child: IconButton(
                                          icon: const Icon(
                                            Icons.play_arrow_rounded,
                                            color: Colors.white,
                                          ),
                                          iconSize: 32,
                                          onPressed: () {
                                            player.play();
                                          },
                                        ),
                                      );
                                    } else if (processingState !=
                                        ProcessingState.completed) {
                                      return Flexible(
                                        child: IconButton(
                                          icon: const Icon(
                                            Icons.pause_rounded,
                                            color: Colors.white,
                                          ),
                                          iconSize: 32.0,
                                          onPressed: player.pause,
                                        ),
                                      );
                                    } else {
                                      return Flexible(
                                        child: IconButton(
                                          icon: const Icon(
                                            Icons.replay_rounded,
                                            color: Colors.white,
                                          ),
                                          iconSize: 32.0,
                                          onPressed: () => player.seek(
                                            Duration.zero,
                                            index:
                                                player.effectiveIndices!.first,
                                          ),
                                        ),
                                      );
                                    }
                                  },
                                ),
                                StreamBuilder<SequenceState?>(
                                  stream: player.sequenceStateStream,
                                  builder: (context, snapshot) {
                                    return Flexible(
                                      child: IconButton(
                                        iconSize: 32,
                                        color: Colors.white,
                                        icon: player.hasNext
                                            ? Visibility(
                                                visible: player.hasNext,
                                                child: const Icon(
                                                  Icons.skip_next_rounded,
                                                ),
                                              )
                                            : Visibility(
                                                visible: player.hasNext,
                                                child: const Icon(
                                                  Icons.skip_next_rounded,
                                                ),
                                              ),
                                        onPressed: () {
                                          player.hasNext
                                              ? player.seekToNext()
                                              : null;
                                        },
                                      ),
                                    );
                                  },
                                ),
                                Flexible(
                                  child: IconButton(
                                    onPressed: () {
                                      player.stop();
                                      setState(() {
                                        globalclass.controller.add(false);
                                      });
                                    },
                                    icon: const Icon(
                                      Icons.close,
                                      size: 32,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
          Container(
            decoration: const BoxDecoration(
              color: Color(0xFF1A1A1A),
              border: Border(top: BorderSide(color: Colors.white24, width: 1)),
            ),
            child: Obx(
              () => BottomNavigationBar(
                backgroundColor: Colors.transparent,
                type: BottomNavigationBarType.fixed,
                elevation: 0,
                currentIndex: bottomController.currentIndex.value,
                selectedItemColor: const Color(0xFF1DB954),
                unselectedItemColor: Colors.white70,
                selectedLabelStyle: TextStyle(
                  fontSize: fontSize,
                  fontWeight: FontWeight.bold,
                ),
                unselectedLabelStyle: TextStyle(fontSize: fontSize),
                iconSize: iconSize,
                onTap: bottomController.changeIndex,
                items: const [
                  BottomNavigationBarItem(
                    icon: Icon(Icons.home),
                    label: "Home",
                  ),
                  BottomNavigationBarItem(
                    icon: Icon(Icons.search),
                    label: "Search",
                  ),
                  BottomNavigationBarItem(
                    icon: Icon(Icons.person),
                    label: "Profile",
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class DashboardController extends GetxController {
  var currentIndex = 0.obs;

  void changeIndex(int index) {
    currentIndex.value = index;
  }
}
