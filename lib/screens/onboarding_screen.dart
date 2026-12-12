import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../theme/app_theme.dart';

class OnboardingScreen extends StatefulWidget {
  final User user;
  final Map<String, dynamic> initialData;
  final VoidCallback onCompleted;
  final bool editMode;
  final int? initialStep;

  const OnboardingScreen({
    super.key,
    required this.user,
    required this.initialData,
    required this.onCompleted,
    this.editMode = false,
    this.initialStep,
  });

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  static const _titles = [
    'Select your gender',
    'Select your preferred size',
    'What do you do for work?',
    'Where do you live?',
    'What is your age range?',
    'What is your body type?',
    'Which colours do you like?',
    'What is your aesthetic?',
    'What occasions do you dress for?',
    'Which fits and fabrics feel right?',
    'Add your photo',
  ];

  static const _subtitles = [
    'Choose your gender, or select Prefer not to say.',
    'Select your preferred sizes for tops and bottoms.',
    'Tell us about your day-to-day lifestyle.',
    'Enter your city and country manually. Location access is not required.',
    'Choose the range that fits you.',
    'Choose the closest match, or select Not sure.',
    'Select the colours you love wearing. You can choose more than one.',
    'Choose the clothing styles that feel most like you.',
    'Tell us where you usually need outfit inspiration.',
    'Choose your preferred fit and comfortable fabrics.',
    'Upload a full-body photo or take one now. This is optional and can be added later.',
  ];

  static const _sizes = [
    'XS',
    'S',
    'M',
    'L',
    'XL',
    'XXL',
    '3XL',
    '4XL',
    '5XL',
    '6XL',
    '7XL',
    '8XL',
  ];

  static const _jobs = [
    'Student',
    'Not employed',
    'Retired',
    'Stay-at-home parent',
    'Architecture',
    'Art / Design',
    'Building / Maintenance',
    'Business',
    'Community / Social Service',
    'Education',
    'Entertainment',
    'Farming / Fishing',
    'Healthcare',
    'IT / Software',
    'Other',
  ];

  static const _photoStep = 10;
  static const _flowVersion = 3;

  final ImagePicker _imagePicker = ImagePicker();
  final _height = TextEditingController();
  final _city = TextEditingController();
  final _country = TextEditingController();
  final _occupation = TextEditingController();
  final _scroll = ScrollController();
  final Map<String, dynamic> _answers = {};

  int _step = 0;
  bool _busy = false;
  String? _error;
  Uint8List? _photo;
  String _photoExtension = 'jpg';
  String? _uploadedPath;

  DocumentReference<Map<String, dynamic>> get _document =>
      FirebaseFirestore.instance.collection('users').doc(widget.user.uid);

  @override
  void initState() {
    super.initState();

    final draft = widget.initialData['onboarding'];
    if (draft is Map) {
      _answers.addAll(Map<String, dynamic>.from(draft));
    }

    if (widget.editMode) {
      final preferences = widget.initialData['stylePreferences'];

      if (preferences is Map) {
        for (final key in [
          'gender',
          'topSize',
          'bottomSize',
          'occupation',
          'city',
          'country',
          'ageRange',
          'bodyType',
          'heightCm',
          'preferredColors',
          'clothingStyles',
          'preferredOccasions',
          'preferredFit',
          'preferredFabrics',
        ]) {
          if (preferences.containsKey(key)) {
            _answers[key] = preferences[key];
          }
        }
      }

      _uploadedPath = widget.initialData['fullBodyPhotoPath'] as String?;
    }

    final step = widget.initialStep ?? widget.initialData['onboardingStep'];

    if (step is int) {
      // Previous versions had multiple photo tutorial pages (10–14).
      // Those old steps now lead directly to the single photo page.
      _step = step.clamp(0, _photoStep).toInt();
    }

    if (!widget.editMode && _answers['gender'] == null) {
      _step = 0;
    }

    _height.text = _answers['heightCm']?.toString() ?? '';
    _city.text = _answers['city']?.toString() ?? '';
    _country.text = _answers['country']?.toString() ?? '';
    _occupation.text = _answers['occupation']?.toString() ?? '';
  }

