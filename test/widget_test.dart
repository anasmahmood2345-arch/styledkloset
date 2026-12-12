import 'package:ai_tryon_app/screens/onboarding_screen.dart';
import 'package:ai_tryon_app/theme/app_theme.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// Only identity is needed for these local UI tests; no Firebase calls are made.
class _TestUser extends Fake implements User {
  @override
  String get uid => 'test-user';
}

void main() {
  Future<void> open(WidgetTester tester, {int step = 0}) async {
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light,
      home: OnboardingScreen(
        user: _TestUser(), initialData: {'onboardingStep': step, 'onboardingFlowVersion': 2, if (step > 0) 'onboarding': {'gender': 'Male'}},
        onCompleted: () {},
      ),
    ));
  }

  testWidgets('Missing gender blocks progression', (tester) async {
    await open(tester);
    await tester.tap(find.text('Continue'));
    await tester.pump();
    expect(find.text('Select your gender to continue.'), findsOneWidget);
    expect(find.text('Select your gender'), findsOneWidget);
  });

  testWidgets('Department can be selected', (tester) async {
    await open(tester);
    await tester.tap(find.text('Female'));
    await tester.pump();
    final chip = tester.widget<ChoiceChip>(find.ancestor(
      of: find.text('Female'), matching: find.byType(ChoiceChip),
    ));
    expect(chip.selected, isTrue);
  });

  testWidgets('Saved draft resumes on the age page', (tester) async {
    await open(tester, step: 4);
    expect(find.text('What is your age range?'), findsOneWidget);
    expect(find.text('Prefer not to say'), findsOneWidget);
  });

  testWidgets('Photo step offers completion without an image', (tester) async {
    await open(tester, step: 14);
    expect(find.text('Finish without a photo'), findsOneWidget);
    expect(find.text('Finish setup'), findsOneWidget);
    expect(find.text('Choose full-body photo'), findsOneWidget);
  });
  testWidgets('Edit page preloads the saved gender and offers Save changes', (tester) async {
    await tester.pumpWidget(MaterialApp(theme: AppTheme.light, home: OnboardingScreen(
      user: _TestUser(), editMode: true, initialStep: 0,
      initialData: {'onboarding': {'gender': 'Male'}, 'stylePreferences': {'gender': 'Female'}},
      onCompleted: () {},
    )));
    final chip = tester.widget<ChoiceChip>(find.ancestor(
      of: find.text('Female'), matching: find.byType(ChoiceChip),
    ));
    expect(chip.selected, isTrue);
    expect(find.text('Save changes'), findsOneWidget);
    expect(find.text('Continue'), findsNothing);
    expect(find.byType(LinearProgressIndicator), findsNothing);
  });

  testWidgets('Edit occupation preloads the existing value', (tester) async {
    await tester.pumpWidget(MaterialApp(theme: AppTheme.light, home: OnboardingScreen(
      user: _TestUser(), editMode: true, initialStep: 2,
      initialData: {'stylePreferences': {'occupation': 'Student'}}, onCompleted: () {},
    )));
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.controller!.text, 'Student');
    expect(find.text('Save changes'), findsOneWidget);
  });

  testWidgets('Colour page supports multiple selections and exclusive No preference', (tester) async {
    await open(tester, step: 6);
    await tester.tap(find.text('Black'));
    await tester.tap(find.text('White'));
    await tester.pump();
    expect(tester.widgetList<FilterChip>(find.byType(FilterChip)).where((c) => c.selected).length, 2);
    await tester.ensureVisible(find.text('No preference'));
    await tester.tap(find.text('No preference'));
    await tester.pump();
    final selected = tester.widgetList<FilterChip>(find.byType(FilterChip)).where((c) => c.selected);
    expect(selected.length, 1);
    expect(find.text('Which colours do you like?'), findsOneWidget);
  });

  testWidgets('Old unfinished photo-stage draft resumes at new style questions', (tester) async {
    await tester.pumpWidget(MaterialApp(theme: AppTheme.light, home: OnboardingScreen(
      user: _TestUser(), initialData: {'onboardingStep': 10, 'onboarding': {'gender': 'Male'}}, onCompleted: () {},
    )));
    expect(find.text('Which colours do you like?'), findsOneWidget);
  });

}
