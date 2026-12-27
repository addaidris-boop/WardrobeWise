import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../services/firestore_service.dart';
import '../theme/app_theme.dart';
import '../services/image_embedding_service.dart';
import '../services/similarity_service.dart';

class SmartPurchaseScreen extends StatefulWidget {
  const SmartPurchaseScreen({super.key});

  @override
  State<SmartPurchaseScreen> createState() => _SmartPurchaseScreenState();
}

class _SmartPurchaseScreenState extends State<SmartPurchaseScreen> {
  // Shared WardrobeWise theme colours
  static const Color ivory = AppTheme.background;
  static const Color olive = AppTheme.primary;
  static const Color burgundy = AppTheme.burgundy;
  static const Color blush = AppTheme.beige;
  static const Color softBlack = AppTheme.text;
  static const Color taupe = AppTheme.gold;

  final FirestoreService _firestoreService = FirestoreService();
  final ImagePicker _imagePicker = ImagePicker();
  final ImageEmbeddingService _embeddingService = ImageEmbeddingService();
  final SimilarityService _similarityService = SimilarityService();
  static const List<String> _categories = [
    'Top',
    'Bottom',
    'Skirt',
    'Dress',
    'Shoes',
    'Accessories',
    'Others',
  ];
  // Must match the category options in WardrobeScreen.


  String _selectedCategory = 'Top';
  final TextEditingController _colourController = TextEditingController();
  final TextEditingController _styleController = TextEditingController();
  final TextEditingController _sizeController = TextEditingController();

  File? _purchaseImage;
  bool _hasCompared = false;
  bool _isComparing = false;
  int _bestSizeCompatibleIndex = -1;
  List<Map<String, dynamic>> _comparisonResults = [];