  @override
  void dispose() {
    _height.dispose();
    _city.dispose();
    _country.dispose();
    _occupation.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _moveTo(int step) {
    setState(() {
      _step = step;
      _error = null;
    });

    if (_scroll.hasClients) {
      _scroll.jumpTo(0);
    }
  }

  bool _validate() {
    String? message;

    if (_step == 0 && _answers['gender'] == null) {
      message = 'Select your gender to continue.';
    }

    if (_step == 1 &&
        (_answers['topSize'] == null || _answers['bottomSize'] == null)) {
      message = 'Choose a size for tops and bottoms.';
    }

    if (_step == 2 && _occupation.text.trim().isEmpty) {
      message = 'Choose or enter your occupation.';
    }

    if (_step == 3 &&
        (_city.text.trim().isEmpty || _country.text.trim().isEmpty)) {
      message = 'Enter your city and country, or use Skip location.';
    }

    if (_step == 4 && _answers['ageRange'] == null) {
      message = 'Choose your age range.';
    }

    if (_step == 5 && _answers['bodyType'] == null) {
      message = 'Choose a body type, or select Not sure.';
    }

    if (_step == 1 && _height.text.trim().isNotEmpty) {
      final height = int.tryParse(_height.text.trim());

      if (height == null || height < 80 || height > 250) {
        message = 'Enter a height between 80 and 250 cm, or leave it blank.';
      }
    }

    for (final entry in <int, String>{
      6: 'preferredColors',
      7: 'clothingStyles',
      8: 'preferredOccasions',
      9: 'preferredFabrics',
    }.entries) {
      if (_step == entry.key &&
          (_answers[entry.value] is! List ||
              (_answers[entry.value] as List).isEmpty)) {
        message = 'Choose at least one option, or select No preference.';
      }
    }

    if (_step == 9 && _answers['preferredFit'] == null) {
      message = 'Choose your preferred fit, or select No preference.';
    }

    setState(() => _error = message);
    return message == null;
  }

  Future<void> _next({
    bool skipLocation = false,
    bool skipPhoto = false,
  }) async {
    if (_busy || (!skipLocation && !_validate())) {
      return;
    }

    FocusScope.of(context).unfocus();

    if (skipLocation) {
      _city.clear();
      _country.clear();
    }

    if (_step == 1) {
      _answers['heightCm'] = int.tryParse(_height.text.trim());
    }

    _answers['city'] = _city.text.trim();
    _answers['country'] = _country.text.trim();
    _answers['occupation'] = _occupation.text.trim();

    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      if (widget.editMode) {
        await _saveEditedSection(skipPhoto: skipPhoto);

        if (mounted) {
          widget.onCompleted();
        }
      } else if (_step == _photoStep) {
        var photoFailed = false;

        if (!skipPhoto && _photo != null && _uploadedPath == null) {
          UploadTask? upload;

          try {
            final path =
                'users/${widget.user.uid}/onboarding/full_body.$_photoExtension';

            upload = FirebaseStorage.instance
                .ref(path)
                .putData(
                  _photo!,
                  SettableMetadata(
                    contentType: _photoExtension == 'png'
                        ? 'image/png'
                        : 'image/jpeg',
                  ),
                );

            await upload.timeout(const Duration(seconds: 20));
            _uploadedPath = path;
          } catch (_) {
            photoFailed = true;

            if (upload != null) {
              try {
                await upload.cancel();
              } catch (_) {
                // Continue without a photo.
              }
            }
          }
        }

        final preferences = <String, dynamic>{};
        final existing = widget.initialData['stylePreferences'];

        if (existing is Map) {
          preferences.addAll(Map<String, dynamic>.from(existing));
        }

        preferences.addAll(_answers);
        preferences['clothingSize'] = _answers['topSize'];

        if (preferences['avoidedColors'] is Iterable &&
            _answers['preferredColors'] is List) {
          preferences['avoidedColors'] =
              (preferences['avoidedColors'] as Iterable)
                  .whereType<String>()
                  .where(
                    (color) =>
                        !(_answers['preferredColors'] as List).contains(color),
                  )
                  .toList();
        }

        await _document.set({
          'onboarding': _answers,
          'stylePreferences': preferences,
          'onboardingCompleted': true,
          'onboardingStep': _photoStep,
          'onboardingFlowVersion': _flowVersion,
          'onboardingCompletedAt': FieldValue.serverTimestamp(),
          'fullBodyPhotoPath': skipPhoto ? null : _uploadedPath,
        }, SetOptions(merge: true));

        if (mounted) {
          if (photoFailed) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                  'Your details are saved. The photo could not upload; '
                  'you can add it later from Profile.',
                ),
              ),
            );
          }

