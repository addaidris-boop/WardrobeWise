import 'dart:io';

import 'package:path_provider/path_provider.dart';

class LocalImageService {
  Future<String> saveImage({
    required File sourceImage,
    required String documentId,
  }) async {
    if (!await sourceImage.exists()) {
      throw Exception('Source image does not exist.');
    }

    final appDirectory = await getApplicationDocumentsDirectory();

    final imageDirectory = Directory('${appDirectory.path}/wardrobe_images');

    if (!await imageDirectory.exists()) {
      await imageDirectory.create(recursive: true);
    }

    final extension = sourceImage.path.contains('.')
        ? sourceImage.path.split('.').last
        : 'jpg';

    final fileName =
        '${documentId}_${DateTime.now().millisecondsSinceEpoch}.$extension';

    final savedFile = await sourceImage.copy(
      '${imageDirectory.path}/$fileName',
    );

    return savedFile.path;
  }

  Future<void> deleteImage(String? imagePath) async {
    if (imagePath == null || imagePath.isEmpty) return;

    final file = File(imagePath);

    if (await file.exists()) {
      await file.delete();
    }
  }

  Future<bool> imageExists(String? imagePath) async {
    if (imagePath == null || imagePath.isEmpty) return false;

    return File(imagePath).exists();
  }
}
