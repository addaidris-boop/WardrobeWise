import 'dart:math' as math;

class SimilarityService {
  double cosineSimilarity(List<double> first, List<double> second) {
    if (first.isEmpty || second.isEmpty) {
      throw ArgumentError('Embeddings cannot be empty.');
    }

    if (first.length != second.length) {
      throw ArgumentError('Embedding dimensions do not match.');
    }

    double dotProduct = 0;
    double firstMagnitude = 0;
    double secondMagnitude = 0;

    for (int i = 0; i < first.length; i++) {
      dotProduct += first[i] * second[i];

      firstMagnitude += first[i] * first[i];
      secondMagnitude += second[i] * second[i];
    }

    final denominator = math.sqrt(firstMagnitude) * math.sqrt(secondMagnitude);

    if (denominator == 0) return 0;

    return dotProduct / denominator;
  }

  double similarityPercentage(List<double> first, List<double> second) {
    final similarity = cosineSimilarity(first, second);

    // Convert cosine range [-1, 1] into display range [0, 100].
    final percentage = ((similarity + 1) / 2) * 100;

    return percentage.clamp(0.0, 100.0);
  }
}
