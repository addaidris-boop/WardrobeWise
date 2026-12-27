import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import '../services/auth_service.dart';

import '../theme/app_theme.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    super.key,
    required this.onNavigateToWardrobe,
    required this.onNavigateToPlanner,
  });

  final VoidCallback onNavigateToWardrobe;
  final VoidCallback onNavigateToPlanner;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final ImagePicker _imagePicker = ImagePicker();

  final String _profileId = 'local_profile';

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();

  bool _isSaving = false;
  bool _isUploadingPhoto = false;

  DocumentReference<Map<String, dynamic>> get _profileRef =>
      _firestore.collection('users').doc(_profileId);

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  // ==========================================
  // MESSAGE
  // ==========================================

  void _showMessage(String message, {bool isError = false}) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red.shade700 : AppTheme.primaryDark,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // ==========================================
  // EDIT PROFILE
  // ==========================================

  Future<void> _editProfile(Map<String, dynamic> profile) async {
    _nameController.text = profile['name']?.toString() ?? '';
    _emailController.text = profile['email']?.toString() ?? '';

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppTheme.background,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: const Text(
          'Edit Profile',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: AppTheme.burgundy,
          ),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _nameController,
                decoration: _inputDecoration('Full Name', Icons.person_outline),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: _inputDecoration(
                  'Email Address',
                  Icons.email_outlined,
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel', style: TextStyle(color: AppTheme.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.burgundy,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            onPressed: () async {
              final name = _nameController.text.trim();
              final email = _emailController.text.trim();

              if (name.isEmpty || email.isEmpty) {
                _showMessage('Please fill in all fields.', isError: true);
                return;
              }

              if (!email.contains('@') || !email.contains('.')) {
                _showMessage(
                  'Please enter a valid email address.',
                  isError: true,
                );
                return;
              }

              Navigator.pop(dialogContext);
              await _saveProfile(name, email);
            },
            child: const Text('Save Changes'),
          ),
        ],
      ),
    );
  }

  InputDecoration _inputDecoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, color: AppTheme.burgundy),
      filled: true,
      fillColor: Colors.white,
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
        borderSide: const BorderSide(color: AppTheme.burgundy, width: 1.6),
      ),
    );
  }

  // ==========================================
  // SAVE PROFILE
  // ==========================================

  Future<void> _saveProfile(String name, String email) async {
    setState(() => _isSaving = true);

    try {
      await _profileRef.set({
        'name': name,
        'email': email,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      _showMessage('Profile updated successfully!');
    } catch (e) {
      _showMessage('Unable to update profile: $e', isError: true);
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  // ==========================================
  // UPLOAD PROFILE PICTURE
  // ==========================================

  Future<void> _pickProfilePicture() async {
    try {
      final XFile? picked = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 1200,
      );

      if (picked == null || !mounted) return;

      setState(() => _isUploadingPhoto = true);

      final directory = await getApplicationDocumentsDirectory();

      final profileDirectory = Directory('${directory.path}/profile_images');

      if (!await profileDirectory.exists()) {
        await profileDirectory.create(recursive: true);
      }

      final extension = picked.path.contains('.')
          ? picked.path.split('.').last
          : 'jpg';

      final destination =
          '${profileDirectory.path}/profile_${_profileId}.$extension';

      final savedFile = await File(picked.path).copy(destination);

      await _profileRef.set({
        'profileImagePath': savedFile.path,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      _showMessage('Profile picture updated!');
    } catch (e) {
      _showMessage('Unable to update profile picture: $e', isError: true);
    } finally {
      if (mounted) {
        setState(() => _isUploadingPhoto = false);
      }
    }
  }

  // ==========================================
  // DEFAULT AVATAR
  // ==========================================

  Widget _defaultAvatar() {
    return Container(
      color: AppTheme.background,
      alignment: Alignment.center,
      child: const Icon(
        Icons.person_rounded,
        size: 62,
        color: AppTheme.primary,
      ),
    );
  }

  // ==========================================
  // PROFILE HEADER
  // ==========================================

  Widget _buildProfileHeader(Map<String, dynamic> profile) {
    final String name = profile['name']?.toString().trim().isNotEmpty == true
        ? profile['name'].toString()
        : 'Your Name';

    final String email =
        profile['email']?.toString() ?? 'Add your email address';

    final String? imagePath = profile['profileImagePath']?.toString();

    final bool hasProfileImage =
        imagePath != null &&
        imagePath.isNotEmpty &&
        File(imagePath).existsSync();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(22, 26, 22, 24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppTheme.primaryDark, AppTheme.primary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: AppTheme.gold, width: 1.4),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryDark.withValues(alpha: 0.15),
            blurRadius: 13,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children: [
          Stack(
            alignment: Alignment.bottomRight,
            children: [
              Container(
                width: 116,
                height: 116,
                padding: const EdgeInsets.all(5),
                decoration: const BoxDecoration(
                  color: AppTheme.gold,
                  shape: BoxShape.circle,
                ),
                child: Container(
                  padding: const EdgeInsets.all(3),
                  decoration: const BoxDecoration(
                    color: AppTheme.background,
                    shape: BoxShape.circle,
                  ),
                  child: ClipOval(
                    child: hasProfileImage
                        ? Image.file(
                            File(imagePath),
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => _defaultAvatar(),
                          )
                        : _defaultAvatar(),
                  ),
                ),
              ),
              Material(
                color: AppTheme.burgundy,
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: _isUploadingPhoto ? null : _pickProfilePicture,
                  child: Padding(
                    padding: const EdgeInsets.all(9),
                    child: _isUploadingPhoto
                        ? const SizedBox(
                            width: 17,
                            height: 17,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(
                            Icons.camera_alt_outlined,
                            size: 17,
                            color: Colors.white,
                          ),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 17),

          Text(
            name.toUpperCase(),
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.5,
              color: Colors.white,
            ),
          ),

          const SizedBox(height: 6),

          Text(
            email,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13, color: Color(0xFFE9E2D5)),
          ),

          const SizedBox(height: 17),

          OutlinedButton.icon(
            onPressed: () => _editProfile(profile),
            icon: const Icon(Icons.edit_outlined, size: 16),
            label: const Text('Edit Profile'),
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.white,
              backgroundColor: AppTheme.burgundy,
              side: const BorderSide(color: AppTheme.gold, width: 1.2),
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(25),
              ),
            ),
          ),

          const SizedBox(height: 8),

          const Text(
            'A little space for your style story ♡',
            style: TextStyle(
              fontSize: 11,
              color: AppTheme.gold,
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // STATISTICS
  // ==========================================

  Widget _buildStatistics() {
    return Row(
      children: [
        Expanded(
          child: _buildCountCard(
            title: 'Wardrobe Items',
            icon: Icons.checkroom_rounded,
            collection: 'clothes',
            color: AppTheme.primary,
            onTap: widget.onNavigateToWardrobe,
          ),
        ),
        const SizedBox(width: 13),
        Expanded(
          child: _buildCountCard(
            title: 'Outfit Plans',
            icon: Icons.calendar_month_rounded,
            collection: 'outfit_plans',
            color: AppTheme.burgundy,
            onTap: widget.onNavigateToPlanner,
          ),
        ),
      ],
    );
  }

  Widget _buildCountCard({
    required String title,
    required IconData icon,
    required String collection,
    required Color color,
    required VoidCallback onTap,
  }) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _firestore.collection(collection).snapshots(),
      builder: (context, snapshot) {
        final int count = snapshot.hasData ? snapshot.data!.docs.length : 0;

        return Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(21),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(21),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 21, horizontal: 9),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(21),
                border: Border.all(color: AppTheme.beige, width: 1.2),
                boxShadow: [
                  BoxShadow(
                    color: color.withValues(alpha: 0.08),
                    blurRadius: 13,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Container(
                    width: 49,
                    height: 49,
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: Icon(icon, size: 26, color: Colors.white),
                  ),

                  const SizedBox(height: 12),

                  Text(
                    '$count',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: color,
                    ),
                  ),

                  const SizedBox(height: 5),

                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.primaryDark,
                    ),
                  ),

                  const SizedBox(height: 9),

                  Text(
                    'View more  →',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: color,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  // ==========================================
  // PROFILE INSPIRATION CARD
  // ==========================================

  Widget _buildInspirationCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(19),
      decoration: BoxDecoration(
        color: AppTheme.beige,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.gold, width: 1),
      ),
      child: const Column(
        children: [
          Icon(Icons.favorite_rounded, size: 24, color: AppTheme.burgundy),
          SizedBox(height: 9),
          Text(
            'Dress beautifully. Shop wisely.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppTheme.burgundyDark,
            ),
          ),
          SizedBox(height: 5),
          Text(
            'Your wardrobe, your style, your story.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 11, color: AppTheme.primaryDark),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // MAIN PROFILE SCREEN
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
          'MY PROFILE',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.bold,
            letterSpacing: 1.5,
            color: Colors.white,
          ),
        ),
      ),

      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: _profileRef.snapshots(),
        builder: (context, snapshot) {
          final profile =
              snapshot.data?.data() ??
              <String, dynamic>{
                'name': 'Your Name',
                'email': 'Add your email address',
              };

          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Center(
                  child: Text(
                    '✧  YOUR STYLE, YOUR STORY  ✧',
                    style: TextStyle(
                      fontSize: 10,
                      letterSpacing: 1.8,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.burgundy,
                    ),
                  ),
                ),

                const SizedBox(height: 12),

                const Center(
                  child: Text(
                    'Hello, Beautiful ♡',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.primaryDark,
                    ),
                  ),
                ),

                const SizedBox(height: 23),

                _buildProfileHeader(profile),

                const SizedBox(height: 30),

                const Text(
                  'MY WARDROBE OVERVIEW',
                  style: TextStyle(
                    fontSize: 12,
                    letterSpacing: 1.2,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.burgundy,
                  ),
                ),

                const SizedBox(height: 14),

                _buildStatistics(),

                const SizedBox(height: 27),

                _buildInspirationCard(),

                const SizedBox(height: 25),

// LOGOUT BUTTON
                SizedBox(
                  width: double.infinity,
                  height: 53,
                  child: OutlinedButton.icon(
                    onPressed: _logout,
                    icon: const Icon(Icons.logout_rounded, size: 19),
                    label: const Text(
                      'LOG OUT',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.5,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.burgundy,
                      side: const BorderSide(
                        color: AppTheme.burgundy,
                        width: 1.3,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 10),

                const Center(
                  child: Text(
                    'Thank you for being part of WardrobeWise ♡',
                    style: TextStyle(
                      color: AppTheme.grey,
                      fontSize: 10,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ),

                if (_isSaving) ...[
                  const SizedBox(height: 16),
                  const Center(
                    child: CircularProgressIndicator(color: AppTheme.burgundy),
                  ),
                ],
              ],
            ),
          );
        },
      ),

    );
  }
  Future<void> _logout() async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppTheme.background,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
        ),
        title: const Text(
          'Log Out?',
          style: TextStyle(
            color: AppTheme.burgundy,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: const Text(
          'Are you sure you want to log out of your WardrobeWise account?',
          style: TextStyle(
            color: AppTheme.primaryDark,
            fontSize: 13,
            height: 1.5,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text(
              'Cancel',
              style: TextStyle(color: AppTheme.grey),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.burgundy,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text('Log Out'),
          ),
        ],
      ),
    );

    if (shouldLogout != true || !mounted) return;

    try {
      await AuthService().logout();
      // AuthWrapper automatically redirects to LoginScreen.
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to log out. Please try again.'),
        ),
      );
    }
  }
}

