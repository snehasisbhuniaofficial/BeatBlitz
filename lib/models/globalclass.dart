library MUSIC_STREAMING_APP.globalclass;

import 'dart:async';
import 'package:music_streaming_app/models/song.dart';

List<Song> songs = [];
List<Song> search = [];
List<Song> hindi = [];
List<Song> bengali = [];
List<Song> artist = [];
bool isPlayer = false;

StreamController<bool> controller = StreamController.broadcast();