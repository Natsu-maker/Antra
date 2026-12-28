import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'data.dart';
import 'theme.dart';
import 'extras.dart';

class Photos extends StatefulWidget {
  const Photos(this.store, {super.key});
  final Store store;
  @override
  State<Photos> createState() => _PhotosState();
}

class _PhotosState extends State<Photos> {
  List<File> files = [];
  bool compareMode = false;
  final List<File> selected = [];

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<Directory> folder() async {
    final root = await getApplicationDocumentsDirectory();
    return Directory('${root.path}/photos').create(recursive: true);
  }

  Future<void> load() async {
    final dir = await folder();
    final found = <File>[];
    await for (final entity in dir.list()) {
      if (entity is File) found.add(entity);
    }
    found.sort((a, b) => b.path.compareTo(a.path));
    if (mounted) setState(() => files = found);
  }

  Future<void> add(ImageSource source) async {
    try {
      final shot = await ImagePicker().pickImage(source: source, maxWidth: 1440, imageQuality: 80);
      if (shot == null) return;
      final dir = await folder();
      await File(shot.path).copy('${dir.path}/${DateTime.now().millisecondsSinceEpoch}.jpg');
      await load();
    } catch (e) {
      if (mounted) toast(context, 'Could not add photo: $e');
    }
  }

  String dateOf(File f) {
    final ms = int.tryParse(f.uri.pathSegments.last.split('.').first) ?? 0;
    return DateTime.fromMillisecondsSinceEpoch(ms).toIso8601String().substring(0, 10);
  }

  String labelOf(File f) {
    final d = dateOf(f);
    final w = widget.store.weightOnOrNear(d);
    return w == null ? d : '$d  •  ${num1(w)} kg';
  }

  void view(File f) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (c) => Scaffold(
          appBar: AppBar(
            backgroundColor: Colors.black,
            title: Text(labelOf(f), style: const TextStyle(fontSize: 16)),
            actions: [
              HoldToDelete(onDone: () async {
                await f.delete();
                if (c.mounted) Navigator.pop(c);
                await load();
              }),
              const SizedBox(width: 12),
            ],
          ),
          body: Center(child: InteractiveViewer(child: Image.file(f))),
        ),
      ),
    );
  }

  void openCompare() {
    if (selected.length != 2) return;
    final ordered = List<File>.from(selected)..sort((a, b) => a.path.compareTo(b.path));
    open(context, _CompareView(left: ordered[0], right: ordered[1], leftLabel: labelOf(ordered[0]), rightLabel: labelOf(ordered[1])));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          backgroundColor: Colors.black,
          title: Text(compareMode ? 'Pick 2 (${selected.length}/2)' : 'Progress photos'),
          actions: [
            if (files.length >= 2)
              TextButton(
                onPressed: () => setState(() {
                  compareMode = !compareMode;
                  selected.clear();
                }),
                child: Text(compareMode ? 'Cancel' : 'Compare'),
              ),
          ],
        ),
        body: Column(children: [
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'Stored only inside this app. Not in backups, so uninstalling deletes them.',
              style: TextStyle(color: dim, fontSize: 12),
            ),
          ),
          Expanded(
            child: files.isEmpty
                ? const Center(child: Text('No photos yet.', style: TextStyle(color: dim)))
                : GridView.builder(
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      mainAxisSpacing: 2,
                      crossAxisSpacing: 2,
                    ),
                    itemCount: files.length,
                    itemBuilder: (context, i) {
                      final f = files[i];
                      final picked = selected.contains(f);
                      return GestureDetector(
                        onTap: () {
                          if (!compareMode) {
                            view(f);
                            return;
                          }
                          setState(() {
                            if (picked) {
                              selected.remove(f);
                            } else if (selected.length < 2) {
                              selected.add(f);
                            }
                          });
                        },
                        child: Stack(fit: StackFit.expand, children: [
                          Image.file(f, fit: BoxFit.cover, cacheWidth: 400),
                          Positioned(
                            left: 4,
                            bottom: 4,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                              color: Colors.black.withValues(alpha: 0.65),
                              child: Text(dateOf(f).substring(5), style: const TextStyle(fontSize: 10, color: Colors.white)),
                            ),
                          ),
                          if (picked)
                            Container(
                              decoration: BoxDecoration(border: Border.all(color: ice, width: 3)),
                              alignment: Alignment.topRight,
                              child: Padding(
                                padding: const EdgeInsets.all(4),
                                child: Icon(Icons.check_circle, color: ice, size: 20),
                              ),
                            ),
                        ]),
                      );
                    },
                  ),
          ),
          SafeArea(
            child: compareMode
                ? Padding(
                    padding: const EdgeInsets.all(16),
                    child: SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: FilledButton(
                        onPressed: selected.length == 2 ? openCompare : null,
                        child: const Text('Compare side by side'),
                      ),
                    ),
                  )
                : Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                    TextButton.icon(
                      onPressed: () => add(ImageSource.camera),
                      icon: const Icon(Icons.camera_alt_outlined, size: 18),
                      label: const Text('Camera'),
                    ),
                    TextButton.icon(
                      onPressed: () => add(ImageSource.gallery),
                      icon: const Icon(Icons.photo_library_outlined, size: 18),
                      label: const Text('Gallery'),
                    ),
                  ]),
          ),
        ]),
      );
}

class _CompareView extends StatelessWidget {
  const _CompareView({
    required this.left,
    required this.right,
    required this.leftLabel,
    required this.rightLabel,
  });

  final File left, right;
  final String leftLabel, rightLabel;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(backgroundColor: Colors.black, title: const Text('Compare')),
        body: Row(children: [
          for (final (f, lbl, tag) in [(left, leftLabel, 'BEFORE'), (right, rightLabel, 'AFTER')])
            Expanded(
              child: Column(children: [
                Padding(
                  padding: const EdgeInsets.all(10),
                  child: Column(children: [
                    Text(tag, style: small),
                    const SizedBox(height: 2),
                    Text(lbl, textAlign: TextAlign.center, style: TextStyle(color: ice, fontSize: 12)),
                  ]),
                ),
                Expanded(
                  child: InteractiveViewer(
                    child: Image.file(f, fit: BoxFit.contain, width: double.infinity),
                  ),
                ),
              ]),
            ),
        ]),
      );
}