  Future<void> _pickImage() async {
    try {
      final XFile? image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
      );

      if (image != null) {
        setState(() {
          _purchaseImage = File(image.path);
          _hasCompared = false;
          _bestSizeCompatibleIndex = -1;
          _comparisonResults = [];
        });
      }
    } catch (e) {
      _showMessage('Unable to select image.');
    }
  }

  Future<void> _compareItems(List clothes) async {
    if (_purchaseImage == null) {
      _showMessage('Please select a clothing image first.');
      return;
    }

    if (_sizeController.text.trim().isEmpty) {
      _showMessage('Please enter your preferred size.');
      return;
    }

    if (clothes.isEmpty) {
      _showMessage('Your wardrobe is empty. Add clothing first.');
      return;
    }

    final selectedCategory = _normaliseCategory(_selectedCategory);
    final purchaseColour = _colourController.text.trim();
    final purchaseStyle = _styleController.text.trim();

    // Classify each saved item using BOTH its category and its name.
    // This also handles older records whose category was saved as a broad
    // value (for example, Top) while the item name clearly says Jeans/Pants.
    final categoryClothes = clothes.where((doc) {
      final data = doc.data() as Map<String, dynamic>;
      final detectedCategory = _categoryForItem(data);
      final matches = detectedCategory == selectedCategory;
      debugPrint(
        '[SMART PURCHASE] Category check: ${data['name']} | '
            'stored=${data['category']} | detected=$detectedCategory | '
            'selected=$_selectedCategory | included=$matches',
      );
      return matches;
    }).toList();

    if (categoryClothes.isEmpty) {
      setState(() {
        _comparisonResults = [];
        _hasCompared = true;
      });
      _showMessage(
        'No similar items found in your wardrobe under '
            '$_selectedCategory category.',
      );
      return;
    }

    setState(() {
      _isComparing = true;
      _hasCompared = false;
      _bestSizeCompatibleIndex = -1;
      _comparisonResults = [];
    });

    try {
      debugPrint('[SMART PURCHASE] Generating purchase embedding...');
      final purchaseEmbedding = await _embeddingService.generateEmbedding(
        _purchaseImage!,
      );

      debugPrint(
        '[SMART PURCHASE] Purchase embedding length: '
            '${purchaseEmbedding.length}',
      );

      final List<Map<String, dynamic>> results = [];

      for (final doc in categoryClothes) {
        final Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
        final savedEmbeddingData = data['embedding'];

        if (savedEmbeddingData is! List || savedEmbeddingData.isEmpty) {
          debugPrint(
            '[SMART PURCHASE] Skipping ${data['name']}: no embedding.',
          );
          continue;
        }

        try {
          final savedEmbedding = savedEmbeddingData
              .map<double>((value) => (value as num).toDouble())
              .toList();

          if (savedEmbedding.length != purchaseEmbedding.length) {
            debugPrint(
              '[SMART PURCHASE] Skipping ${data['name']}: '
                  'embedding dimensions do not match.',
            );
            continue;
          }

          final visualScore = _similarityService.similarityPercentage(
            purchaseEmbedding,
            savedEmbedding,
          );
          final wardrobeColour = data['colour']?.toString() ?? '';
          final wardrobeStyle = data['style']?.toString() ?? '';
          final colourScore = purchaseColour.isEmpty
              ? null
              : _textMatchScore(purchaseColour, wardrobeColour);
          final styleScore = purchaseStyle.isEmpty
              ? null
              : _styleMatchScore(purchaseStyle, wardrobeStyle);
          final combinedScore = _calculateCombinedScore(
            visualScore: visualScore,
            colourScore: colourScore,
            styleScore: styleScore,
          );

          results.add({
            'name': data['name']?.toString() ?? 'Unnamed clothing',
            'category': data['category']?.toString() ?? '-',
            'size': data['size']?.toString() ?? '',
            'colour': wardrobeColour,
            'style': wardrobeStyle,
            'imagePath': data['imagePath']?.toString(),
            'visualScore': visualScore,
            'colourScore': colourScore,
            'styleScore': styleScore,
            'similarity': combinedScore,
            'sizeStatus': _getSizeStatus(
              _sizeController.text.trim(),
              data['size']?.toString() ?? '',
            ),
            'sizeRecommendation': _getSizeRecommendation(
              _sizeController.text.trim(),
              data['size']?.toString() ?? '',
            ),
          });

          debugPrint(
            '[SMART PURCHASE] ${data['name']} normalised embedding score: '
                '${combinedScore.toStringAsFixed(2)}% combined score '
                '(image: ${visualScore.toStringAsFixed(2)}%)',
          );
        } catch (e) {
          debugPrint('[SMART PURCHASE] Could not compare ${data['name']}: $e');
        }
      }

      // Keep the visual/combined score ranking, then separately identify
      // the strongest result that also matches the user's preferred size.
      results.sort(
            (a, b) =>
            (b['similarity'] as double).compareTo(a['similarity'] as double),
      );

      final bestSizeCompatibleIndex = results.indexWhere(
            (item) => item['sizeStatus'] == 'Same Size',
      );

      if (!mounted) return;

      setState(() {
        _comparisonResults = results;
        _bestSizeCompatibleIndex = bestSizeCompatibleIndex;
        _hasCompared = true;
        _isComparing = false;
      });

      if (results.isEmpty) {
        _showMessage(
          'No comparable $_selectedCategory items with '
              'image embeddings were found. Add or update their images first.',
        );
      } else {
        _showMessage('Image comparison completed successfully!');
      }
    } catch (e, stackTrace) {
      debugPrint('[SMART PURCHASE] ERROR: $e');
      debugPrintStack(stackTrace: stackTrace);

      if (!mounted) return;

      setState(() {
        _isComparing = false;
        _hasCompared = false;
      });

      _showMessage('Unable to compare images. Please try again.');
    }
  }

  double _calculateCombinedScore({
    required double visualScore,
    required double? colourScore,
    required double? styleScore,
  }) {
    // Image features remain the main signal. Optional colour and style
    // details contribute only when the user enters them.
    double weightedTotal = visualScore * 0.70;
    double totalWeight = 0.70;

    if (colourScore != null) {
      weightedTotal += colourScore * 0.20;
      totalWeight += 0.20;
    }
    if (styleScore != null) {
      weightedTotal += styleScore * 0.10;
      totalWeight += 0.10;
    }

    return (weightedTotal / totalWeight).clamp(0.0, 100.0).toDouble();
  }

  double _textMatchScore(String requested, String saved) {
    final first = _normaliseText(requested);
    final second = _normaliseText(saved);
    if (first.isEmpty || second.isEmpty) return 0.0;
    if (first == second) return 100.0;
    if (first.contains(second) || second.contains(first)) return 85.0;

    final firstWords = first.split(' ').where((word) => word.isNotEmpty).toSet();
    final secondWords = second.split(' ').where((word) => word.isNotEmpty).toSet();
    if (firstWords.isEmpty || secondWords.isEmpty) return 0.0;

    final overlap = firstWords.intersection(secondWords).length;
    final union = firstWords.union(secondWords).length;
    return union == 0 ? 0.0 : (overlap / union) * 100.0;
  }

  /// Matches fashion-style labels using curated keyword groups.
  ///
  /// This is keyword-based matching, not an AI model that understands every
  /// fashion trend automatically. Users can still enter their own style labels.
  double _styleMatchScore(String requested, String saved) {
    final requestedText = _normaliseText(requested);
    final savedText = _normaliseText(saved);

    if (requestedText.isEmpty || savedText.isEmpty) return 0.0;
    if (requestedText == savedText) return 100.0;

    final requestedGroups = _styleGroupsFor(requestedText);
    final savedGroups = _styleGroupsFor(savedText);

    final sharedGroups = requestedGroups.intersection(savedGroups);
    if (sharedGroups.isNotEmpty) {
      // A shared curated style group is a strong keyword match.
      return 100.0;
    }

    // If no known style group applies, retain flexible user-entered
    // keyword matching rather than rejecting custom style labels.
    return _textMatchScore(requestedText, savedText);
  }

  Set<String> _styleGroupsFor(String style) {
    const styleGroups = <String, List<String>>{
      'old_money': [
        'old money',
        'quiet luxury',
        'classic',
        'timeless',
        'tailored',
        'preppy',
        'elegant',
        'sophisticated',
      ],
      'streetwear': [
        'streetwear',
        'street wear',
        'urban',
        'oversized',
        'graphic',
        'skater',
        'hip hop',
      ],
      'minimalist': [
        'minimalist',
        'minimal',
        'simple',
        'clean',
        'basic',
        'understated',
      ],
      'coquette': [
        'coquette',
        'feminine',
        'romantic',
        'bow',
        'bows',
        'lace',
        'ribbon',
      ],
      'casual': [
        'casual',
        'everyday',
        'relaxed',
        'comfortable',
        'laid back',
      ],
      'bohemian': [
        'bohemian',
        'boho',
        'flowy',
        'earthy',
        'artisan',
      ],
      'sporty': [
        'sporty',
        'athleisure',
        'athletic',
        'activewear',
        'sportswear',
      ],
      'vintage': [
        'vintage',
        'retro',
        '90s',
        '80s',
        '70s',
      ],
      'formal': [
        'formal',
        'business',
        'office wear',
        'professional',
        'workwear',
      ],
    };

    final matchedGroups = <String>{};

    for (final entry in styleGroups.entries) {
      final hasKeyword = entry.value.any((keyword) {
        final normalisedKeyword = _normaliseText(keyword);
        return style == normalisedKeyword ||
            style.contains(' $normalisedKeyword ') ||
            style.startsWith('$normalisedKeyword ') ||
            style.endsWith(' $normalisedKeyword');
      });

      if (hasKeyword) {
        matchedGroups.add(entry.key);
      }
    }

    return matchedGroups;
  }

  String _normaliseText(String value) {
    return value
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9 ]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ');
  }

  String _normaliseCategory(String category) {
    return category.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
  }

  String _categoryForItem(Map<String, dynamic> clothing) {
    final category = _normaliseCategory(
      clothing['category']?.toString() ?? '',
    );
    final name = _normaliseCategory(clothing['name']?.toString() ?? '');

    // Specific item-name clues take priority over broad/legacy categories.
    // For example, an item named "Blue Denim Jeans" must be Bottom even if
    // an older Firestore record accidentally stores its category as Top.
    if (_containsAny(name, [
      'jean',
      'pants',
      'trouser',
      'shorts',
      'leggings',
      'joggers',
    ])) {
      return 'bottom';
    }

    if (_containsAny(name, ['skirt'])) return 'skirt';
    if (_containsAny(name, ['dress', 'jumpsuit', 'romper'])) return 'dress';
    if (_containsAny(name, [
      'shirt',
      'blouse',
      'sweater',
      'cardigan',
      'turtleneck',
      'top',
      'blazer',
    ])) {
      return 'top';
    }
    if (_containsAny(name, [
      'boot',
      'shoe',
      'sneaker',
      'loafer',
      'sandal',
      'heel',
    ])) {
      return 'shoes';
    }
    if (_containsAny(name, [
      'handbag',
      'bag',
      'belt',
      'scarf',
      'watch',
      'hat',
      'jewellery',
      'jewelry',
    ])) {
      return 'accessories';
    }

    // Then normalise the category field and common legacy values.
    if (category == 'top' ||
        category == 'blazer' ||
        category == 'cardigan' ||
        category == 'outerwear' &&
            (name.contains('cardigan') || name.contains('blazer'))) {
      return 'top';
    }
    if (_containsAny(category, ['bottom', 'pants', 'trouser', 'jean', 'short'])) {
      return 'bottom';
    }
    if (category.contains('skirt')) return 'skirt';
    if (_containsAny(category, ['dress', 'jumpsuit', 'romper'])) return 'dress';
    if (_containsAny(category, [
      'shoe', 'footwear', 'boot', 'sandal', 'heel', 'sneaker', 'loafer',
    ])) {
      return 'shoes';
    }
    if (_containsAny(category, [
      'accessor', 'bag', 'hat', 'watch', 'belt', 'jewellery', 'jewelry', 'scarf',
    ])) {
      return 'accessories';
    }
    if (category == 'top') return 'top';
    if (category == 'bottom') return 'bottom';
    if (category == 'others' || category == 'outerwear') return 'others';
    return 'others';
  }

  bool _containsAny(String value, List<String> keywords) {
    return keywords.any(value.contains);
  }

  String _normaliseSize(String size) {
    return size
        .trim()
        .toUpperCase()
        .replaceAll(RegExp(r'\\s+'), '')
        .replaceAll('-', '');
  }

  String _getSizeStatus(String purchaseSize, String wardrobeSize) {
    if (purchaseSize.trim().isEmpty || wardrobeSize.trim().isEmpty) {
      return 'Size Unknown';
    }

    return _normaliseSize(purchaseSize) == _normaliseSize(wardrobeSize)
        ? 'Same Size'
        : 'Different Size';
  }

  String _getSizeRecommendation(String purchaseSize, String wardrobeSize) {
    if (purchaseSize.trim().isEmpty || wardrobeSize.trim().isEmpty) {
      return 'Add both sizes to compare them accurately.';
    }

    if (_getSizeStatus(purchaseSize, wardrobeSize) == 'Same Size') {
      return 'Your preferred size matches the size of this wardrobe item.';
    }

    return 'The sizes are different. Check the seller\'s size chart and '
        'garment measurements before purchasing. Sizes can vary between brands.';
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  void dispose() {
    _colourController.dispose();
    _styleController.dispose();
    _sizeController.dispose();
    _embeddingService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ivory,
      appBar: AppBar(
        backgroundColor: AppTheme.primaryDark,
        foregroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text(
          'Smart Purchase Comparison',
          style: TextStyle(
            color: Colors.white,
            fontSize: 17,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: SafeArea(
        child: StreamBuilder(
          stream: _firestoreService.getClothes(),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return const Center(
                child: Text('Unable to load wardrobe items.'),
              );
            }

            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            final clothes = snapshot.data?.docs ?? [];

            return SingleChildScrollView(
              padding: const EdgeInsets.all(22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'SHOP SMARTER',
                    style: TextStyle(
                      fontSize: 10,
                      letterSpacing: 2,
                      color: taupe,
                      fontWeight: FontWeight.w600,
                    ),
                  ),

                  const SizedBox(height: 12),

                  const Text(
                    'Before You Buy',
                    style: TextStyle(
                      fontSize: 27,
                      fontWeight: FontWeight.w600,
                      color: softBlack,
                    ),
                  ),

                  const SizedBox(height: 8),

                  const Text(
                    'Check whether a visually similar item is already '
                        'in your wardrobe, and compare its size.',
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.6,
                      color: Colors.black54,
                    ),
                  ),

                  const SizedBox(height: 25),

                  const Text(
                    '1. Upload the item you want to buy',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: softBlack,
                    ),
                  ),

                  const SizedBox(height: 12),

                  GestureDetector(
                    onTap: _pickImage,
                    child: Container(
                      width: double.infinity,
                      height: 210,
                      decoration: BoxDecoration(
                        color: blush.withValues(alpha: 0.35),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: const Color(0xFFE9E2D5)),
                      ),
                      child: _purchaseImage == null
                          ? const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.add_photo_alternate_outlined,
                            size: 42,
                            color: taupe,
                          ),
                          SizedBox(height: 12),
                          Text(
                            'Tap to upload clothing image',
                            style: TextStyle(
                              color: softBlack,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          SizedBox(height: 5),
                          Text(
                            'Choose an image from your gallery',
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.black54,
                            ),
                          ),
                        ],
                      )
                          : ClipRRect(
                        borderRadius: BorderRadius.circular(18),
                        child: Image.file(
                          _purchaseImage!,
                          width: double.infinity,
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 25),

                  const Text(
                    '2. Enter clothing details',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: softBlack,
                    ),
                  ),

                  const SizedBox(height: 14),

                  const Text(
                    'Category',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: softBlack,
                    ),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    initialValue: _selectedCategory,
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 15,
                        vertical: 15,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Color(0xFFE9E2D5)),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Color(0xFFE9E2D5)),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: taupe),
                      ),
                    ),
                    items: _categories
                        .map(
                          (category) => DropdownMenuItem<String>(
                        value: category,
                        child: Text(category),
                      ),
                    )
                        .toList(),
                    onChanged: (value) {
                      if (value == null) return;
                      setState(() {
                        _selectedCategory = value;
                        _hasCompared = false;
                        _bestSizeCompatibleIndex = -1;
                        _comparisonResults = [];
                      });
                    },
                  ),

                  const SizedBox(height: 13),

                  _buildTextField(
                    controller: _colourController,
                    label: 'Colour (Optional)',
                    hint: 'e.g. Burgundy, Black, Beige',
                  ),

                  const SizedBox(height: 13),

                  _buildTextField(
                    controller: _styleController,
                    label: 'Style (Optional)',
                    hint: 'e.g. Elegant, Casual, Old Money',
                  ),

                  const SizedBox(height: 13),

                  _buildTextField(
                    controller: _sizeController,
                    label: 'Your Preferred Size',
                    hint: 'e.g. XS, S, M, L, XL',
                  ),

                  const SizedBox(height: 24),

                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      onPressed: _isComparing
                          ? null
                          : () => _compareItems(clothes),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: olive,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: _isComparing
                          ? const SizedBox(
                        height: 22,
                        width: 22,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                          : const Text(
                        'Compare With My Wardrobe',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),

                  if (_hasCompared) ...[
                    const SizedBox(height: 30),
                    const Text(
                      '3. Comparison Results',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w600,
                        color: softBlack,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'The combined score uses image features (70%), colour (20%) and style (10%) when those details are provided. Style matching uses predefined keyword groups and custom text matching; it is a ranking aid, not a probability or a guaranteed visual match.',
                      style: TextStyle(fontSize: 12, color: Colors.black54),
                    ),
                    const SizedBox(height: 15),
                    if (_comparisonResults.isNotEmpty) ...[
                      _buildDecisionSummary(),
                      const SizedBox(height: 18),
                    ],
                    if (_comparisonResults.isEmpty)
                      Text(
                        'No similar items found in your wardrobe under '
                            '$_selectedCategory category.',
                        style: const TextStyle(color: Colors.black54),
                      )
                    else
                      ..._comparisonResults.asMap().entries.map((entry) {
                        final index = entry.key;
                        final result = entry.value;
                        final double score = result['similarity'] as double;
                        final String? imagePath =
                        result['imagePath'] as String?;
                        final bool hasImage =
                            imagePath != null &&
                                imagePath.isNotEmpty &&
                                File(imagePath).existsSync();

                        return Container(
                          width: double.infinity,
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(15),
                            border: Border.all(color: const Color(0xFFE9E2D5)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (hasImage) ...[
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(10),
                                  child: Image.file(
                                    File(imagePath),
                                    height: 135,
                                    width: double.infinity,
                                    fit: BoxFit.contain,
                                    errorBuilder:
                                        (context, error, stackTrace) =>
                                    const SizedBox.shrink(),
                                  ),
                                ),
                                const SizedBox(height: 12),
                              ],
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      result['name'].toString(),
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                        color: softBlack,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Flexible(
                                    child: Wrap(
                                      alignment: WrapAlignment.end,
                                      spacing: 6,
                                      runSpacing: 6,
                                      children: [
                                        if (index == 0)
                                          _buildResultBadge(
                                            'Best Overall Match',
                                            blush.withValues(alpha: 0.65),
                                            softBlack,
                                          ),
                                        if (index == _bestSizeCompatibleIndex)
                                          _buildResultBadge(
                                            'Best Match with Compatible Size',
                                            const Color(0xFFE5F1E5),
                                            Colors.green.shade800,
                                          ),
                                        if (result['sizeStatus'] == 'Different Size')
                                          _buildResultBadge(
                                            'Different Size',
                                            const Color(0xFFFFE9DF),
                                            Colors.deepOrange.shade800,
                                          ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text('Category: ${result['category']}'),
                              const SizedBox(height: 6),
                              Text('Wardrobe Colour: ${result['colour'].toString().isEmpty ? 'Not provided' : result['colour']}'),
                              Text('Wardrobe Style: ${result['style'].toString().isEmpty ? 'Not provided' : result['style']}'),
                              const SizedBox(height: 8),
                              Text(
                                'Wardrobe Size: ${result['size'].toString().isEmpty ? 'Not provided' : result['size']}',
                              ),
                              Text(
                                'Size Compatibility: ${result['sizeStatus']}',
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: result['sizeStatus'] == 'Same Size'
                                      ? Colors.green.shade700
                                      : result['sizeStatus'] == 'Different Size'
                                      ? Colors.deepOrange.shade700
                                      : Colors.black54,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: blush.withValues(alpha: 0.22),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Icon(
                                      result['sizeStatus'] == 'Same Size'
                                          ? Icons.check_circle_outline
                                          : Icons.info_outline,
                                      size: 18,
                                      color: result['sizeStatus'] == 'Same Size'
                                          ? Colors.green.shade700
                                          : burgundy,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        'Size Recommendation: ${result['sizeRecommendation']}',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          height: 1.45,
                                          color: softBlack,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 12),
                              Row(
                                mainAxisAlignment:
                                MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text(
                                    'Combined Match Score',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                      color: softBlack,
                                    ),
                                  ),
                                  Text(
                                    '${score.toStringAsFixed(2)}%',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: burgundy,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: LinearProgressIndicator(
                                  value: (score / 100).clamp(0.0, 1.0),
                                  minHeight: 8,
                                  backgroundColor: blush.withValues(alpha: 0.3),
                                  valueColor:
                                  const AlwaysStoppedAnimation<Color>(
                                    taupe,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                'Image feature score: ${(result['visualScore'] as double).toStringAsFixed(2)}%',
                                style: const TextStyle(fontSize: 11, color: Colors.black54),
                              ),
                              if (result['colourScore'] != null)
                                Text(
                                  'Colour match: ${(result['colourScore'] as double).toStringAsFixed(0)}%',
                                  style: const TextStyle(fontSize: 11, color: Colors.black54),
                                ),
                              if (result['styleScore'] != null)
                                Text(
                                  'Style match: ${(result['styleScore'] as double).toStringAsFixed(0)}%',
                                  style: const TextStyle(fontSize: 11, color: Colors.black54),
                                ),
                            ],
                          ),
                        );
                      }),
                  ],

                  const SizedBox(height: 25),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildDecisionSummary() {
    if (_comparisonResults.isEmpty) {
      return const SizedBox.shrink();
    }

    final bestOverall = _comparisonResults.first;
    final compatibleItem = _bestSizeCompatibleIndex >= 0
        ? _comparisonResults[_bestSizeCompatibleIndex]
        : null;

    final bool sameBestAndCompatible = compatibleItem != null &&
        identical(bestOverall, compatibleItem);

    final String title;
    final String explanation;
    final IconData summaryIcon;
    final Color summaryColor;

    if (sameBestAndCompatible) {
      title = 'Good Match Found';
      explanation =
      '${bestOverall['name']} is the highest-ranked match and its '
          'recorded size matches your preferred size. Check the seller\'s '
          'measurements before making a purchase.';
      summaryIcon = Icons.check_circle_outline;
      summaryColor = Colors.green.shade700;
    } else if (compatibleItem != null) {
      title = 'Compare Visual Match and Size';
      explanation =
      '${bestOverall['name']} has the highest combined match score, '
          'but its recorded size is different. ${compatibleItem['name']} '
          'has the highest score among items with your preferred size. '
          'Compare both options and check garment measurements.';
      summaryIcon = Icons.compare_arrows;
      summaryColor = burgundy;
    } else {
      title = 'No Same-Size Wardrobe Match';
      explanation =
      '${bestOverall['name']} is the highest-ranked match, but none of '
          'the compared wardrobe items has the same recorded size as your '
          'preferred size. Check the seller\'s size chart and measurements.';
      summaryIcon = Icons.info_outline;
      summaryColor = burgundy;
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: blush.withValues(alpha: 0.28),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE9E2D5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(summaryIcon, color: summaryColor, size: 22),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  'Purchase Decision Summary',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: softBlack,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            title,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: summaryColor,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            explanation,
            style: const TextStyle(
              fontSize: 12,
              height: 1.5,
              color: softBlack,
            ),
          ),
          const SizedBox(height: 12),
          _buildSummaryLine(
            'Best overall match',
            '${bestOverall['name']} '
                '(${(bestOverall['similarity'] as double).toStringAsFixed(2)}%)',
          ),
          if (compatibleItem != null && !sameBestAndCompatible)
            _buildSummaryLine(
              'Best same-size option',
              '${compatibleItem['name']} '
                  '(${(compatibleItem['similarity'] as double).toStringAsFixed(2)}%)',
            ),
          if (compatibleItem == null)
            _buildSummaryLine('Size status', 'No same-size item found'),
        ],
      ),
    );
  }

  Widget _buildSummaryLine(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(top: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 4,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 11,
                color: Colors.black54,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            flex: 6,
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(
                fontSize: 11,
                color: softBlack,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResultBadge(
      String label,
      Color backgroundColor,
      Color textColor,
      ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 9,
          fontWeight: FontWeight.w600,
          color: textColor,
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: softBlack,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          onChanged: (_) {
            if (_hasCompared) {
              setState(() {
                _hasCompared = false;
                _bestSizeCompatibleIndex = -1;
                _comparisonResults = [];
              });
            }
          },
          decoration: InputDecoration(
            hintText: hint,
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 15,
              vertical: 15,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFFE9E2D5)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFFE9E2D5)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: taupe),
            ),
          ),
        ),
      ],
    );
  }
}
