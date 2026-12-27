import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';

import '../theme/app_theme.dart';
import '../services/firestore_service.dart';
import '../services/local_image_service.dart';
import '../services/image_embedding_service.dart';

class WardrobeScreen extends StatefulWidget {
  const WardrobeScreen({super.key});

  @override
  State<WardrobeScreen> createState() => _WardrobeScreenState();
}

class _WardrobeScreenState extends State<WardrobeScreen> {
  final ImagePicker _picker = ImagePicker();
  final FirestoreService _firestoreService = FirestoreService();
  final LocalImageService _localImageService = LocalImageService();
  final ImageEmbeddingService _embeddingService = ImageEmbeddingService();
  bool _isRepairingEmbeddings = false;

  // Keep these category options consistent with Smart Purchase Comparison.
  final List<String> _categories = [
    'Top',
    'Bottom',
    'Skirt',
    'Dress',
    'Shoes',
    'Accessories',
    'Others',
  ];

  final List<String> _clothingSizes = ['XS', 'S', 'M', 'L', 'XL', 'XXL'];

  final List<String> _shoeSizes = [
    '36',
    '37',
    '38',
    '39',
    '40',
    '41',
    '42',
    '43',
    '44',
    '45',
  ];

  // Return size options based on the selected clothing category.
  List<String> _sizesForCategory(String category) {
    return category == 'Shoes' ? _shoeSizes : _clothingSizes;
  }

