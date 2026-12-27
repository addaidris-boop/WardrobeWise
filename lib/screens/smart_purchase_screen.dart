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
  static const Color oliveDark = AppTheme.primaryDark;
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
  final TextEditingController _sizeController = TextEditingController();

  File? _purchaseImage;
  bool _hasCompared = false;
  bool _isComparing = false;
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
    final categoryClothes = clothes.where((doc) {
      final data = doc.data() as Map<String, dynamic>;
      return _normaliseCategory(data['category']?.toString() ?? '') ==
          selectedCategory;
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

          final similarity = _similarityService.similarityPercentage(
            purchaseEmbedding,
            savedEmbedding,
          );

          results.add({
            'name': data['name']?.toString() ?? 'Unnamed clothing',
            'category': data['category']?.toString() ?? '-',
            'size': data['size']?.toString() ?? '',
            'imagePath': data['imagePath']?.toString(),
            'similarity': similarity,
            'sizeStatus': _getSizeStatus(
              _sizeController.text.trim(),
              data['size']?.toString() ?? '',
            ),
          });

          debugPrint(
            '[SMART PURCHASE] ${data['name']} visual similarity: '
            '${similarity.toStringAsFixed(2)}%',
          );
        } catch (e) {
          debugPrint('[SMART PURCHASE] Could not compare ${data['name']}: $e');
        }
      }

      results.sort(
        (a, b) =>
            (b['similarity'] as double).compareTo(a['similarity'] as double),
      );

      if (!mounted) return;

      setState(() {
        _comparisonResults = results;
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

  String _normaliseCategory(String category) {
    return category.trim().toLowerCase().replaceAll(RegExp(r'\\s+'), ' ');
  }

  String _getSizeStatus(String purchaseSize, String wardrobeSize) {
    if (purchaseSize.isEmpty || wardrobeSize.trim().isEmpty) {
      return 'Size Unknown';
    }

    final normalisedPurchaseSize = purchaseSize.trim().toLowerCase();
    final normalisedWardrobeSize = wardrobeSize.trim().toLowerCase();

    return normalisedPurchaseSize == normalisedWardrobeSize
        ? 'Same Size'
        : 'Different Size';
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  void dispose() {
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
                        _comparisonResults = [];
                      });
                    },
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
                      'Items are ranked according to their visual similarity.',
                      style: TextStyle(fontSize: 12, color: Colors.black54),
                    ),
                    const SizedBox(height: 15),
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
                                  if (index == 0)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: blush.withValues(alpha: 0.5),
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: const Text(
                                        'Closest Match',
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w600,
                                          color: softBlack,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text('Category: ${result['category']}'),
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
                              const SizedBox(height: 12),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text(
                                    'Visual Similarity',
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
