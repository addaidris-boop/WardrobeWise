
import 'dart:math' as math;

class SimilarityService {
  /// Normalizes an embedding using L2 normalization.
  ///
  /// This makes the vector magnitude equal to 1.
  List<double> normalizeEmbedding(List<double> embedding) {
    if (embedding.isEmpty) {
      throw ArgumentError('Embedding cannot be empty.');
    }

    double sumOfSquares = 0.0;

    for (final value in embedding) {
      if (!value.isFinite) {
        throw ArgumentError('Embedding contains an invalid value.');
      }

      sumOfSquares += value * value;
    }

    final magnitude = math.sqrt(sumOfSquares);

    if (magnitude == 0.0) {
      throw ArgumentError('Embedding magnitude cannot be zero.');
    }

    return embedding.map((value) => value / magnitude).toList();
  }

  /// Calculates cosine similarity between two embeddings.
  ///
  /// Returns a value between -1.0 and 1.0.
  double cosineSimilarity(
      List<double> first,
      List<double> second,
      ) {
    if (first.isEmpty || second.isEmpty) {
      throw ArgumentError('Embeddings cannot be empty.');
    }

    if (first.length != second.length) {
      throw ArgumentError('Embedding dimensions do not match.');
    }

    final normalizedFirst = normalizeEmbedding(first);
    final normalizedSecond = normalizeEmbedding(second);

    double dotProduct = 0.0;

    for (int i = 0; i < normalizedFirst.length; i++) {
      dotProduct += normalizedFirst[i] * normalizedSecond[i];
    }

    return dotProduct.clamp(-1.0, 1.0).toDouble();
  }

  /// Converts cosine similarity into a normalized display score.
  ///
  /// This is NOT a probability or calibrated percentage
  /// of actual visual similarity.
  double similarityPercentage(
      List<double> first,
      List<double> second,
      ) {
    final similarity = cosineSimilarity(first, second);

    final percentage = ((similarity + 1.0) / 2.0) * 100.0;

    return percentage.clamp(0.0, 100.0).toDouble();
  }
}
