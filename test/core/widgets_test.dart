import 'package:flutter_test/flutter_test.dart';
import 'package:habit_tracker/core/theme/app_theme.dart';
import 'package:habit_tracker/core/widgets/icon_picker.dart';
import 'package:habit_tracker/core/widgets/n_checkbox.dart';
import 'package:habit_tracker/core/widgets/toggle_section.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

Widget _wrap(Widget child) => MaterialApp(theme: lightTheme, home: Scaffold(body: child));

void main() {
  testWidgets('NCheckbox reports the toggled value', (tester) async {
    bool? result;
    await tester.pumpWidget(_wrap(NCheckbox(value: false, onChanged: (v) => result = v)));

    await tester.tap(find.byType(NCheckbox));
    expect(result, isTrue);
  });

  testWidgets('ToggleSection hides its child when collapsed', (tester) async {
    await tester.pumpWidget(_wrap(const ToggleSection(title: 'Habits', child: Text('inside'))));
    expect(find.text('inside'), findsOneWidget);

    await tester.tap(find.text('Habits'));
    await tester.pump();
    expect(find.text('inside'), findsNothing);
  });

  testWidgets('icon picker returns the chosen key', (tester) async {
    String? picked;
    await tester.pumpWidget(_wrap(Builder(
      builder: (context) => TextButton(
        onPressed: () async => picked = await showIconPicker(context),
        child: const Text('open'),
      ),
    )));

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(LucideIcons.star));
    await tester.pumpAndSettle();

    expect(picked, 'star');
  });
}
