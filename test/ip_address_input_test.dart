import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ip_address_input/ip_address_input.dart';

void main() {
  group('IpAddressInput', () {
    testWidgets('1. renders 4 text fields', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: IpAddressInput())),
      );
      expect(find.byType(TextField), findsNWidgets(4));
    });

    testWidgets('2. initialValue pre-fills the 4 fields', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: IpAddressInput(initialValue: '192.168.0.1'),
          ),
        ),
      );
      await tester.pump();
      final fields = tester.widgetList<TextField>(find.byType(TextField)).toList();
      expect(fields[0].controller!.text, '192');
      expect(fields[1].controller!.text, '168');
      expect(fields[2].controller!.text, '0');
      expect(fields[3].controller!.text, '1');
    });

    testWidgets('3. typing 3 chars advances focus to next field', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: IpAddressInput())),
      );

      final firstField = find.byType(TextField).first;
      await tester.tap(firstField);
      await tester.pump();

      await tester.enterText(firstField, '192');
      await tester.pump();

      // After entering 3 chars in field 0 the second field should be focused
      final fields = tester.widgetList<TextField>(find.byType(TextField)).toList();
      expect(fields[1].focusNode!.hasFocus, isTrue);
    });

    testWidgets('4. backspace on empty field moves focus to previous field',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: IpAddressInput(initialValue: '192.168.0.1'),
          ),
        ),
      );
      await tester.pump();

      final secondField = find.byType(TextField).at(1);
      await tester.tap(secondField);
      await tester.pump();

      // Clear the second field first
      await tester.enterText(secondField, '');
      await tester.pump();

      // Send backspace key event
      await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
      await tester.pump();

      final fields = tester.widgetList<TextField>(find.byType(TextField)).toList();
      expect(fields[0].focusNode!.hasFocus, isTrue);
    });

    testWidgets('5. onChanged is called on each change', (tester) async {
      final log = <String>[];
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: IpAddressInput(onChanged: log.add),
          ),
        ),
      );

      await tester.enterText(find.byType(TextField).first, '10');
      await tester.pump();

      expect(log, isNotEmpty);
    });

    testWidgets('6. onCompleted fires only when all 4 fields are filled',
        (tester) async {
      final completed = <String>[];
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: IpAddressInput(onCompleted: completed.add),
          ),
        ),
      );

      final fields = find.byType(TextField);

      await tester.enterText(fields.at(0), '10');
      await tester.pump();
      expect(completed, isEmpty);

      await tester.enterText(fields.at(1), '0');
      await tester.pump();
      expect(completed, isEmpty);

      await tester.enterText(fields.at(2), '0');
      await tester.pump();
      expect(completed, isEmpty);

      await tester.enterText(fields.at(3), '1');
      await tester.pump();
      expect(completed, ['10.0.0.1']);
    });

    testWidgets('7. IpAddressInputController.clear() clears all fields',
        (tester) async {
      final controller = IpAddressInputController();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: IpAddressInput(
              controller: controller,
              initialValue: '192.168.0.1',
            ),
          ),
        ),
      );
      await tester.pump();

      controller.clear();
      await tester.pump();

      final fields = tester.widgetList<TextField>(find.byType(TextField)).toList();
      for (final f in fields) {
        expect(f.controller!.text, isEmpty);
      }

      controller.dispose();
    });

    testWidgets('8. IpAddressInputController.setValue fills fields correctly',
        (tester) async {
      final controller = IpAddressInputController();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: IpAddressInput(controller: controller),
          ),
        ),
      );
      await tester.pump();

      controller.setValue('10.0.0.1');
      await tester.pump();

      final fields = tester.widgetList<TextField>(find.byType(TextField)).toList();
      expect(fields[0].controller!.text, '10');
      expect(fields[1].controller!.text, '0');
      expect(fields[2].controller!.text, '0');
      expect(fields[3].controller!.text, '1');

      controller.dispose();
    });

    testWidgets('9. IpAddressFormField shows error when IP is invalid',
        (tester) async {
      final formKey = GlobalKey<FormState>();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Form(
              key: formKey,
              child: Column(
                children: [
                  IpAddressFormField(
                    validator: (v) {
                      if (v == null || v.replaceAll('.', '').isEmpty) {
                        return 'IP is required';
                      }
                      return null;
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      formKey.currentState!.validate();
      await tester.pump();

      expect(find.text('IP is required'), findsOneWidget);
    });

    testWidgets('10. enabled: false disables all fields', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: IpAddressInput(enabled: false),
          ),
        ),
      );
      await tester.pump();

      final fields = tester.widgetList<TextField>(find.byType(TextField)).toList();
      for (final f in fields) {
        expect(f.enabled, isFalse);
      }
    });
  });
}