  Future<File?> _pickImage(ImageSource source) async {
    try {
      final XFile? image = await _picker.pickImage(
        source: source,
        imageQuality: 80,
      );

      if (image == null) return null;

      return File(image.path);
    } catch (e) {
      if (!mounted) return null;

      _showMessage('Unable to select image: $e');
      return null;
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }


  /// Regenerates only missing or invalid clothing embeddings.
  /// Existing clothing metadata and image files are preserved.
  Future<void> _repairMissingEmbeddings() async {
    if (_isRepairingEmbeddings) return;

    setState(() {
      _isRepairingEmbeddings = true;
    });

    int repaired = 0;
    int skippedMissingImage = 0;
    int failed = 0;
    int alreadyValid = 0;

    try {
      final snapshot = await _firestoreService.getClothes().first;

      for (final document in snapshot.docs) {
        final clothing = document.data();
        final existingEmbedding = clothing['embedding'];

        final bool hasValidEmbedding =
            existingEmbedding is List &&
                existingEmbedding.length == 1024 &&
                existingEmbedding.every(
                      (value) => value is num && value.toDouble().isFinite,
                );

        if (hasValidEmbedding) {
          alreadyValid++;
          continue;
        }

        final imagePath = clothing['imagePath']?.toString();

        if (imagePath == null ||
            imagePath.isEmpty ||
            !await File(imagePath).exists()) {
          skippedMissingImage++;
          continue;
        }

        try {
          final imageFile = File(imagePath);
          final embedding =
          await _embeddingService.generateEmbedding(imageFile);

          if (embedding.length != 1024 ||
              embedding.any((value) => !value.isFinite)) {
            throw StateError('Generated embedding is invalid.');
          }

          await _firestoreService.updateClothing(
            documentId: document.id,
            name: clothing['name']?.toString() ?? 'Unnamed Clothing',
            category: clothing['category']?.toString() ?? 'Others',
            colour: clothing['colour']?.toString() ?? '',
            size: clothing['size']?.toString() ?? '',
            style: clothing['style']?.toString() ?? '',
            imagePath: imagePath,
            embedding: embedding,
          );

          repaired++;
          debugPrint(
            '[WARDROBE REPAIR] Repaired embedding for '
                '${clothing['name'] ?? document.id}.',
          );
        } catch (e) {
          failed++;
          debugPrint(
            '[WARDROBE REPAIR] Failed for '
                '${clothing['name'] ?? document.id}: $e',
          );
        }
      }

      if (!mounted) return;

      _showMessage(
        'Embedding repair complete. '
            'Repaired: $repaired, already valid: $alreadyValid, '
            'missing image: $skippedMissingImage, failed: $failed.',
      );
    } catch (e) {
      if (mounted) {
        _showMessage('Unable to repair embeddings: $e');
      }
    } finally {
      if (mounted) {
        setState(() {
          _isRepairingEmbeddings = false;
        });
      }
    }
  }

  void _showImageSourceOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Add Clothing',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
            ListTile(
              leading: const Icon(
                Icons.photo_library_outlined,
                color: AppTheme.primary,
              ),
              title: const Text('Choose from Gallery'),
              onTap: () async {
                Navigator.pop(sheetContext);

                final image = await _pickImage(ImageSource.gallery);

                if (image != null && mounted) {
                  _showClothingForm(image);
                }
              },
            ),
            ListTile(
              leading: const Icon(
                Icons.camera_alt_outlined,
                color: AppTheme.primary,
              ),
              title: const Text('Take a Photo'),
              onTap: () async {
                Navigator.pop(sheetContext);

                final image = await _pickImage(ImageSource.camera);

                if (image != null && mounted) {
                  _showClothingForm(image);
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showClothingForm(File image) {
    _showClothingDetailsForm(image: image, isEditing: false);
  }

  void _showEditClothingForm({
    required String documentId,
    required Map<String, dynamic> clothing,
  }) {
    _showClothingDetailsForm(
      documentId: documentId,
      clothing: clothing,
      isEditing: true,
    );
  }

  void _showClothingDetailsForm({
    File? image,
    String? documentId,
    Map<String, dynamic>? clothing,
    required bool isEditing,
  }) {
    final nameController = TextEditingController(
      text: clothing?['name']?.toString() ?? '',
    );

    final colourController = TextEditingController(
      text: clothing?['colour']?.toString() ?? '',
    );

    final styleController = TextEditingController(
      text: clothing?['style']?.toString() ?? '',
    );

    String selectedCategory = _categories.contains(clothing?['category'])
        ? clothing!['category']
        : 'Top';

    final List<String> initialSizes = _sizesForCategory(selectedCategory);
    final String? existingSize = clothing?['size']?.toString();

    String selectedSize = selectedCategory == 'Accessories'
        ? ''
        : (existingSize != null && initialSizes.contains(existingSize)
        ? existingSize
        : (selectedCategory == 'Shoes' ? '38' : 'M'));

    File? selectedImage = image;
    bool isSaving = false;

    final String? existingImagePath = clothing?['imagePath']?.toString();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheetState) => Padding(
          padding: EdgeInsets.only(
            left: 24,
            right: 24,
            top: 24,
            bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 24,
          ),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  isEditing ? 'Edit Clothing' : 'Clothing Details',
                  style: const TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.primary,
                  ),
                ),
                const SizedBox(height: 20),

                Center(
                  child: Column(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: selectedImage != null
                            ? Image.file(
                          selectedImage!,
                          height: 180,
                          width: 160,
                          fit: BoxFit.cover,
                        )
                            : existingImagePath != null &&
                            File(existingImagePath).existsSync()
                            ? Image.file(
                          File(existingImagePath),
                          height: 180,
                          width: 160,
                          fit: BoxFit.cover,
                        )
                            : _imagePlaceholder(height: 180, width: 160),
                      ),
                      const SizedBox(height: 10),
                      TextButton.icon(
                        onPressed: isSaving
                            ? null
                            : () async {
                          final newImage = await _pickImage(
                            ImageSource.gallery,
                          );

                          if (newImage != null && sheetContext.mounted) {
                            setSheetState(() {
                              selectedImage = newImage;
                            });
                          }
                        },
                        icon: const Icon(Icons.image_outlined),
                        label: Text(
                          isEditing ? 'Change Image' : 'Select Image',
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                const Text('Clothing Name'),
                const SizedBox(height: 8),
                TextField(
                  controller: nameController,
                  enabled: !isSaving,
                  decoration: const InputDecoration(
                    hintText: 'e.g. White Oversized Shirt',
                    border: OutlineInputBorder(),
                  ),
                ),

                const SizedBox(height: 16),

                const Text('Category'),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: selectedCategory,
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                  ),
                  items: _categories.map((category) {
                    return DropdownMenuItem(
                      value: category,
                      child: Text(category),
                    );
                  }).toList(),
                  onChanged: isSaving
                      ? null
                      : (value) {
                    if (value != null) {
                      setSheetState(() {
                        selectedCategory = value;
                        if (value == 'Accessories') {
                          selectedSize = '';
                        } else {
                          selectedSize = value == 'Shoes' ? '38' : 'M';
                        }
                      });
                    }
                  },
                ),

                const SizedBox(height: 16),

                const Text('Colour'),
                const SizedBox(height: 8),
                TextField(
                  controller: colourController,
                  enabled: !isSaving,
                  decoration: const InputDecoration(
                    hintText: 'e.g. White, Black, Beige',
                    border: OutlineInputBorder(),
                  ),
                ),

                const SizedBox(height: 16),

                if (selectedCategory != 'Accessories') ...[
                  const Text('Size'),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    initialValue: selectedSize,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                    ),
                    items: _sizesForCategory(selectedCategory).map((size) {
                      return DropdownMenuItem<String>(
                        value: size,
                        child: Text(size),
                      );
                    }).toList(),
                    onChanged: isSaving
                        ? null
                        : (value) {
                      if (value != null) {
                        setSheetState(() {
                          selectedSize = value;
                        });
                      }
                    },
                  ),
                  const SizedBox(height: 16),
                ],

                const Text('Fashion Style (Optional)'),
                const SizedBox(height: 8),
                TextField(
                  controller: styleController,
                  enabled: !isSaving,
                  decoration: const InputDecoration(
                    hintText: 'e.g. Old Money, Minimalist',
                    border: OutlineInputBorder(),
                  ),
                ),

                const SizedBox(height: 24),

                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: isSaving
                        ? null
                        : () async {
                      if (nameController.text.trim().isEmpty ||
                          colourController.text.trim().isEmpty) {
                        ScaffoldMessenger.of(this.context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Please enter clothing name and colour.',
                            ),
                          ),
                        );
                        return;
                      }

                      if (selectedImage == null &&
                          (!isEditing ||
                              existingImagePath == null ||
                              !File(existingImagePath).existsSync())) {
                        ScaffoldMessenger.of(this.context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Please select a clothing image.',
                            ),
                          ),
                        );
                        return;
                      }

                      setSheetState(() {
                        isSaving = true;
                      });

                      String? newlySavedImagePath;

                      try {
                        List<double>? embedding;
                        String? imagePath = existingImagePath;

                        // Generate embedding and save image
                        // only when a new image is selected.
                        if (selectedImage != null) {
                          debugPrint('[WARDROBE] Starting embedding...');

                          embedding = await _embeddingService
                              .generateEmbedding(selectedImage!);

                          debugPrint(
                            '[WARDROBE] Embedding generated successfully!',
                          );

                          newlySavedImagePath = await _localImageService
                              .saveImage(
                            sourceImage: selectedImage!,
                            documentId: isEditing
                                ? documentId!
                                : DateTime.now()
                                .microsecondsSinceEpoch
                                .toString(),
                          );

                          imagePath = newlySavedImagePath;
                        }

                        if (isEditing) {
                          await _firestoreService.updateClothing(
                            documentId: documentId!,
                            name: nameController.text.trim(),
                            category: selectedCategory,
                            colour: colourController.text.trim(),
                            size: selectedSize,
                            style: styleController.text.trim(),
                            imagePath: imagePath,
                            embedding: embedding,
                          );

                          // Remove old local image after successful
                          // update, but only if it was replaced.
                          if (selectedImage != null &&
                              existingImagePath != null &&
                              existingImagePath != imagePath) {
                            await _localImageService.deleteImage(
                              existingImagePath,
                            );
                          }
                        } else {
                          debugPrint(
                            '========== SAVE CLOTHING DEBUG ==========',
                          );
                          debugPrint(
                            'Image path before Firestore: $imagePath',
                          );
                          debugPrint(
                            'Embedding length: ${embedding?.length}',
                          );

                          await _firestoreService.addClothing(
                            name: nameController.text.trim(),
                            category: selectedCategory,
                            colour: colourController.text.trim(),
                            size: selectedSize,
                            style: styleController.text.trim(),
                            imagePath: imagePath,
                            embedding: embedding,
                          );
                        }

                        if (!mounted || !sheetContext.mounted) {
                          return;
                        }

                        Navigator.pop(sheetContext);

                        _showMessage(
                          isEditing
                              ? 'Clothing updated and embedding generated!'
                              : 'Clothing saved and embedding generated!',
                        );
                      } catch (e) {
                        // Remove newly saved image if Firestore
                        // operation failed.
                        if (newlySavedImagePath != null) {
                          await _localImageService.deleteImage(
                            newlySavedImagePath,
                          );
                        }

                        if (!mounted || !sheetContext.mounted) {
                          return;
                        }

                        setSheetState(() {
                          isSaving = false;
                        });

                        ScaffoldMessenger.of(this.context).showSnackBar(
                          SnackBar(
                            content: Text('Unable to save clothing: $e'),
                          ),
                        );
                      }
                    },
                    child: isSaving
                        ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                        : Text(isEditing ? 'Update Clothing' : 'Save Clothing'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ).whenComplete(() {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        nameController.dispose();
        colourController.dispose();
        styleController.dispose();
      });
    });
  }

  Widget _imagePlaceholder({double? height, double? width}) {
    return Container(
      height: height,
      width: width,
      color: AppTheme.rose.withValues(alpha: 0.15),
      child: const Center(
        child: Icon(Icons.checkroom_outlined, size: 55, color: AppTheme.rose),
      ),
    );
  }

  Widget _buildClothingImage(Map<String, dynamic> clothing) {
    final imagePath = clothing['imagePath']?.toString();

    debugPrint('========== IMAGE DEBUG ==========');
    debugPrint('Clothing: ${clothing['name']}');
    debugPrint('Image path: $imagePath');

    if (imagePath != null && imagePath.isNotEmpty) {
      final imageFile = File(imagePath);
      final exists = imageFile.existsSync();

      debugPrint('Image file exists: $exists');

      if (exists) {
        return Image.file(
          imageFile,
          width: double.infinity,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) {
            debugPrint('Image display error: $error');
            return _imagePlaceholder();
          },
        );
      }
    }

    debugPrint('Image unavailable. Showing placeholder.');
    return _imagePlaceholder();
  }

  Future<void> _confirmDeleteClothing({
    required String documentId,
    required String clothingName,
    required Map<String, dynamic> clothing,
  }) async {
    final bool? shouldDelete = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Clothing?'),
        content: Text(
          'Are you sure you want to delete "$clothingName" from your wardrobe?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (shouldDelete != true) return;

    try {
      final imagePath = clothing['imagePath']?.toString();

      await _firestoreService.deleteClothing(documentId);

      await _localImageService.deleteImage(imagePath);

      if (!mounted) return;

      _showMessage('Clothing deleted successfully!');
    } catch (e) {
      _showMessage('Failed to delete clothing: $e');
    }
  }

  @override
  void dispose() {
    _embeddingService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        backgroundColor: AppTheme.primaryDark,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'MY WARDROBE',
          style: TextStyle(
            color: Colors.white,
            fontSize: 17,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.5,
          ),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Your Digital Wardrobe',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: AppTheme.primary,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Keep all your favourite pieces in one place.',
              style: TextStyle(color: AppTheme.grey),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _showImageSourceOptions,
                icon: const Icon(Icons.add),
                label: const Text('Add Clothing'),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _isRepairingEmbeddings
                    ? null
                    : _repairMissingEmbeddings,
                icon: _isRepairingEmbeddings
                    ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
                    : const Icon(Icons.auto_fix_high_outlined),
                label: Text(
                  _isRepairingEmbeddings
                      ? 'Repairing AI Embeddings...'
                      : 'Repair Missing AI Embeddings',
                ),
              ),
            ),
            const SizedBox(height: 24),
            Expanded(
              child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: _firestoreService.getClothes(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting &&
                      !snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (snapshot.hasError) {
                    return Center(
                      child: Text(
                        'Unable to load wardrobe data.\n${snapshot.error}',
                        textAlign: TextAlign.center,
                      ),
                    );
                  }

                  final clothes = snapshot.data?.docs ?? [];

                  if (clothes.isEmpty) {
                    return const Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.checkroom_outlined,
                            size: 65,
                            color: AppTheme.rose,
                          ),
                          SizedBox(height: 16),
                          Text(
                            'Your wardrobe is empty',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          SizedBox(height: 8),
                          Text(
                            'Start adding your favourite clothes!',
                            style: TextStyle(color: AppTheme.grey),
                          ),
                        ],
                      ),
                    );
                  }

                  return GridView.builder(
                    itemCount: clothes.length,
                    gridDelegate:
                    const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 14,
                      mainAxisSpacing: 14,
                      childAspectRatio: 0.68,
                    ),
                    itemBuilder: (context, index) {
                      final document = clothes[index];
                      final clothing = document.data();

                      return Container(
                        decoration: BoxDecoration(
                          color: AppTheme.card,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppTheme.beige),
                          boxShadow: [
                            BoxShadow(
                              color: AppTheme.primaryDark.withValues(
                                alpha: 0.05,
                              ),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: ClipRRect(
                                borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(16),
                                ),
                                child: SizedBox(
                                  width: double.infinity,
                                  child: _buildClothingImage(clothing),
                                ),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(10),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    clothing['name']?.toString() ??
                                        'Unnamed Clothing',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${clothing['category'] ?? '-'} • '
                                        '${clothing['colour'] ?? '-'}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppTheme.grey,
                                    ),
                                  ),
                                  Text(
                                    'Size: ${clothing['size'] ?? '-'}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppTheme.grey,
                                    ),
                                  ),
                                  if ((clothing['style'] ?? '')
                                      .toString()
                                      .isNotEmpty)
                                    Text(
                                      'Style: ${clothing['style']}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: AppTheme.grey,
                                      ),
                                    ),
                                  const SizedBox(height: 4),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.end,
                                    children: [
                                      TextButton.icon(
                                        onPressed: () {
                                          _showEditClothingForm(
                                            documentId: document.id,
                                            clothing: clothing,
                                          );
                                        },
                                        icon: const Icon(
                                          Icons.edit_outlined,
                                          size: 15,
                                        ),
                                        label: const Text('Edit'),
                                        style: TextButton.styleFrom(
                                          foregroundColor: AppTheme.primary,
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 5,
                                            vertical: 4,
                                          ),
                                          minimumSize: Size.zero,
                                          tapTargetSize:
                                          MaterialTapTargetSize.shrinkWrap,
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      TextButton.icon(
                                        onPressed: () {
                                          _confirmDeleteClothing(
                                            documentId: document.id,
                                            clothingName:
                                            clothing['name']?.toString() ??
                                                'this item',
                                            clothing: clothing,
                                          );
                                        },
                                        icon: const Icon(
                                          Icons.delete_outline,
                                          size: 15,
                                        ),
                                        label: const Text('Delete'),
                                        style: TextButton.styleFrom(
                                          foregroundColor: Colors.red,
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 5,
                                            vertical: 4,
                                          ),
                                          minimumSize: Size.zero,
                                          tapTargetSize:
                                          MaterialTapTargetSize.shrinkWrap,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
