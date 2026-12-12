import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import 'profile_details_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Future<void> _confirmLogout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Log out of Mysa?'),
        content: const Text(
          'You will need to sign in again to access your account.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Log out'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;

    try {
      await AuthService().signOut();
    } catch (_) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not log out. Please try again.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const Center(child: Text('Please sign in to view your profile.'));
    }

    return SafeArea(
      child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text(
                'Unable to load your profile. Check your connection and permissions.',
              ),
            );
          }

          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final data = snapshot.data!.data() ?? <String, dynamic>{};

          final preferences = <String, dynamic>{
            if (data['onboarding'] is Map)
              ...Map<String, dynamic>.from(data['onboarding'] as Map),
            if (data['stylePreferences'] is Map)
              ...Map<String, dynamic>.from(data['stylePreferences'] as Map),
          };

          final nameFromDb = (data['name'] as String?)?.trim();
          final authName = user.displayName?.trim();

          final name = nameFromDb?.isNotEmpty == true
              ? nameFromDb!
              : authName?.isNotEmpty == true
              ? authName!
              : 'Mysa member';

          final email = user.email ?? 'No email available';

          final styles = _list(preferences['clothingStyles']);
          final colors = _list(preferences['preferredColors']);
          final occasions = _list(preferences['preferredOccasions']);
          final fabrics = _list(preferences['preferredFabrics']);

          final height = _value(preferences['heightCm']);
          final clothingSize = _value(
            preferences['clothingSize'] ?? preferences['topSize'],
          );

          final topSize = _value(preferences['topSize']);
          final bottomSize = _value(preferences['bottomSize']);

          final gender = _value(preferences['gender']);
          final ageRange = _value(preferences['ageRange']);
          final bodyType = _value(preferences['bodyType']);

          final occupation = _value(preferences['occupation']);
          final city = _value(preferences['city']);
          final country = _value(preferences['country']);

          final preferredFit = _value(preferences['preferredFit']);

          final filledCount = [
            height.isNotEmpty,
            clothingSize.isNotEmpty || topSize.isNotEmpty,
            colors.isNotEmpty,
            styles.isNotEmpty,
            occasions.isNotEmpty,
          ].where((value) => value).length;

          final progress = filledCount / 5;

          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 30),
            children: [
              // PROFILE BANNER AT THE TOP
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.oliveDark,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 58,
                          height: 58,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(19),
                          ),
                          child: const Icon(
                            Icons.person_outline_rounded,
                            size: 32,
                            color: AppColors.oliveDark,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 19,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                email,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),

                        // ONE EDIT ICON
                        IconButton(
                          tooltip: 'Edit profile',
                          onPressed: () => _edit(context),
                          icon: const Icon(
                            Icons.edit_outlined,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'YOUR STYLE PROFILE',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 10,
                              letterSpacing: 1.4,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        Text(
                          '${(progress * 100).round()}% complete',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 9),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 6,
                        backgroundColor: Colors.white24,
                        valueColor: const AlwaysStoppedAnimation<Color>(
                          Color(0xFFD9C5A6),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Add your colours, fits and favourite styles to personalise your experience.',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // PERSONAL DETAILS
              _sectionHeader('YOUR PERSONAL DETAILS'),
              const SizedBox(height: 12),

              _snapshotCard(
                icon: Icons.person_outline,
                title: 'About you',
                value: [
                  'Gender: $gender',
                  'Height: ${height.isEmpty ? 'Not added' : '$height cm'}',
                  'Age range: $ageRange',
                  'Body type: $bodyType',
                ].join('\n'),
                empty: false,
              ),

              const SizedBox(height: 10),

              _snapshotCard(
                icon: Icons.work_outline,
                title: 'Work & location',
                value: [
                  'Occupation: $occupation',
                  'City: $city',
                  'Country: $country',
                ].join('\n'),
                empty: false,
              ),

              const SizedBox(height: 10),

              _snapshotCard(
                icon: Icons.checkroom_outlined,
                title: 'Your sizes',
                value: [
                  'Tops: ${topSize.isNotEmpty
                      ? topSize
                      : clothingSize.isNotEmpty
                      ? clothingSize
                      : 'Not added'}',
                  'Bottoms: $bottomSize',
                ].join('\n'),
                empty: false,
              ),

              const SizedBox(height: 24),

              // STYLE PREFERENCES
              _sectionHeader('YOUR STYLE SNAPSHOT'),
              const SizedBox(height: 12),

              _snapshotCard(
                icon: Icons.palette_outlined,
                title: 'Colours you like',
                value: _displayList(colors),
                empty: colors.isEmpty,
              ),

              const SizedBox(height: 10),

              _snapshotCard(
                icon: Icons.checkroom_outlined,
                title: 'Your aesthetics',
                value: _displayList(styles),
                empty: styles.isEmpty,
              ),

              const SizedBox(height: 10),

              _snapshotCard(
                icon: Icons.event_outlined,
                title: 'Your occasions',
                value: _displayList(occasions),
                empty: occasions.isEmpty,
              ),

              const SizedBox(height: 10),

              _snapshotCard(
                icon: Icons.texture_rounded,
                title: 'Fit & fabrics',
                value: [
                  'Preferred fit: $preferredFit',
                  'Preferred fabrics: ${_displayList(fabrics)}',
                ].join('\n'),
                empty: false,
              ),

              const SizedBox(height: 20),

              // ONE EDIT BUTTON AT THE BOTTOM, BEFORE ACCOUNT
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () => _edit(context),
                  icon: const Icon(Icons.edit_rounded),
                  label: const Text('Edit my profile'),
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

              const SizedBox(height: 26),

              // ACCOUNT
              _sectionHeader('ACCOUNT'),
              const SizedBox(height: 10),

              _accountTile(
                icon: Icons.verified_user_outlined,
                title: 'Account security',
                subtitle: user.emailVerified
                    ? 'Email verified'
                    : 'Email verification pending',
              ),

              _accountTile(
                icon: Icons.info_outline_rounded,
                title: 'About Mysa',
                subtitle: 'Your personal style companion',
              ),

              const SizedBox(height: 18),

              OutlinedButton.icon(
                onPressed: () => _confirmLogout(context),
                icon: const Icon(Icons.logout_rounded),
                label: const Text('Log out'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.red.shade700,
                  side: BorderSide(color: Colors.red.shade200),
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                ),
              ),

              const SizedBox(height: 14),

              const Center(
                child: Text(
                  'Your style, your way.',
                  style: TextStyle(fontSize: 12, color: AppColors.muted),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _edit(BuildContext context) async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const ProfileDetailsScreen()),
    );
  }

  List<String> _list(dynamic value) {
    return value is Iterable ? value.whereType<String>().toList() : <String>[];
  }

  String _value(dynamic value) {
    final result = value?.toString().trim() ?? '';
    return result.isEmpty ? 'Not added' : result;
  }

  String _displayList(List<String> values) {
    return values.isEmpty ? 'Not added' : values.join(', ');
  }

  Widget _sectionHeader(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 11,
        letterSpacing: 1.5,
        fontWeight: FontWeight.w900,
        color: AppColors.oliveDark,
      ),
    );
  }

  Widget _snapshotCard({
    required IconData icon,
    required String title,
    required String value,
    required bool empty,
  }) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: AppColors.line),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: AppColors.paleOlive,
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(icon, color: AppColors.oliveDark),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 11,
                    height: 1.6,
                    color: empty ? AppColors.muted : AppColors.ink,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _accountTile({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
      leading: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: AppColors.paleOlive,
          borderRadius: BorderRadius.circular(13),
        ),
        child: Icon(icon, color: AppColors.oliveDark),
      ),
      title: Text(
        title,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w800,
          color: AppColors.ink,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: const TextStyle(fontSize: 11, color: AppColors.muted),
      ),
    );
  }
}
