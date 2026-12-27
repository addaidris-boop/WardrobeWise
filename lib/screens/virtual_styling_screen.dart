import 'dart:io';

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../services/firestore_service.dart';
import '../theme/app_theme.dart';

class VirtualStylingScreen extends StatefulWidget {
  const VirtualStylingScreen({super.key});

  @override
  State<VirtualStylingScreen> createState() => _VirtualStylingScreenState();
}

class _VirtualStylingScreenState extends State<VirtualStylingScreen> {
  // Shared WardrobeWise theme colours
  static const Color ivory = AppTheme.background;
  static const Color olive = AppTheme.primary;
  static const Color oliveDark = AppTheme.primaryDark;
  static const Color burgundy = AppTheme.burgundy;
  static const Color softBlack = AppTheme.text;
  static const Color beige = AppTheme.beige;
  static const Color gold = AppTheme.gold;

  final FirestoreService _firestoreService = FirestoreService();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  String get _userId {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      throw StateError('Please sign in to access your wardrobe.');
    }
    return user.uid;
  }

  final Set<String> _selectedItems = {};

  // Keep the scroll position stable when the screen rebuilds after selection.
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _outfitNameController = TextEditingController();

  bool _isSaving = false;
  String _selectedOutfitName = '';

  // Display and sort all wardrobe items under the seven main categories.
  // Legacy values such as Pants, Blazer, Cardigan and Outerwear are handled
  // here without changing the original Firestore documents.
  static const List<String> _categoryOrder = [
    'Top',
    'Bottom',
    'Skirt',
    'Dress',
    'Shoes',
    'Accessories',
    'Others',
  ];

  String _categoryForItem(Map<String, dynamic> clothing) {
    final category = (clothing['category'] ?? '')
        .toString()
        .trim()
        .toLowerCase();
    final name = (clothing['name'] ?? '').toString().trim().toLowerCase();

    if (category == 'top' ||
        category == 'blazer' ||
        category == 'cardigan' ||
        category.contains('shirt') ||
        category.contains('blouse') ||
        category.contains('sweater') ||
        category.contains('turtleneck')) {
      return 'Top';
    }

    if (category == 'skirt' || category.contains('skirt')) {
      return 'Skirt';
    }

    if (category == 'dress' ||
        category.contains('dress') ||
        category.contains('jumpsuit')) {
      return 'Dress';
    }

    if (category == 'bottom' ||
        category == 'pants' ||
        category.contains('trouser') ||
        category.contains('jeans') ||
        category.contains('shorts')) {
      return 'Bottom';
    }

    if (category == 'shoes' ||
        category.contains('footwear') ||
        category.contains('sandal') ||
        category.contains('heel') ||
        category.contains('sneaker') ||
        category.contains('boot') ||
        category.contains('loafer')) {
      return 'Shoes';
    }

    if (category == 'accessories' ||
        category == 'accessory' ||
        category.contains('bag') ||
        category.contains('hat') ||
        category.contains('watch') ||
        category.contains('belt') ||
        category.contains('jewellery') ||
        category.contains('jewelry') ||
        category.contains('scarf')) {
      return 'Accessories';
    }

    // Older versions stored cardigans and outerwear under "Outerwear".
    if (category == 'outerwear' &&
        (name.contains('cardigan') || name.contains('blazer'))) {
      return 'Top';
    }

    if (category == 'others' ||
        category == 'outerwear' ||
        category.contains('jacket') ||
        category.contains('coat')) {
      return 'Others';
    }

    return 'Others';
  }

  IconData _getCategoryIcon(String category) {
    switch (category) {
      case 'Top':
        return Icons.checkroom_outlined;
      case 'Bottom':
        return Icons.dry_cleaning_outlined;
      case 'Skirt':
        return Icons.woman_outlined;
      case 'Dress':
        return Icons.woman_outlined;
      case 'Shoes':
        return Icons.shopping_bag_outlined;
      case 'Accessories':
        return Icons.watch_outlined;
      default:
        return Icons.checkroom_outlined;
    }
  }

  Widget _buildClothingImage(
      Map<String, dynamic> clothing, {
        double size = 75,
      }) {
    final imagePath = clothing['imagePath']?.toString() ?? '';
    final category = clothing['category']?.toString() ?? '';

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: beige.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(13),
      ),
      clipBehavior: Clip.antiAlias,
      child: imagePath.isNotEmpty && File(imagePath).existsSync()
          ? Image.file(
        File(imagePath),
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) =>
            Icon(_getCategoryIcon(category), color: gold, size: 30),
      )
          : Icon(_getCategoryIcon(category), color: gold, size: 30),
    );
  }

  Widget _buildSectionTitle(String title, String subtitle) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w600,
            color: softBlack,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          subtitle,
          style: const TextStyle(fontSize: 12, color: Colors.black54),
        ),
      ],
    );
  }

  Widget _buildClothingCard(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final clothing = doc.data();

    final name = clothing['name']?.toString() ?? 'Unnamed item';
    final category = _categoryForItem(clothing);
    final colour = clothing['colour']?.toString() ?? '-';

    final isSelected = _selectedItems.contains(doc.id);

    return GestureDetector(
      onTap: () {
        setState(() {
          if (isSelected) {
            _selectedItems.remove(doc.id);
          } else {
            _selectedItems.add(doc.id);
          }
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isSelected ? beige.withValues(alpha: 0.55) : Colors.white,
          borderRadius: BorderRadius.circular(17),
          border: Border.all(
            color: isSelected ? burgundy : beige,
            width: isSelected ? 1.8 : 1,
          ),
        ),
        child: Row(
          children: [
            _buildClothingImage(clothing, size: 65),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      color: softBlack,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    '$category • $colour',
                    style: const TextStyle(fontSize: 12, color: Colors.black54),
                  ),
                ],
              ),
            ),
            Icon(
              isSelected ? Icons.check_circle : Icons.circle_outlined,
              color: isSelected ? burgundy : Colors.grey,
              size: 23,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPreview(
      List<QueryDocumentSnapshot<Map<String, dynamic>>> clothes,
      ) {
    final selected = clothes
        .where((doc) => _selectedItems.contains(doc.id))
        .toList();

    if (selected.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(28),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: beige),
        ),
        child: const Column(
          children: [
            Icon(Icons.style_outlined, size: 42, color: gold),
            SizedBox(height: 12),
            Text(
              'Your Outfit Preview',
              style: TextStyle(fontWeight: FontWeight.w600, color: softBlack),
            ),
            SizedBox(height: 6),
            Text(
              'Select clothing items above to create your outfit.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.black54, fontSize: 12),
            ),
          ],
        ),
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: beige.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: beige),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.auto_awesome, color: burgundy, size: 19),
              SizedBox(width: 8),
              Text(
                'YOUR OUTFIT COMBINATION',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                  letterSpacing: 1,
                  color: softBlack,
                ),
              ),
            ],
          ),
          const SizedBox(height: 15),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: selected.map((doc) {
              return SizedBox(
                width: 105,
                child: Column(
                  children: [
                    Stack(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(13),
                          child: _buildClothingImage(doc.data(), size: 105),
                        ),
                        Positioned(
                          top: 4,
                          right: 4,
                          child: GestureDetector(
                            onTap: () {
                              setState(() {
                                _selectedItems.remove(doc.id);
                              });
                            },
                            child: Container(
                              padding: const EdgeInsets.all(4),
                              decoration: const BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.close,
                                size: 15,
                                color: burgundy,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 7),
                    Text(
                      doc.data()['name']?.toString() ?? 'Clothing',
                      maxLines: 2,
                      textAlign: TextAlign.center,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: softBlack,
                      ),
                    ),
                    Text(
                      doc.data()['category']?.toString() ?? '-',
                      style: const TextStyle(
                        fontSize: 10,
                        color: Colors.black54,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 15),
          Text(
            '${selected.length} clothing items selected',
            style: const TextStyle(fontSize: 12, color: Colors.black54),
          ),
        ],
      ),
    );
  }

  Future<void> _saveOutfit(
      List<QueryDocumentSnapshot<Map<String, dynamic>>> clothes,
      ) async {
    if (_selectedOutfitName.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter an outfit name before saving.'),
          backgroundColor: burgundy,
        ),
      );
      return;
    }

    if (_selectedItems.isEmpty) return;

    final selected = clothes
        .where((doc) => _selectedItems.contains(doc.id))
        .toList();

    if (selected.isEmpty) return;

    setState(() => _isSaving = true);

    try {
      await _firestoreService.saveOutfit(
        name: _selectedOutfitName.trim(),
        clothingIds: selected.map((doc) => doc.id).toList(),
        clothingNames: selected
            .map((doc) => doc.data()['name']?.toString() ?? 'Clothing')
            .toList(),
        categories: selected
            .map((doc) => doc.data()['category']?.toString() ?? '')
            .toList(),
        colours: selected
            .map((doc) => doc.data()['colour']?.toString() ?? '')
            .toList(),
      );

      if (!mounted) return;

      setState(() {
        _selectedItems.clear();
        _selectedOutfitName = '';
        _outfitNameController.clear();
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Outfit saved successfully!'),
          backgroundColor: olive,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to save outfit: $e'),
          backgroundColor: burgundy,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Future<List<Map<String, dynamic>>> _loadSavedClothing(
      List<dynamic> clothingIds,
      ) async {
    final results = <Map<String, dynamic>>[];

    for (final id in clothingIds) {
      final doc = await _firestore
          .collection('clothes')
          .doc(id.toString())
          .get();

      if (doc.exists && doc.data()?['userId'] == _userId) {
        results.add(doc.data()!);
      }
    }

    return results;
  }

  Widget _buildSavedOutfits() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _firestore
          .collection('saved_outfits')
          .where('userId', isEqualTo: _userId)
          .orderBy('createdAt', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Text(
            'Unable to load saved outfits.',
            style: TextStyle(color: burgundy),
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator(color: olive));
        }

        final outfits = snapshot.data?.docs ?? [];

        if (outfits.isEmpty) {
          return Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(15),
            ),
            child: const Text(
              'Your saved outfits will appear here.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.black54),
            ),
          );
        }

        return Column(
          children: outfits.map((doc) {
            final outfit = doc.data();
            final names = List<String>.from(outfit['clothingNames'] ?? []);
            final ids = List<dynamic>.from(outfit['clothingIds'] ?? []);

            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: beige),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          outfit['name']?.toString() ?? 'My Outfit',
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                            color: softBlack,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Delete outfit',
                        onPressed: () async {
                          try {
                            await _firestoreService.deleteSavedOutfit(doc.id);
                          } catch (e) {
                            if (!mounted) return;

                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Unable to delete outfit: $e'),
                              ),
                            );
                          }
                        },
                        icon: const Icon(Icons.delete_outline, color: burgundy),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    names.join(', '),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11, color: Colors.black54),
                  ),
                  const SizedBox(height: 12),
                  FutureBuilder<List<Map<String, dynamic>>>(
                    future: _loadSavedClothing(ids),
                    builder: (context, imageSnapshot) {
                      if (imageSnapshot.connectionState ==
                          ConnectionState.waiting) {
                        return const SizedBox(
                          height: 55,
                          child: Center(
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: olive,
                            ),
                          ),
                        );
                      }

                      final items = imageSnapshot.data ?? [];

                      if (items.isEmpty) {
                        return const Text(
                          'Clothing images are unavailable.',
                          style: TextStyle(fontSize: 11, color: Colors.black45),
                        );
                      }

                      return SizedBox(
                        height: 85,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: items.length,
                          separatorBuilder: (_, __) => const SizedBox(width: 9),
                          itemBuilder: (context, index) {
                            return _buildClothingImage(items[index], size: 80);
                          },
                        ),
                      );
                    },
                  ),
                ],
              ),
            );
          }).toList(),
        );
      },
    );
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _outfitNameController.dispose();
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
        title: const Text(
          'VIRTUAL OUTFIT STYLING',
          style: TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SafeArea(
        child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: _firestore
              .collection('clothes')
              .where('userId', isEqualTo: _userId)
              .orderBy('createdAt', descending: true)
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return const Center(
                child: Text('Unable to load wardrobe items.'),
              );
            }

            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(color: olive),
              );
            }

            final clothes = snapshot.data?.docs ?? [];

            return SingleChildScrollView(
              key: const PageStorageKey<String>('virtual_styling_scroll'),
              controller: _scrollController,
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 35),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'STYLE IT YOUR WAY',
                    style: TextStyle(
                      fontSize: 10,
                      letterSpacing: 2,
                      color: burgundy,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Create Your Outfit',
                    style: TextStyle(
                      fontSize: 27,
                      fontWeight: FontWeight.w600,
                      color: softBlack,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Select pieces from your wardrobe and create '
                        'a combination that expresses your style.',
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.6,
                      color: Colors.black54,
                    ),
                  ),
                  const SizedBox(height: 25),

                  _buildSectionTitle(
                    'Select Your Clothing',
                    'Tap the items you want to combine.',
                  ),
                  const SizedBox(height: 13),

                  if (clothes.isEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(25),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Column(
                        children: [
                          Icon(Icons.checkroom_outlined, size: 40, color: gold),
                          SizedBox(height: 12),
                          Text(
                            'Your wardrobe is empty.',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: softBlack,
                            ),
                          ),
                          SizedBox(height: 5),
                          Text(
                            'Add clothing items before creating an outfit.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.black54,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    ..._categoryOrder.map((category) {
                      final categoryItems = clothes.where((doc) {
                        return _categoryForItem(doc.data()) == category;
                      }).toList();

                      if (categoryItems.isEmpty) {
                        return const SizedBox.shrink();
                      }

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(
                                left: 2,
                                bottom: 9,
                                top: 4,
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    _getCategoryIcon(category),
                                    size: 18,
                                    color: burgundy,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    category.toUpperCase(),
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: 1.1,
                                      color: oliveDark,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    '(${categoryItems.length})',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: Colors.black45,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            ...categoryItems.map(
                                  (doc) => Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: _buildClothingCard(doc),
                              ),
                            ),
                          ],
                        ),
                      );
                    }),

                  const SizedBox(height: 25),

                  _buildSectionTitle(
                    'Outfit Name *',
                    'Enter a name for your outfit before saving.',
                  ),
                  const SizedBox(height: 12),

                  TextFormField(
                    key: const ValueKey('outfit_name_field'),
                    controller: _outfitNameController,
                    textCapitalization: TextCapitalization.words,
                    onChanged: (value) {
                      // Update the value without rebuilding the whole screen.
                      _selectedOutfitName = value;
                    },
                    decoration: InputDecoration(
                      hintText: 'Example: Casual University Look',
                      helperText: 'Required field',
                      filled: true,
                      fillColor: Colors.white,
                      prefixIcon: const Icon(Icons.edit_outlined, color: olive),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: beige),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: beige),
                      ),
                    ),
                  ),

                  const SizedBox(height: 25),

                  _buildSectionTitle(
                    'Outfit Preview',
                    'Review your selected clothing combination.',
                  ),
                  const SizedBox(height: 13),

                  _buildPreview(clothes),

                  const SizedBox(height: 18),

                  SizedBox(
                    width: double.infinity,
                    height: 55,
                    child: ElevatedButton.icon(
                      onPressed: _isSaving || _selectedItems.isEmpty
                          ? null
                          : () {
                        if (_outfitNameController.text.trim().isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Please enter an outfit name before saving.',
                              ),
                              backgroundColor: burgundy,
                            ),
                          );
                          return;
                        }
                        _selectedOutfitName = _outfitNameController.text
                            .trim();
                        _saveOutfit(clothes);
                      },
                      icon: _isSaving
                          ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                          : const Icon(Icons.bookmark_outline),
                      label: Text(_isSaving ? 'Saving...' : 'Save My Outfit'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: olive,
                        foregroundColor: Colors.white,
                        disabledBackgroundColor: Colors.grey,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(15),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 32),

                  _buildSectionTitle(
                    'My Saved Outfits',
                    'Your previously saved combinations.',
                  ),
                  const SizedBox(height: 13),

                  _buildSavedOutfits(),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