          widget.onCompleted();
        }
      } else {
        await _document.set({
          'onboarding': _answers,
          'onboardingStep': _step + 1,
          'onboardingFlowVersion': _flowVersion,
          'onboardingUpdatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));

        if (mounted) {
          _moveTo(_step + 1);
        }
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _error = widget.editMode && _step == _photoStep
              ? 'Unable to update your photo. Please try again.'
              : 'Unable to save your details. Check your connection and try again.';
        });
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _saveEditedSection({required bool skipPhoto}) async {
    const sections = <int, List<String>>{
      0: ['gender'],
      1: ['topSize', 'bottomSize', 'heightCm'],
      2: ['occupation'],
      3: ['city', 'country'],
      4: ['ageRange'],
      5: ['bodyType'],
      6: ['preferredColors'],
      7: ['clothingStyles'],
      8: ['preferredOccasions'],
      9: ['preferredFit', 'preferredFabrics'],
    };

    if (_step == _photoStep) {
      if (_photo != null && _uploadedPath == null && !skipPhoto) {
        final path =
            'users/${widget.user.uid}/onboarding/full_body.$_photoExtension';

        await FirebaseStorage.instance
            .ref(path)
            .putData(
              _photo!,
              SettableMetadata(
                contentType: _photoExtension == 'png'
                    ? 'image/png'
                    : 'image/jpeg',
              ),
            );

        _uploadedPath = path;
      }

      await _document.set({
        'fullBodyPhotoPath': skipPhoto ? null : _uploadedPath,
        'profileUpdatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      return;
    }

    final changes = <String, dynamic>{
      for (final key in sections[_step] ?? <String>[]) key: _answers[key],
    };

    final preferences = <String, dynamic>{...changes};

    if (_step == 1) {
      preferences['clothingSize'] = _answers['topSize'];
    }

    if (_step == 6) {
      final existing = widget.initialData['stylePreferences'];

      if (existing is Map && existing['avoidedColors'] is Iterable) {
        preferences['avoidedColors'] = (existing['avoidedColors'] as Iterable)
            .whereType<String>()
            .where(
              (color) => !(_answers['preferredColors'] as List).contains(color),
            )
            .toList();
      }
    }

    await _document.set({
      'onboarding': changes,
      'stylePreferences': preferences,
      'profileUpdatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> _choosePhoto(ImageSource source) async {
    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      final file = await _imagePicker.pickImage(
        source: source,
        imageQuality: 90,
        maxWidth: 2000,
      );

      if (file == null) {
        return;
      }

      final bytes = await file.readAsBytes();

      if (bytes.length > 5 * 1024 * 1024) {
        throw const FormatException('Choose an image smaller than 5 MB.');
      }

      final png =
          bytes.length > 8 &&
          bytes[0] == 137 &&
          bytes[1] == 80 &&
          bytes[2] == 78 &&
          bytes[3] == 71;

      final jpeg =
          bytes.length > 3 &&
          bytes[0] == 255 &&
          bytes[1] == 216 &&
          bytes[2] == 255;

      if (!png && !jpeg) {
        throw const FormatException('Choose a valid JPEG or PNG image.');
      }

      final decoded = await decodeImageFromList(bytes);
      decoded.dispose();

      if (mounted) {
        setState(() {
          _photo = bytes;
          _photoExtension = png ? 'png' : 'jpg';
          _uploadedPath = null;
        });
      }
    } on FormatException catch (e) {
      if (mounted) {
        setState(() => _error = e.message);
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _error = source == ImageSource.camera
              ? 'Could not open the camera. Please allow camera access '
                    'or choose a photo from your device.'
              : 'Could not open this image. Please choose another JPEG or PNG.';
        });
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Widget _choices(String field, List<String> options) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: options.map((option) {
        return ChoiceChip(
          label: Padding(padding: const EdgeInsets.all(7), child: Text(option)),
          selected: _answers[field] == option,
          selectedColor: AppColors.paleOrchid,
          onSelected: _busy
              ? null
              : (_) => setState(() {
                  _answers[field] = option;
                  _error = null;
                }),
        );
      }).toList(),
    );
  }

  Widget _multiChoices(String field, List<String> options) {
    final selected = _answers[field] is Iterable
        ? (_answers[field] as Iterable).whereType<String>().toSet()
        : <String>{};

    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: options.map((option) {
        return FilterChip(
          label: Padding(padding: const EdgeInsets.all(7), child: Text(option)),
          selected: selected.contains(option),
          selectedColor: AppColors.paleOrchid,
          onSelected: _busy
              ? null
              : (active) => setState(() {
                  if (active) {
                    if (option == 'No preference') {
                      selected.clear();
                    } else {
                      selected.remove('No preference');
                    }
                    selected.add(option);
                  } else {
                    selected.remove(option);
                  }

                  _answers[field] = selected.toList()..sort();
                  _error = null;
                }),
        );
      }).toList(),
    );
  }

  Widget _label(String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 12),
      child: Text(
        text,
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
      ),
    );
  }

  Widget _page() {
    switch (_step) {
      case 0:
        return _choices('gender', [
          'Female',
          'Male',
          'Other',
          'Prefer not to say',
        ]);

      case 1:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _label('Height (optional)'),
            TextField(
              controller: _height,
              enabled: !_busy,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Height in cm',
                hintText: 'e.g. 175',
                prefixIcon: Icon(Icons.height),
              ),
            ),
            _label('Tops'),
            _choices('topSize', [..._sizes, 'Not sure']),
            _label('Bottoms'),
            _choices('bottomSize', [..._sizes, 'Not sure']),
          ],
        );

      case 2:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _occupation,
              maxLength: 100,
              enabled: !_busy,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                labelText: 'Occupation',
                hintText: 'Choose below or enter your own',
                prefixIcon: Icon(Icons.work_outline),
              ),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _jobs.map((job) {
                return ChoiceChip(
                  label: Text(job),
                  selected: _occupation.text == job,
                  onSelected: _busy
                      ? null
                      : (_) => setState(() => _occupation.text = job),
                );
              }).toList(),
            ),
          ],
        );

      case 3:
        return Column(
          children: [
            TextField(
              controller: _city,
              enabled: !_busy,
              maxLength: 100,
              decoration: const InputDecoration(
                labelText: 'City',
                hintText: 'e.g. Islamabad',
                prefixIcon: Icon(Icons.location_city),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _country,
              enabled: !_busy,
              maxLength: 100,
              decoration: const InputDecoration(
                labelText: 'Country',
                hintText: 'e.g. Pakistan',
                prefixIcon: Icon(Icons.public),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Location is optional. Weather data is not fetched during setup.',
              style: TextStyle(color: AppColors.muted),
            ),
          ],
        );

      case 4:
        return _choices('ageRange', [
          'Under 18',
          '18–24',
          '25–34',
          '35–44',
          '45–54',
          '55–64',
          '65–74',
          '75+',
          'Prefer not to say',
        ]);

      case 5:
        return _choices('bodyType', [
          'Rectangle',
          'Triangle',
          'Inverted triangle',
          'Oval',
          'Trapezoid',
          'Hourglass',
          'Not sure',
          'Prefer not to say',
        ]);

      case 6:
        return _multiChoices('preferredColors', [
          'Black',
          'White',
          'Beige',
          'Brown',
          'Navy',
          'Blue',
          'Green',
          'Olive',
          'Grey',
          'Burgundy',
          'Pink',
          'Pastels',
          'Earth tones',
          'No preference',
        ]);

      case 7:
        return _multiChoices('clothingStyles', [
          'Pakistani / South Asian',
          'Western',
          'Modest',
          'Fusion',
          'Minimal',
          'Streetwear',
          'Classic',
          'Traditional',
          'Smart casual',
          'No preference',
        ]);

      case 8:
        return _multiChoices('preferredOccasions', [
          'Everyday',
          'University',
          'Work',
          'Formal events',
          'Wedding / festive',
          'Travel',
          'Outdoor',
          'Workout',
          'No preference',
        ]);

      case 9:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _label('Preferred fit'),
            _choices('preferredFit', [
              'Regular',
              'Relaxed',
              'Oversized',
              'Slim',
              'Tailored',
              'No preference',
            ]),
            _label('Preferred fabrics'),
            _multiChoices('preferredFabrics', [
              'Cotton',
              'Linen',
              'Denim',
              'Khaddar',
              'Lawn',
              'Silk',
              'Wool',
              'Jersey',
              'Chiffon',
              'No preference',
            ]),
          ],
        );

      case 10:
      default:
        return Column(
          children: [
            Container(
              height: 300,
              width: double.infinity,
              decoration: BoxDecoration(
                color: AppColors.paleOrchid,
                borderRadius: BorderRadius.circular(24),
              ),
              clipBehavior: Clip.antiAlias,
              child: _photo == null
                  ? const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.accessibility_new_rounded,
                          size: 92,
                          color: AppColors.plumDark,
                        ),
                        SizedBox(height: 16),
                        Text('Head to feet · JPEG or PNG · Up to 5 MB'),
                      ],
                    )
                  : Image.memory(_photo!, fit: BoxFit.contain),
            ),
            const SizedBox(height: 16),
            if (widget.editMode && _uploadedPath != null && _photo == null)
              const Padding(
                padding: EdgeInsets.only(bottom: 12),
                child: Text(
                  'Your current photo is saved. Save changes keeps it; '
                  'Save without a photo removes it from your profile.',
                ),
              ),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _busy
                        ? null
                        : () => _choosePhoto(ImageSource.gallery),
                    icon: const Icon(Icons.photo_library_outlined),
                    label: const Text('Upload photo'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _busy
                        ? null
                        : () => _choosePhoto(ImageSource.camera),
                    icon: const Icon(Icons.camera_alt_outlined),
                    label: const Text('Take photo'),
                  ),
                ),
              ],
            ),
            if (_photo != null)
              TextButton(
                onPressed: _busy
                    ? null
                    : () => setState(() {
                        _photo = null;
                        _uploadedPath = widget.editMode
                            ? widget.initialData['fullBodyPhotoPath'] as String?
                            : null;
                      }),
                child: const Text('Remove selected photo'),
              ),
            const SizedBox(height: 12),
            Text(
              widget.editMode
                  ? 'Choosing a photo previews it here. Tap Save changes '
                        'to upload it. This step does not perform AI analysis.'
                  : 'Choosing a photo previews it here. It uploads to your '
                        'Firebase account only when you tap Finish setup. '
                        'This step does not perform AI analysis.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.muted, height: 1.5),
            ),
          ],
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: widget.editMode && !_busy,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && !widget.editMode && !_busy && _step > 0) {
          _moveTo(_step - 1);
        }
      },
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          leading: widget.editMode
              ? IconButton(
                  onPressed: _busy ? null : () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close),
                )
              : _step == 0
              ? null
              : IconButton(
                  onPressed: _busy ? null : () => _moveTo(_step - 1),
                  icon: const Icon(Icons.arrow_back),
                ),
          title: Text(
            widget.editMode ? 'Edit profile' : 'StyledKloset',
            style: const TextStyle(
              letterSpacing: 0.2,
              fontWeight: FontWeight.w800,
            ),
          ),
          actions: widget.editMode
              ? <Widget>[]
              : [
                  TextButton(
                    onPressed: _busy
                        ? null
                        : () => FirebaseAuth.instance.signOut(),
                    child: const Text('Sign out'),
                  ),
                ],
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (!widget.editMode)
                          LinearProgressIndicator(
                            value: (_step + 1) / _titles.length,
                            minHeight: 4,
                            backgroundColor: AppColors.line,
                            color: AppColors.plum,
                          ),
                        const SizedBox(height: 18),
                        Text(
                          widget.editMode
                              ? 'YOUR PROFILE · UPDATE YOUR DETAILS'
                              : 'YOUR STYLE PROFILE · ${_step + 1} / ${_titles.length}',
                          style: const TextStyle(
                            fontSize: 10,
                            letterSpacing: 1.6,
                            color: AppColors.plumDark,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: ListView(
                      controller: _scroll,
                      padding: const EdgeInsets.all(24),
                      children: [
                        Text(
                          _titles[_step],
                          style: Theme.of(context).textTheme.headlineLarge,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          widget.editMode && _step == _photoStep
                              ? 'Choose a new full-body photo, or save without '
                                    'a photo. Your current photo is kept unless '
                                    'you replace or remove it.'
                              : _subtitles[_step],
                          style: const TextStyle(
                            fontSize: 14,
                            height: 1.5,
                            color: AppColors.muted,
                          ),
                        ),
                        const SizedBox(height: 28),
                        _page(),
                        if (_error != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 18),
                            child: Semantics(
                              liveRegion: true,
                              child: Text(
                                _error!,
                                style: TextStyle(
                                  color: Theme.of(context).colorScheme.error,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 10, 24, 18),
                    child: Column(
                      children: [
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            onPressed: _busy ? null : () => _next(),
                            child: _busy
                                ? const SizedBox(
                                    height: 20,
                                    width: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : Text(
                                    widget.editMode
                                        ? 'Save changes'
                                        : _step == _photoStep
                                        ? 'Finish setup'
                                        : 'Continue',
                                  ),
                          ),
                        ),
                        if (_step == 3)
                          TextButton(
                            onPressed: _busy
                                ? null
                                : () => _next(skipLocation: true),
                            child: const Text('Skip location'),
                          ),
                        if (_step == _photoStep)
                          TextButton(
                            onPressed: _busy
                                ? null
                                : () => _next(skipPhoto: true),
                            child: Text(
                              widget.editMode
                                  ? 'Save without a photo'
                                  : 'Finish without a photo',
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
