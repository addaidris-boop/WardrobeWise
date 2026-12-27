import 'dart:io';

import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../services/firestore_service.dart';
import 'virtual_styling_screen.dart';

class OutfitScreen extends StatefulWidget {
  const OutfitScreen({super.key});

  @override
  State<OutfitScreen> createState() => _OutfitScreenState();
}

class _OutfitScreenState extends State<OutfitScreen> {
  final FirestoreService _firestoreService = FirestoreService();

  String _selectedStyle = 'All';

  final List<String> _styles = [
    'All',
    'Casual',
    'Old Money',
    'Elegant',
    'Streetwear',
    'Formal',
  ];

  String _normalise(String value) => value.trim().toLowerCase();

  bool _matchesStyle(Map<String, dynamic> clothing) {
    if (_selectedStyle == 'All') return true;

    final style = _normalise(clothing['style']?.toString() ?? '');

    return style.contains(_normalise(_selectedStyle));
  }

  bool _isTop(Map<String, dynamic> clothing) {
    final category = _normalise(clothing['category']?.toString() ?? '');

    return category.contains('top') ||
        category.contains('shirt') ||
        category.contains('blouse') ||
        category.contains('t-shirt') ||
        category.contains('tshirt');
  }

  bool _isBottom(Map<String, dynamic> clothing) {
    final category = _normalise(clothing['category']?.toString() ?? '');

    return category.contains('bottom') ||
        category.contains('pants') ||
        category.contains('trouser') ||
        category.contains('jeans') ||
        category.contains('skirt') ||
        category.contains('shorts');
  }

  bool _isDress(Map<String, dynamic> clothing) {
    final category = _normalise(clothing['category']?.toString() ?? '');

    return category.contains('dress') || category.contains('jumpsuit');
  }

