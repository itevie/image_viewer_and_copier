import 'dart:io';

import 'package:dawn_ui_flutter/prompts/prompts.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

late SharedPreferences prefs;

void main(List<String> args) async {
  await loadPrefs();
  runApp(MainApp(initialPath: args.isNotEmpty ? args[0] : null));
}

Future<void> loadPrefs() async {
  prefs = await SharedPreferences.getInstance();
}

class MainApp extends StatelessWidget {
  final String? initialPath;

  const MainApp({super.key, this.initialPath});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      theme: ThemeData.light(), // Define the light theme data
      darkTheme: ThemeData.dark(), // Define the dark theme data
      themeMode: ThemeMode.system,
      home: MyHomePage(initialPath: initialPath),
    );
  }
}

class MyHomePage extends StatefulWidget {
  final String? initialPath;

  const MyHomePage({super.key, this.initialPath});

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class LeftIntent extends Intent {
  const LeftIntent();
}

class RightIntent extends Intent {
  const RightIntent();
}

class ShiftLeftIntent extends Intent {
  const ShiftLeftIntent();
}

class ShiftRightIntent extends Intent {
  const ShiftRightIntent();
}

class EnterIntent extends Intent {
  const EnterIntent();
}

class OpenIntent extends Intent {
  const OpenIntent();
}

class _MyHomePageState extends State<MyHomePage> {
  List<FileSystemEntity> files = [];
  int currentIndex = 0;
  bool loaded = false;

  late FocusNode _focusNode;

  @override
  void initState() {
    super.initState();

    _focusNode = FocusNode();
    // Request focus after the first frame
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _focusNode.requestFocus();
    });

    if (widget.initialPath != null) {
      loadPath(widget.initialPath!);
    }
  }

  Future<void> load() async {
    final result = await FilePicker.platform.pickFiles();

    if (result != null) {
      loadPath(result.files.single.path!);
    }
  }

  Future<void> loadPath(String givenPath) async {
    final path = givenPath;
    final file = File(path);
    final directory = file.parent;
    final entities = directory.listSync();
    final images =
        entities.where((x) => x.path.toLowerCase().endsWith(".jpg")).toList()
          ..sort((a, b) {
            final aTime = a.statSync().modified;
            final bTime = b.statSync().modified;
            return aTime.compareTo(bTime);
          });

    setState(() {
      files = images;
      currentIndex = images.indexWhere((x) => x.path == path);
      loaded = true;
    });
  }

  void changeDestinationFolder() async {
    final String? result = await FilePicker.platform.getDirectoryPath();

    if (result == null) return;

    await prefs.setString("destination_folder", result);

    setState(() {});
  }

  void lastImage() {
    setState(() {
      currentIndex = files.length - 1;
    });
  }

  void firstImage() {
    setState(() {
      currentIndex = 0;
    });
  }

  void next() {
    setState(() {
      currentIndex =
          currentIndex == files.length - 1
              ? files.length - 1
              : currentIndex + 1;
    });
  }

  void prev() {
    setState(() {
      currentIndex = currentIndex == 0 ? 0 : currentIndex - 1;
    });
  }

  void copy() async {
    final dest = prefs.getString("destination_folder");
    if (dest == null) {
      await showMessagePrompt(
        context,
        const Text("No Destination Folder"),
        const Text(
          "You need to set a destination folder with the top right button.",
        ),
      );
      return;
    }
    final file = files[currentIndex] as File;
    final destination = "$dest/${file.uri.pathSegments.last}";
    await file.copy(destination);
    // ignore: use_build_context_synchronously
    showCornerToast(context, "Copied");
  }

  @override
  Widget build(BuildContext context) {
    return FocusScope(
      autofocus: true,
      child: Focus(
        focusNode: _focusNode,
        onKeyEvent: (node, event) {
          if (event is KeyDownEvent) {
            // Left / Right navigation
            if (event.logicalKey == LogicalKeyboardKey.arrowLeft) {
              prev();
              return KeyEventResult.handled;
            }

            if (event.logicalKey == LogicalKeyboardKey.arrowRight) {
              next();
              return KeyEventResult.handled;
            }

            if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
              lastImage();
              return KeyEventResult.handled;
            }

            if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
              firstImage();
              return KeyEventResult.handled;
            }

            // Enter → copy
            if (event.logicalKey == LogicalKeyboardKey.enter) {
              copy();
              return KeyEventResult.handled;
            }

            // Ctrl + O → open
            if (event.logicalKey == LogicalKeyboardKey.keyO) {
              load();
              return KeyEventResult.handled;
            }
          }
          return KeyEventResult.ignored;
        },
        child: Scaffold(
          appBar: AppBar(
            title: const Text('Image Viewer & Copier'),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 16),
                child: Center(
                  child: Row(
                    children: [
                      Text(
                        prefs.getString("destination_folder") ?? "No Folder",
                        style: TextStyle(fontSize: 16),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton.icon(
                        onPressed: changeDestinationFolder,
                        label: const Text("Change"),
                        icon: const Icon(Icons.folder),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          body:
              loaded
                  ? Stack(
                    children: [
                      Center(
                        child: Image.file(
                          files[currentIndex] as File,
                          cacheWidth: 800,
                        ),
                      ),
                      Center(
                        child: Padding(
                          padding: EdgeInsets.all(20),
                          child: Row(
                            children: [
                              Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  IconButton(
                                    onPressed: () {
                                      prev();
                                    },
                                    icon: const Icon(Icons.chevron_left),
                                    iconSize: 32,
                                  ),
                                  IconButton(
                                    onPressed: () {
                                      firstImage();
                                    },
                                    icon: const Icon(Icons.first_page),
                                    iconSize: 32,
                                  ),
                                ],
                              ),
                              Spacer(),
                              Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  IconButton(
                                    onPressed: () {
                                      next();
                                    },
                                    icon: const Icon(Icons.chevron_right),
                                    iconSize: 32,
                                  ),
                                  IconButton(
                                    onPressed: () {
                                      lastImage();
                                    },
                                    icon: const Icon(Icons.last_page),
                                    iconSize: 32,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                      Positioned(
                        bottom: 20,
                        left: 0,
                        right: 0,
                        child: Center(
                          child: ElevatedButton(
                            onPressed: () async {
                              copy();
                            },
                            child: const Text("Copy"),
                          ),
                        ),
                      ),
                    ],
                  )
                  : Center(
                    child: ElevatedButton.icon(
                      onPressed: load,
                      label: Text("Open File ($currentIndex)"),
                      icon: const Icon(Icons.file_copy),
                    ),
                  ),
        ),
      ),
    );
  }
}

void showCornerToast(BuildContext context, String text) {
  final overlay = Overlay.of(context);
  late OverlayEntry entry;

  entry = OverlayEntry(
    builder:
        (context) => Positioned(
          bottom: 20,
          right: 20,
          child: Material(
            color: Colors.transparent,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.7),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                text,
                style: const TextStyle(color: Colors.white, fontSize: 12),
              ),
            ),
          ),
        ),
  );

  overlay.insert(entry);

  Future.delayed(const Duration(milliseconds: 1000), () {
    entry.remove();
  });
}
