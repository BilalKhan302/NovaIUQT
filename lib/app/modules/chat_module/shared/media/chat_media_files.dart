import 'dart:io';
import 'dart:typed_data';

import 'package:gal/gal.dart';
import 'package:path_provider/path_provider.dart';

class ChatMediaFiles {
  static Future<File> write({
    required String mediaId,
    required Uint8List bytes,
    required String extension,
  }) async {
    final root = await getApplicationDocumentsDirectory();
    final folder = Directory('${root.path}/iuqt_media');
    if (!folder.existsSync()) await folder.create(recursive: true);
    final file = File('${folder.path}/$mediaId$extension');
    if (!await file.exists() || await file.length() != bytes.length) {
      await file.writeAsBytes(bytes, flush: true);
    }
    return file;
  }

  static Future<void> saveToGallery(String path, {required bool video}) async {
    final access = await Gal.requestAccess();
    if (!access) throw StateError('gallery');
    if (video) {
      await Gal.putVideo(path);
    } else {
      await Gal.putImage(path);
    }
  }
}