  void _openVirtualStyling() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const VirtualStylingScreen()),
    );
  }

  // ==========================================
  // CLOTHING IMAGE
  // ==========================================

  Widget _buildClothingImage(
    Map<String, dynamic> clothing, {
    double height = 75,
    double? width,
  }) {
    final imagePath = clothing['imagePath']?.toString();

    Widget fallback() {
      return Container(
        height: height,
        width: width,
        color: AppTheme.beige,
        alignment: Alignment.center,
        child: const Icon(
          Icons.checkroom_outlined,
          size: 35,
          color: AppTheme.burgundy,
        ),
      );
    }

    if (imagePath == null || imagePath.isEmpty) {
      return fallback();
    }

    final imageFile = File(imagePath);

    if (!imageFile.existsSync()) {
      return fallback();
    }

    return Image.file(
      imageFile,
      height: height,
      width: width,
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) {
        return fallback();
      },
    );
  }

  // ==========================================
  // VIRTUAL STYLING CARD
  // ==========================================

  Widget _buildVirtualStylingCard() {
    return GestureDetector(
      onTap: _openVirtualStyling,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(19),
        decoration: BoxDecoration(
          color: AppTheme.primaryDark,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppTheme.gold, width: 1.2),
          boxShadow: [
            BoxShadow(
              color: AppTheme.primaryDark.withValues(alpha: 0.12),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 55,
              height: 55,
              decoration: BoxDecoration(
                color: AppTheme.burgundy,
                borderRadius: BorderRadius.circular(15),
              ),
              child: const Icon(
                Icons.checkroom_outlined,
                color: Colors.white,
                size: 30,
              ),
            ),
            const SizedBox(width: 14),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Virtual Outfit Styling',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  SizedBox(height: 5),
                  Text(
                    'Mix and match your wardrobe pieces.',
                    style: TextStyle(fontSize: 11, color: Color(0xFFE9E2D5)),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.arrow_forward_ios_rounded,
              size: 17,
              color: AppTheme.gold,
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // FASHION STYLE SELECTOR
  // ==========================================

  Widget _buildStyleSelector() {
    return SizedBox(
      height: 45,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _styles.length,
        separatorBuilder: (_, _) => const SizedBox(width: 9),
        itemBuilder: (context, index) {
          final style = _styles[index];
          final isSelected = _selectedStyle == style;

          return ChoiceChip(
            label: Text(style),
            selected: isSelected,
            onSelected: (_) {
              setState(() {
                _selectedStyle = style;
              });
            },
            selectedColor: AppTheme.burgundy,
            backgroundColor: Colors.white,
            labelStyle: TextStyle(
              color: isSelected ? Colors.white : AppTheme.primaryDark,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
            side: BorderSide(
              color: isSelected ? AppTheme.burgundy : AppTheme.gold,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(22),
            ),
          );
        },
      ),
    );
  }

  // ==========================================
  // CLOTHING DETAILS CARD
  // ==========================================

  Widget _buildClothingDetails(Map<String, dynamic> clothing) {
    final name = clothing['name']?.toString() ?? 'Unnamed clothing';
    final category = clothing['category']?.toString() ?? '-';
    final colour = clothing['colour']?.toString() ?? '-';
    final style = clothing['style']?.toString() ?? '-';

    return Container(
      width: 145,
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.beige),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryDark.withValues(alpha: 0.05),
            blurRadius: 7,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(11),
            child: SizedBox(
              height: 75,
              width: double.infinity,
              child: _buildClothingImage(clothing),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              color: AppTheme.primaryDark,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            '$category • $colour',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: AppTheme.grey, fontSize: 11),
          ),
          const SizedBox(height: 3),
          Text(
            'Style: $style',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: AppTheme.grey, fontSize: 11),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // OUTFIT COMBINATION
  // ==========================================

  Widget _buildOutfitPair(
    Map<String, dynamic> top,
    Map<String, dynamic> bottom,
    int index,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 15),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.beige),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryDark.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.auto_awesome,
                color: AppTheme.burgundy,
                size: 19,
              ),
              const SizedBox(width: 8),
              Text(
                'Outfit Combination ${index + 1}',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppTheme.primaryDark,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(child: _buildClothingDetails(top)),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 8),
                child: Icon(
                  Icons.add_circle,
                  color: AppTheme.burgundy,
                  size: 22,
                ),
              ),
              Expanded(child: _buildClothingDetails(bottom)),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            'Suggested combination from your wardrobe',
            style: TextStyle(color: AppTheme.grey, fontSize: 11),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // DRESS SUGGESTION
  // ==========================================

  Widget _buildDressSuggestion(Map<String, dynamic> dress) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.beige),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              width: 55,
              height: 55,
              child: _buildClothingImage(dress, height: 55, width: 55),
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  dress['name']?.toString() ?? 'Unnamed dress',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppTheme.primaryDark,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${dress['colour'] ?? '-'} • '
                  '${dress['style'] ?? '-'}',
                  style: const TextStyle(color: AppTheme.grey, fontSize: 12),
                ),
              ],
            ),
          ),
          const Icon(Icons.auto_awesome, color: AppTheme.gold),
        ],
      ),
    );
  }

  // ==========================================
  // EMPTY STATE
  // ==========================================

  Widget _buildEmptyState(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(25),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.beige),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.checkroom_outlined,
            size: 45,
            color: AppTheme.burgundy,
          ),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppTheme.grey,
              fontSize: 13,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // MAIN SCREEN
  // ==========================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        backgroundColor: AppTheme.primaryDark,
        foregroundColor: Colors.white,
        elevation: 0,
        automaticallyImplyLeading: false,
        title: const Text(
          'OUTFIT STYLING',
          style: TextStyle(
            color: Colors.white,
            fontSize: 17,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.5,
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
              return const Center(
                child: CircularProgressIndicator(color: AppTheme.burgundy),
              );
            }

            final allClothes =
                snapshot.data?.docs.map((doc) => doc.data()).toList() ?? [];

            final clothes = allClothes.where(_matchesStyle).toList();

            final tops = clothes.where(_isTop).toList();
            final bottoms = clothes.where(_isBottom).toList();
            final dresses = clothes.where(_isDress).toList();

            final pairCount = tops.length * bottoms.length;

            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(22, 22, 22, 30),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'YOUR PERSONAL STYLIST',
                    style: TextStyle(
                      fontSize: 10,
                      letterSpacing: 2,
                      color: AppTheme.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),

                  const SizedBox(height: 12),

                  const Text(
                    'Discover Your Style',
                    style: TextStyle(
                      fontSize: 27,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.burgundy,
                    ),
                  ),

                  const SizedBox(height: 8),

                  const Text(
                    'Create outfit ideas using clothes you already '
                    'have in your wardrobe.',
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.6,
                      color: AppTheme.grey,
                    ),
                  ),

                  const SizedBox(height: 22),

                  _buildVirtualStylingCard(),

                  const SizedBox(height: 28),

                  const Text(
                    'Choose Your Fashion Style',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.primaryDark,
                    ),
                  ),

                  const SizedBox(height: 12),

                  _buildStyleSelector(),

                  const SizedBox(height: 28),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Your Wardrobe Items',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.primaryDark,
                        ),
                      ),
                      Text(
                        '${clothes.length} items',
                        style: const TextStyle(
                          color: AppTheme.burgundy,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 13),

                  if (clothes.isEmpty)
                    _buildEmptyState(
                      allClothes.isEmpty
                          ? 'Your wardrobe is empty. Add some clothing '
                                'items first to get outfit recommendations.'
                          : 'No clothing items match this style yet. '
                                'Try another fashion style.',
                    )
                  else
                    SizedBox(
                      height: 190,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: clothes.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 12),
                        itemBuilder: (context, index) {
                          return _buildClothingDetails(clothes[index]);
                        },
                      ),
                    ),

                  const SizedBox(height: 30),

                  const Text(
                    'Outfit Recommendations',
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.burgundy,
                    ),
                  ),

                  const SizedBox(height: 7),

                  const Text(
                    'Mix and match items from your wardrobe.',
                    style: TextStyle(fontSize: 12, color: AppTheme.grey),
                  ),

                  const SizedBox(height: 15),

                  if (pairCount == 0 && dresses.isEmpty)
                    _buildEmptyState(
                      'Add at least one top and one bottom, or a dress, '
                      'to see outfit combinations here.',
                    )
                  else ...[
                    ...List.generate(pairCount > 8 ? 8 : pairCount, (index) {
                      final topIndex = index ~/ bottoms.length;
                      final bottomIndex = index % bottoms.length;

                      return _buildOutfitPair(
                        tops[topIndex],
                        bottoms[bottomIndex],
                        index,
                      );
                    }),

                    if (dresses.isNotEmpty) ...[
                      const SizedBox(height: 8),

                      const Text(
                        'Dress Outfit Ideas',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.primaryDark,
                        ),
                      ),

                      const SizedBox(height: 12),

                      ...dresses.map(_buildDressSuggestion),
                    ],
                  ],

                  const SizedBox(height: 15),

                  const Text(
                    'Note: Recommendations are based on the clothing '
                    'category and fashion style saved in your wardrobe.',
                    style: TextStyle(
                      color: AppTheme.grey,
                      fontSize: 11,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
