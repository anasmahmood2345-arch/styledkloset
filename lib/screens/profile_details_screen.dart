import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'profile_editor_screen.dart';

class ProfileDetailsScreen extends StatelessWidget {
  const ProfileDetailsScreen({super.key});

  Map<String, dynamic> _map(dynamic value) =>
      value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};

  String _listText(dynamic value) {
    if (value is Iterable) {
      final items = value.whereType<String>().toList();
      return items.isEmpty ? 'Not added' : items.join(', ');
    }
    return 'Not added';
  }

  String _text(dynamic value) {
    final text = value?.toString().trim() ?? '';
    return text.isEmpty ? 'Not added' : text;
  }

  Future<void> _openEditor(BuildContext context) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => const ProfileEditorScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const Scaffold(body: Center(child: Text('Please sign in again.')));
    }

    return Scaffold(
      body: SafeArea(
        child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection('users')
              .doc(user.uid)
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'Unable to load your profile. Check your connection and Firebase permissions.',
                  ),
                ),
              );
            }

            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }

            final data = snapshot.data!.data() ?? <String, dynamic>{};

            final details = <String, dynamic>{
              ..._map(data['onboarding']),
              ..._map(data['stylePreferences']),
            };

            final path = data['fullBodyPhotoPath']?.toString();

            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(22, 16, 22, 30),
                  children: [
                    // Profile banner at the top
                    Container(
                      padding: const EdgeInsets.all(22),
                      decoration: BoxDecoration(
                        color: AppColors.oliveDark,
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'YOUR PERSONAL EDIT',
                                  style: TextStyle(
                                    color: Colors.white70,
                                    letterSpacing: 2,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  _text(data['name'] ?? user.displayName),
                                  style: const TextStyle(
                                    fontSize: 26,
                                    color: Colors.white,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  user.email ?? '',
                                  style: const TextStyle(
                                    color: Colors.white70,
                                    fontSize: 13,
                                  ),
                                ),
                                const SizedBox(height: 14),
                                const Text(
                                  'Your personal details and style preferences, all in one place.',
                                  style: TextStyle(
                                    color: Colors.white,
                                    height: 1.5,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),

                          // One edit icon
                          IconButton(
                            onPressed: () => _openEditor(context),
                            tooltip: 'Edit profile',
                            style: IconButton.styleFrom(
                              backgroundColor: Colors.white.withValues(
                                alpha: 0.15,
                              ),
                            ),
                            icon: const Icon(
                              Icons.edit_outlined,
                              color: Colors.white,
                              size: 21,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Personal information
                    _section(
                      title: 'Personal Information',
                      icon: Icons.person_outline_rounded,
                      values: {
                        'Gender': _text(details['gender']),
                        'Height (cm)': _text(details['heightCm']),
                        'Age range': _text(details['ageRange']),
                        'Body type': _text(details['bodyType']),
                      },
                    ),

                    // Clothing sizes
                    _section(
                      title: 'Clothing Sizes',
                      icon: Icons.checkroom_outlined,
                      values: {
                        'Tops': _text(
                          details['topSize'] ?? details['clothingSize'],
                        ),
                        'Bottoms': _text(details['bottomSize']),
                      },
                    ),

                    // Work and lifestyle
                    _section(
                      title: 'Work & Lifestyle',
                      icon: Icons.work_outline_rounded,
                      values: {'Occupation': _text(details['occupation'])},
                    ),

                    // Location
                    _section(
                      title: 'Location',
                      icon: Icons.location_on_outlined,
                      values: {
                        'City': _text(details['city']),
                        'Country': _text(details['country']),
                      },
                    ),

                    // Colour preferences
                    _section(
                      title: 'Colours You Like',
                      icon: Icons.palette_outlined,
                      values: {
                        'Preferred colours': _listText(
                          details['preferredColors'],
                        ),
                      },
                    ),

                    // Fashion styles
                    _section(
                      title: 'Your Aesthetics',
                      icon: Icons.style_outlined,
                      values: {
                        'Preferred styles': _listText(
                          details['clothingStyles'],
                        ),
                      },
                    ),

                    // Occasions
                    _section(
                      title: 'Your Occasions',
                      icon: Icons.event_outlined,
                      values: {
                        'Preferred occasions': _listText(
                          details['preferredOccasions'],
                        ),
                      },
                    ),

                    // Fit and fabrics
                    _section(
                      title: 'Fit & Fabrics',
                      icon: Icons.texture_rounded,
                      values: {
                        'Preferred fit': _text(details['preferredFit']),
                        'Preferred fabrics': _listText(
                          details['preferredFabrics'],
                        ),
                      },
                    ),

                    // Full body photo
                    Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: AppColors.line),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Icon(
                                Icons.photo_camera_outlined,
                                color: AppColors.oliveDark,
                              ),
                              SizedBox(width: 10),
                              Text(
                                'Full-body Photo',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 16,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          if (path != null && path.isNotEmpty)
                            _PrivatePhoto(
                              key: ValueKey(
                                '$path-${data['profileUpdatedAt']}',
                              ),
                              path: path,
                            )
                          else
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 16),
                              child: Text(
                                'No photo added. This is optional.',
                                style: TextStyle(
                                  color: AppColors.muted,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 8),

                    // One edit button at the bottom
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () => _openEditor(context),
                        icon: const Icon(Icons.edit_outlined),
                        label: const Text('Edit Profile'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.oliveDark,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          textStyle: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 14),

                    const Text(
                      'Your profile information helps StyledKloset understand your style and preferences.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.muted,
                        fontSize: 12,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _section({
    required String title,
    required IconData icon,
    required Map<String, String> values,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: AppColors.oliveDark),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          for (final entry in values.entries)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      entry.key,
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      entry.value,
                      textAlign: TextAlign.end,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        color: AppColors.ink,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _PrivatePhoto extends StatefulWidget {
  final String path;

  const _PrivatePhoto({super.key, required this.path});

  @override
  State<_PrivatePhoto> createState() => _PrivatePhotoState();
}

class _PrivatePhotoState extends State<_PrivatePhoto> {
  late Future<Uint8List?> _bytes;

  @override
  void initState() {
    super.initState();
    _loadPhoto();
  }

  void _loadPhoto() {
    _bytes = FirebaseStorage.instance.ref(widget.path).getData(5 * 1024 * 1024);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Uint8List?>(
      future: _bytes,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Column(
            children: [
              const Text('Photo could not be loaded.'),
              TextButton(
                onPressed: () {
                  setState(_loadPhoto);
                },
                child: const Text('Retry'),
              ),
            ],
          );
        }

        if (snapshot.connectionState != ConnectionState.done) {
          return const SizedBox(
            height: 120,
            child: Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.data == null) {
          return const Text('Photo unavailable.');
        }

        return ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Image.memory(
            snapshot.data!,
            height: 320,
            width: double.infinity,
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) {
              return const Text('Unable to display this photo.');
            },
          ),
        );
      },
    );
  }
}
