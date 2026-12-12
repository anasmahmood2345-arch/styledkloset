import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Editable personal-style profile. Preferences are stored per Firebase UID,
/// so each signed-in user has a separate profile document.
class ProfileEditorScreen extends StatefulWidget {
  const ProfileEditorScreen({super.key});

  @override
  State<ProfileEditorScreen> createState() => _ProfileEditorScreenState();
}

class _ProfileEditorScreenState extends State<ProfileEditorScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _heightController = TextEditingController();
  final _sizeController = TextEditingController();
  final _budgetController = TextEditingController();
  final _otherStyleController = TextEditingController();

  bool _loading = true;
  bool _saving = false;
  String _fit = 'Regular';
  String _styleMood = 'Balanced';
  String _modesty = 'No preference';
  final Set<String> _preferredColors = {};
  final Set<String> _avoidedColors = {};
  final Set<String> _styles = {};
  final Set<String> _fabrics = {};
  final Set<String> _occasions = {};

  static const _colors = ['Black', 'White', 'Beige', 'Brown', 'Navy', 'Blue', 'Green', 'Olive', 'Grey', 'Burgundy', 'Pink', 'Pastels', 'Earth tones', 'No preference'];
  static const _stylesList = ['Pakistani / South Asian', 'Western', 'Modest', 'Fusion', 'Minimal', 'Streetwear', 'Classic', 'Traditional', 'Smart casual', 'No preference'];
  static const _fabricsList = ['Cotton', 'Linen', 'Denim', 'Khaddar', 'Lawn', 'Silk', 'Wool', 'Jersey', 'Chiffon', 'No preference'];
  static const _occasionsList = ['Everyday', 'University', 'Work', 'Formal events', 'Wedding / festive', 'Travel', 'Outdoor', 'Workout', 'No preference'];

  User? get _user => FirebaseAuth.instance.currentUser;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final user = _user;
    if (user == null) {
      if (mounted) { setState(() => _loading = false); }
      return;
    }
    try {
      final snapshot = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
      final data = snapshot.data() ?? <String, dynamic>{};
      final profile = Map<String, dynamic>.from(data['stylePreferences'] is Map ? data['stylePreferences'] as Map : <String, dynamic>{});
      _nameController.text = (data['name'] as String?) ?? user.displayName ?? '';
      _heightController.text = profile['heightCm']?.toString() ?? '';
      _sizeController.text = profile['clothingSize']?.toString() ?? '';
      _budgetController.text = profile['budgetRange']?.toString() ?? '';
      _otherStyleController.text = profile['otherStyle']?.toString() ?? '';
      _fit = _validChoice(profile['preferredFit']?.toString(), ['Regular', 'Relaxed', 'Oversized', 'Slim', 'Tailored', 'No preference'], 'Regular');
      _styleMood = _validChoice(profile['styleMood']?.toString(), ['Balanced', 'Minimal', 'Bold', 'Classic', 'Experimental'], 'Balanced');
      _modesty = _validChoice(profile['modestyPreference']?.toString(), ['No preference', 'More covered', 'Flexible'], 'No preference');
      _preferredColors.addAll(_asStrings(profile['preferredColors']));
      _avoidedColors.addAll(_asStrings(profile['avoidedColors']));
      _styles.addAll(_asStrings(profile['clothingStyles']));
      _fabrics.addAll(_asStrings(profile['preferredFabrics']));
      _occasions.addAll(_asStrings(profile['preferredOccasions']));
    } catch (_) {
      if (mounted) { _showMessage('Could not load saved preferences. You can still edit and try saving.'); }
    } finally {
      if (mounted) { setState(() => _loading = false); }
    }
  }

  String _validChoice(String? value, List<String> choices, String fallback) => choices.contains(value) ? value! : fallback;

  List<String> _asStrings(dynamic value) => value is Iterable ? value.whereType<String>().toList() : <String>[];

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) { return; }
    final user = _user;
    if (user == null) {
      _showMessage('Please sign in again before saving your profile.');
      return;
    }
    setState(() => _saving = true);
    try {
      final name = _nameController.text.trim();
      if (name.isNotEmpty && name != user.displayName) {
        await user.updateDisplayName(name);
      }
      final heightText = _heightController.text.trim();
      final height = heightText.isEmpty ? null : int.tryParse(heightText);
      final preferences = <String, dynamic>{
        'heightCm': height,
        'clothingSize': _sizeController.text.trim(),
        'topSize': _sizeController.text.trim(),
        'preferredColors': _preferredColors.toList()..sort(),
        'avoidedColors': _avoidedColors.toList()..sort(),
        'clothingStyles': _styles.toList()..sort(),
        'preferredFit': _fit,
        'preferredFabrics': _fabrics.toList()..sort(),
        'preferredOccasions': _occasions.toList()..sort(),
        'styleMood': _styleMood,
        'modestyPreference': _modesty,
        'budgetRange': _budgetController.text.trim(),
        'otherStyle': _otherStyleController.text.trim(),
        'updatedAt': FieldValue.serverTimestamp(),
      };
      await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
        'name': name,
        'email': user.email,
        'stylePreferences': preferences,
        'onboarding': {'topSize': _sizeController.text.trim()},
        'profileUpdatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      if (!mounted) { return; }
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Your style profile has been saved.')));
      Navigator.of(context).pop(true);
    } catch (error) {
      if (mounted) { _showMessage('Could not save your profile. Check your connection and Firestore rules, then try again.'); }
    } finally {
      if (mounted) { setState(() => _saving = false); }
    }
  }

  void _showMessage(String message) {
    if (!mounted) { return; }
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  void dispose() {
    _nameController.dispose();
    _heightController.dispose();
    _sizeController.dispose();
    _budgetController.dispose();
    _otherStyleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit your style profile', style: TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          TextButton(onPressed: _saving || _loading ? null : _saveProfile, child: const Text('SAVE')),
          const SizedBox(width: 8),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 36),
                children: [
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(color: AppColors.paleOlive, borderRadius: BorderRadius.circular(20)),
                    child: const Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Icon(Icons.auto_awesome_rounded, color: AppColors.oliveDark, size: 25),
                      SizedBox(width: 12),
                      Expanded(child: Text('Tell Mysa what feels right for you. These details can help personalise future outfit suggestions. You can leave anything blank.', style: TextStyle(color: AppColors.ink, height: 1.45, fontSize: 13))),
                    ]),
                  ),
                  const SizedBox(height: 24),
                  _sectionTitle('ABOUT YOU', 'Basic details are optional and can be changed any time.'),
                  const SizedBox(height: 14),
                  _field(_nameController, 'Display name', icon: Icons.person_outline_rounded, validator: (value) => value == null || value.trim().isEmpty ? 'Enter a display name.' : null),
                  const SizedBox(height: 12),
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Expanded(child: _field(_heightController, 'Height (cm)', icon: Icons.height_rounded, keyboardType: TextInputType.number, validator: (value) { if (value == null || value.trim().isEmpty) { return null; } final n = int.tryParse(value.trim()); return n == null || n < 80 || n > 250 ? 'Enter 80–250 cm' : null; })),
                    const SizedBox(width: 12),
                    Expanded(child: _field(_sizeController, 'Usual clothing size', icon: Icons.checkroom_outlined, hint: 'e.g. M, 32, L')),
                  ]),
                  const SizedBox(height: 25),
                  _sectionTitle('YOUR COLOUR PALETTE', 'Choose colours you love and colours you usually avoid.'),
                  const SizedBox(height: 15),
                  _chipSection('Colours I like', _colors, _preferredColors),
                  const SizedBox(height: 13),
                  _chipSection('Colours I avoid', _colors, _avoidedColors, avoid: true),
                  const SizedBox(height: 25),
                  _sectionTitle('CLOTHING STYLE', 'Mix styles from different cultures and aesthetics — there is no single right answer.'),
                  const SizedBox(height: 15),
                  _chipSection('Styles I wear or want to explore', _stylesList, _styles),
                  const SizedBox(height: 16),
                  _choiceSection('Preferred fit', _fit, ['Regular', 'Relaxed', 'Oversized', 'Slim', 'Tailored', 'No preference'], (v) => setState(() => _fit = v)),
                  const SizedBox(height: 16),
                  _choiceSection('Style mood', _styleMood, ['Balanced', 'Minimal', 'Bold', 'Classic', 'Experimental'], (v) => setState(() => _styleMood = v)),
                  const SizedBox(height: 16),
                  _choiceSection('Coverage preference', _modesty, ['No preference', 'More covered', 'Flexible'], (v) => setState(() => _modesty = v)),
                  const SizedBox(height: 25),
                  _sectionTitle('FABRICS & OCCASIONS', 'Help Mysa consider comfort, weather and where you are going.'),
                  const SizedBox(height: 15),
                  _chipSection('Fabrics I prefer', _fabricsList, _fabrics),
                  const SizedBox(height: 15),
                  _chipSection('I need outfits for', _occasionsList, _occasions),
                  const SizedBox(height: 25),
                  _sectionTitle('OPTIONAL EXTRAS', 'These can make future suggestions more relevant.'),
                  const SizedBox(height: 14),
                  _field(_budgetController, 'Clothing budget', icon: Icons.payments_outlined, hint: 'e.g. Under Rs. 5,000 per outfit'),
                  const SizedBox(height: 12),
                  _field(_otherStyleController, 'Anything else about your style?', icon: Icons.edit_note_rounded, hint: 'Brands, needs, dislikes or personal preferences', maxLines: 3),
                  const SizedBox(height: 24),
                  SizedBox(height: 52, child: FilledButton.icon(
                    onPressed: _saving ? null : _saveProfile,
                    icon: _saving ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.check_rounded),
                    label: Text(_saving ? 'Saving profile…' : 'Save my profile'),
                  )),
                  const SizedBox(height: 10),
                  const Text('Your profile is saved to your own Mysa account. Height and size are optional.', textAlign: TextAlign.center, style: TextStyle(color: AppColors.muted, fontSize: 11, height: 1.4)),
                ],
              ),
            ),
    );
  }

  Widget _sectionTitle(String title, String subtitle) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text(title, style: const TextStyle(fontSize: 11, letterSpacing: 1.5, fontWeight: FontWeight.w900, color: AppColors.oliveDark)),
    const SizedBox(height: 5),
    Text(subtitle, style: const TextStyle(fontSize: 12, color: AppColors.muted, height: 1.4)),
  ]);

  Widget _field(TextEditingController controller, String label, {IconData? icon, String? hint, TextInputType? keyboardType, String? Function(String?)? validator, int maxLines = 1}) => TextFormField(
    controller: controller,
    keyboardType: keyboardType,
    validator: validator,
    maxLines: maxLines,
    decoration: InputDecoration(labelText: label, hintText: hint, prefixIcon: icon == null ? null : Icon(icon), filled: true, fillColor: Colors.white, border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: const BorderSide(color: AppColors.line)), enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: const BorderSide(color: AppColors.line)), focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: const BorderSide(color: AppColors.olive, width: 1.5)), contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15)),
  );

  Widget _chipSection(String title, List<String> options, Set<String> selected, {bool avoid = false}) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.ink)),
    const SizedBox(height: 8),
    Wrap(spacing: 8, runSpacing: 1, children: options.map((item) {
      final active = selected.contains(item);
      return FilterChip(
        label: Text(item), selected: active, showCheckmark: true,
        selectedColor: avoid ? const Color(0xFFF4E4DF) : AppColors.paleOlive,
        backgroundColor: Colors.white,
        side: BorderSide(color: active ? (avoid ? AppColors.terracotta : AppColors.olive) : AppColors.line),
        labelStyle: TextStyle(fontSize: 12, color: AppColors.ink, fontWeight: active ? FontWeight.w700 : FontWeight.w500),
        onSelected: (value) => setState(() {
          if (value) {
            selected.add(item);
          } else {
            selected.remove(item);
          }
          if (avoid) {
            _preferredColors.remove(item);
          } else if (identical(selected, _preferredColors)) {
            _avoidedColors.remove(item);
          }
        }),
      );
    }).toList()),
  ]);

  Widget _choiceSection(String title, String value, List<String> options, ValueChanged<String> onChanged) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.ink)),
    const SizedBox(height: 8),
    Wrap(spacing: 8, runSpacing: 1, children: options.map((item) => ChoiceChip(
      label: Text(item), selected: value == item, showCheckmark: false,
      selectedColor: AppColors.oliveDark, backgroundColor: Colors.white,
      side: BorderSide(color: value == item ? AppColors.oliveDark : AppColors.line),
      labelStyle: TextStyle(fontSize: 12, color: value == item ? Colors.white : AppColors.ink, fontWeight: FontWeight.w600),
      onSelected: (_) => onChanged(item),
    )).toList()),
  ]);
}
