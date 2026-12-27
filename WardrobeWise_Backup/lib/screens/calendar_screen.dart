import 'dart:io';

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../theme/app_theme.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  final TextEditingController _notesController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  static const List<String> _categoryOrder = [
    'Top',
    'Bottom',
    'Skirt',
    'Dress',
    'Shoes',
    'Accessories',
    'Others',
  ];

  DateTime _selectedDate = DateTime.now();

  final Set<String> _selectedClothingIds = {};

  bool _isSaving = false;

  CollectionReference<Map<String, dynamic>> get _clothesCollection =>
      _firestore.collection('clothes');

  CollectionReference<Map<String, dynamic>> get _plansCollection =>
      _firestore.collection('outfit_plans');

  @override
  void dispose() {
    _notesController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  // ==========================================
  // DATE FORMAT
  // ==========================================

  String _formatDate(DateTime date) {
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];

    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  // ==========================================
  // CHOOSE DATE
  // ==========================================

  Future<void> _chooseDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppTheme.burgundy,
              onPrimary: Colors.white,
              surface: AppTheme.background,
              onSurface: AppTheme.primaryDark,
            ),
            datePickerTheme: const DatePickerThemeData(
              backgroundColor: AppTheme.background,
              headerBackgroundColor: AppTheme.primaryDark,
              headerForegroundColor: Colors.white,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        _selectedDate = DateTime(picked.year, picked.month, picked.day);
      });
    }
  }

  // ==========================================
  // SAVE OUTFIT PLAN
  // ==========================================

  Future<void> _savePlan(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> clothes,
  ) async {
    if (_selectedClothingIds.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select at least one clothing item.'),
        ),
      );
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      final selectedClothes = clothes
          .where((doc) => _selectedClothingIds.contains(doc.id))
          .toList();

      final clothingNames = selectedClothes.map((doc) {
        return doc.data()['name']?.toString() ?? 'Unnamed clothing';
      }).toList();

      await _plansCollection.add({
        'plannedDate': Timestamp.fromDate(_selectedDate),
        'clothingIds': selectedClothes.map((doc) => doc.id).toList(),
        'clothingNames': clothingNames,
        'notes': _notesController.text.trim(),
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;

      setState(() {
        _selectedClothingIds.clear();
        _notesController.clear();
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Outfit plan saved successfully!'),
          backgroundColor: AppTheme.primaryDark,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Unable to save outfit plan: $e')));
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  // ==========================================
  // DELETE OUTFIT PLAN
  // ==========================================

  Future<void> _deletePlan(String documentId) async {
    try {
      await _plansCollection.doc(documentId).delete();

      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Outfit plan deleted.')));
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Unable to delete plan: $e')));
    }
  }

  // ==========================================
  // SECTION TITLE
  // ==========================================

  Widget _sectionTitle(String title, String subtitle) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: AppTheme.primaryDark,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          subtitle,
          style: const TextStyle(fontSize: 12, color: AppTheme.grey),
        ),
      ],
    );
  }

  // ==========================================
  // DATE CARD
  // ==========================================

  Widget _buildDateCard() {
    return InkWell(
      onTap: _chooseDate,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: AppTheme.primary,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppTheme.gold, width: 1.2),
          boxShadow: [
            BoxShadow(
              color: AppTheme.primaryDark.withValues(alpha: 0.10),
              blurRadius: 9,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: AppTheme.burgundy,
                borderRadius: BorderRadius.circular(13),
              ),
              child: const Icon(
                Icons.calendar_month_outlined,
                color: Colors.white,
                size: 25,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Selected Date',
                    style: TextStyle(fontSize: 11, color: Color(0xFFE9E2D5)),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    _formatDate(_selectedDate),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.edit_calendar_outlined, color: AppTheme.gold),
          ],
        ),
      ),
    );
  }

  // ==========================================
  String _displayCategory(Map<String, dynamic> data) {
    final category = (data['category'] ?? '').toString().trim().toLowerCase();
    final name = (data['name'] ?? '').toString().trim().toLowerCase();

    if (category == 'top' || category == 'blazer' || category == 'cardigan') {
      return 'Top';
    }
    if (category == 'bottom' ||
        category == 'pants' ||
        category.contains('trouser') ||
        category.contains('jeans') ||
        category.contains('short')) {
      return 'Bottom';
    }
    if (category == 'skirt' || category.contains('skirt')) return 'Skirt';
    if (category == 'dress' || category.contains('dress')) return 'Dress';
    if (category == 'shoes' ||
        category.contains('shoe') ||
        category.contains('footwear')) {
      return 'Shoes';
    }
    if (category == 'accessories' ||
        category == 'accessory' ||
        category.contains('bag') ||
        category.contains('belt') ||
        category.contains('scarf') ||
        category.contains('watch') ||
        category.contains('hat')) {
      return 'Accessories';
    }
    if (category == 'outerwear' &&
        (name.contains('cardigan') || name.contains('blazer'))) {
      return 'Top';
    }
    return 'Others';
  }

  IconData _categoryIcon(String category) {
    switch (category) {
      case 'Top':
        return Icons.checkroom_outlined;
      case 'Bottom':
        return Icons.dry_cleaning_outlined;
      case 'Skirt':
      case 'Dress':
        return Icons.woman_outlined;
      case 'Shoes':
        return Icons.shopping_bag_outlined;
      case 'Accessories':
        return Icons.watch_outlined;
      default:
        return Icons.category_outlined;
    }
  }

  Widget _clothingThumbnail(Map<String, dynamic> data) {
    final path = (data['imagePath'] ?? '').toString();
    final hasImage = path.isNotEmpty && File(path).existsSync();

    return Container(
      width: 54,
      height: 54,
      decoration: BoxDecoration(
        color: AppTheme.beige,
        borderRadius: BorderRadius.circular(12),
      ),
      clipBehavior: Clip.antiAlias,
      child: hasImage
          ? Image.file(
              File(path),
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => const Icon(
                Icons.checkroom_outlined,
                color: AppTheme.burgundy,
              ),
            )
          : const Icon(Icons.checkroom_outlined, color: AppTheme.burgundy),
    );
  }

  // CLOTHING SELECTOR
  // ==========================================

  Widget _buildClothingSelector(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> clothes,
  ) {
    if (clothes.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(17),
          border: Border.all(color: AppTheme.beige),
        ),
        child: const Column(
          children: [
            Icon(Icons.checkroom_outlined, size: 40, color: AppTheme.burgundy),
            SizedBox(height: 10),
            Text(
              'Your wardrobe is empty.',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: AppTheme.primaryDark,
              ),
            ),
            SizedBox(height: 5),
            Text(
              'Add clothing items in Digital Wardrobe first.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: AppTheme.grey),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: _categoryOrder.map((category) {
        final items = clothes.where((doc) {
          return _displayCategory(doc.data()) == category;
        }).toList();

        if (items.isEmpty) return const SizedBox.shrink();

        return Padding(
          padding: const EdgeInsets.only(bottom: 15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(left: 3, bottom: 8, top: 3),
                child: Row(
                  children: [
                    Icon(
                      _categoryIcon(category),
                      size: 17,
                      color: AppTheme.burgundy,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      category.toUpperCase(),
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1,
                        color: AppTheme.primaryDark,
                      ),
                    ),
                    const SizedBox(width: 7),
                    Text(
                      '(${items.length})',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppTheme.grey,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppTheme.beige),
                ),
                child: Column(
                  children: items.map((doc) {
                    final data = doc.data();
                    final name = data['name']?.toString() ?? 'Unnamed clothing';
                    final colour = data['colour']?.toString() ?? '-';
                    final isSelected = _selectedClothingIds.contains(doc.id);

                    return CheckboxListTile(
                      key: ValueKey('planner_${doc.id}'),
                      value: isSelected,
                      activeColor: AppTheme.burgundy,
                      checkColor: Colors.white,
                      controlAffinity: ListTileControlAffinity.leading,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      secondary: _clothingThumbnail(data),
                      title: Text(
                        name,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.primaryDark,
                        ),
                      ),
                      subtitle: Text(
                        '$category • $colour',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppTheme.grey,
                        ),
                      ),
                      onChanged: (value) {
                        setState(() {
                          if (value == true) {
                            _selectedClothingIds.add(doc.id);
                          } else {
                            _selectedClothingIds.remove(doc.id);
                          }
                        });
                      },
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  // ==========================================
  // NOTES FIELD
  // ==========================================

  Widget _buildNotesField() {
    return TextField(
      controller: _notesController,
      maxLines: 3,
      decoration: InputDecoration(
        hintText: 'Example: Dinner with friends, university event...',
        hintStyle: const TextStyle(fontSize: 12, color: AppTheme.grey),
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.all(15),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppTheme.beige),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppTheme.beige),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppTheme.burgundy, width: 1.8),
        ),
      ),
    );
  }

  // ==========================================
  // SAVE BUTTON
  // ==========================================

  Widget _buildSaveButton(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> clothes,
  ) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton.icon(
        onPressed: _isSaving ? null : () => _savePlan(clothes),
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
        label: Text(
          _isSaving ? 'Saving...' : 'Save Outfit Plan',
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: AppTheme.burgundy,
          foregroundColor: Colors.white,
          disabledBackgroundColor: AppTheme.grey,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(13),
          ),
        ),
      ),
    );
  }

  // ==========================================
  // SAVED OUTFIT PLANS
  // ==========================================

  Widget _buildSavedPlans() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _plansCollection
          .orderBy('plannedDate', descending: false)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Text(
            'Unable to load saved plans. Check Firestore permissions.',
            style: TextStyle(color: AppTheme.burgundy, fontSize: 12),
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(color: AppTheme.burgundy),
          );
        }

        final plans = snapshot.data?.docs ?? [];

        if (plans.isEmpty) {
          return Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(17),
              border: Border.all(color: AppTheme.beige),
            ),
            child: const Column(
              children: [
                Icon(
                  Icons.event_note_outlined,
                  size: 38,
                  color: AppTheme.burgundy,
                ),
                SizedBox(height: 10),
                Text(
                  'No outfit plans yet.',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppTheme.primaryDark,
                  ),
                ),
                SizedBox(height: 5),
                Text(
                  'Your saved outfit schedules will appear here.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: AppTheme.grey),
                ),
              ],
            ),
          );
        }

        return Column(
          children: plans.map((doc) {
            final data = doc.data();

            final timestamp = data['plannedDate'] as Timestamp?;
            final date = timestamp?.toDate();

            final names = List<String>.from(data['clothingNames'] ?? []);

            final notes = data['notes']?.toString() ?? '';

            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(17),
                border: Border.all(color: AppTheme.beige),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.primaryDark.withValues(alpha: 0.04),
                    blurRadius: 7,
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
                        Icons.event_available_outlined,
                        color: AppTheme.burgundy,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          date == null ? 'Date unavailable' : _formatDate(date),
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppTheme.primaryDark,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => _deletePlan(doc.id),
                        icon: const Icon(
                          Icons.delete_outline,
                          color: AppTheme.burgundy,
                          size: 21,
                        ),
                        tooltip: 'Delete plan',
                      ),
                    ],
                  ),
                  const Divider(height: 15, color: AppTheme.beige),
                  const Text(
                    'SELECTED CLOTHING',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1,
                      color: AppTheme.burgundy,
                    ),
                  ),
                  const SizedBox(height: 7),
                  ...names.map(
                    (name) => Padding(
                      padding: const EdgeInsets.only(bottom: 5),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.checkroom_outlined,
                            size: 16,
                            color: AppTheme.primary,
                          ),
                          const SizedBox(width: 7),
                          Expanded(
                            child: Text(
                              name,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppTheme.primaryDark,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (notes.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      'Notes: $notes',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.grey,
                      ),
                    ),
                  ],
                ],
              ),
            );
          }).toList(),
        );
      },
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
        elevation: 0,
        automaticallyImplyLeading: false,
        title: const Text(
          'OUTFIT PLANNER',
          style: TextStyle(
            color: Colors.white,
            fontSize: 17,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.5,
          ),
        ),
      ),
      body: SafeArea(
        child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: _clothesCollection
              .orderBy('createdAt', descending: true)
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return const Center(child: Text('Unable to load your wardrobe.'));
            }

            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(color: AppTheme.burgundy),
              );
            }

            final clothes = snapshot.data?.docs ?? [];

            return SingleChildScrollView(
              key: const PageStorageKey<String>('outfit_planner_scroll'),
              controller: _scrollController,
              padding: const EdgeInsets.fromLTRB(22, 22, 22, 30),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'PLAN AHEAD, DRESS BEAUTIFULLY',
                    style: TextStyle(
                      fontSize: 10,
                      letterSpacing: 2,
                      color: AppTheme.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),

                  const SizedBox(height: 12),

                  const Text(
                    'Plan Your Outfits',
                    style: TextStyle(
                      fontSize: 27,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.burgundy,
                    ),
                  ),

                  const SizedBox(height: 8),

                  const Text(
                    'Organise your outfits for upcoming days and '
                    'special occasions.',
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.6,
                      color: AppTheme.grey,
                    ),
                  ),

                  const SizedBox(height: 25),

                  _sectionTitle(
                    'Choose Your Date',
                    'Select when you plan to wear this outfit.',
                  ),

                  const SizedBox(height: 12),

                  _buildDateCard(),

                  const SizedBox(height: 27),

                  _sectionTitle(
                    'Select Your Clothing',
                    'Choose the items you want to wear.',
                  ),

                  const SizedBox(height: 12),

                  _buildClothingSelector(clothes),

                  const SizedBox(height: 27),

                  _sectionTitle(
                    'Additional Notes',
                    'Add an event, occasion or reminder (optional).',
                  ),

                  const SizedBox(height: 12),

                  _buildNotesField(),

                  const SizedBox(height: 20),

                  _buildSaveButton(clothes),

                  const SizedBox(height: 32),

                  _sectionTitle(
                    'My Outfit Schedule',
                    'Your saved outfit plans.',
                  ),

                  const SizedBox(height: 14),

                  _buildSavedPlans(),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
