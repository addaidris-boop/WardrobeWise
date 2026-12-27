import 'dart:io';

import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';
import 'package:flutter/foundation.dart';

class ImageEmbeddingService {
  static const String _modelPath = 'assets/models/mobilenet_v3_small.tflite';

  static const int _imageSize = 224;
  static const int _embeddingSize = 1024;

  Interpreter? _interpreter;

  Future<void> initialize() async {
    if (_interpreter != null) return;

    try {
      _interpreter = await Interpreter.fromAsset(
        _modelPath,
        options: InterpreterOptions()..threads = 2,
      );

      _interpreter!.allocateTensors();

      final inputShape = _interpreter!.getInputTensor(0).shape;
      final outputShape = _interpreter!.getOutputTensor(0).shape;

      if (inputShape.length != 4 ||
          inputShape[1] != _imageSize ||
          inputShape[2] != _imageSize ||
          inputShape[3] != 3) {
        throw Exception('Unexpected model input shape: $inputShape');
      }

      if (outputShape.length != 2 || outputShape[1] != _embeddingSize) {
        throw Exception('Unexpected model output shape: $outputShape');
      }
    } catch (e) {
      _interpreter?.close();
      _interpreter = null;
      rethrow;
    }
  }

  Future<List<double>> generateEmbedding(File imageFile) async {
    debugPrint('[ImageEmbeddingService] Starting embedding generation...');

    await initialize();

    debugPrint('[ImageEmbeddingService] Model initialized successfully.');

    if (!await imageFile.exists()) {
      debugPrint('[ImageEmbeddingService] ERROR: Image file does not exist.');
      throw Exception('Image file does not exist.');
    }

    debugPrint('[ImageEmbeddingService] Image file found.');

    final imageBytes = await imageFile.readAsBytes();
    final decodedImage = img.decodeImage(imageBytes);

    if (decodedImage == null) {
      debugPrint('[ImageEmbeddingService] ERROR: Unable to decode image.');
      throw Exception('Unable to decode the selected image.');
    }

    debugPrint('[ImageEmbeddingService] Image decoded successfully.');

    final resizedImage = img.copyResizeCropSquare(
      decodedImage,
      size: _imageSize,
    );

    debugPrint('[ImageEmbeddingService] Image resized to 224 x 224.');

    final input = [
      List.generate(
        _imageSize,
        (y) => List.generate(_imageSize, (x) {
          final pixel = resizedImage.getPixel(x, y);

          return [
            pixel.r.toDouble() / 255.0,
            pixel.g.toDouble() / 255.0,
            pixel.b.toDouble() / 255.0,
          ];
        }),
      ),
    ];

    final output = [List<double>.filled(_embeddingSize, 0.0)];

    debugPrint('[ImageEmbeddingService] Running MobileNetV3 model...');

    _interpreter!.run(input, output);

    final embedding = output[0];

    if (embedding.length != _embeddingSize) {
      debugPrint('[ImageEmbeddingService] ERROR: Invalid embedding length.');
      throw Exception('Invalid embedding length.');
    }

    debugPrint(
      '[ImageEmbeddingService] SUCCESS! '
      'Generated ${embedding.length} embedding values.',
    );

    return embedding;
  }

  void dispose() {
    _interpreter?.close();
    _interpreter = null;
  }
}
