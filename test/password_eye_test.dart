import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ydan_biad/core/widgets/app_text_field.dart';
import 'package:ydan_biad/core/widgets/password_visibility_toggle.dart';
import 'package:ydan_biad/features/auth/presentation/widgets/build_image_field.dart';
import 'package:ydan_biad/features/auth/presentation/widgets/build_input.dart';
import 'package:ydan_biad/l10n/app_localizations.dart';

Widget _wrap(Widget child) => MaterialApp(
  locale: const Locale('ar'),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(body: Padding(padding: const EdgeInsets.all(16), child: child)),
);

void main() {
  testWidgets('BuildInput password field has eye toggle flipping obscure', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        BuildInput(
          label: 'كلمة المرور',
          controller: TextEditingController(text: 'secret123'),
          isPassword: true,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(PasswordVisibilityToggle), findsOneWidget);
    expect(find.byIcon(Icons.visibility_outlined), findsOneWidget);
    TextField field() => tester.widget(find.byType(TextField));
    expect(field().obscureText, isTrue);
    await tester.tap(find.byType(PasswordVisibilityToggle));
    await tester.pumpAndSettle();
    expect(field().obscureText, isFalse);
    expect(find.byIcon(Icons.visibility_off_outlined), findsOneWidget);
    await tester.tap(find.byType(PasswordVisibilityToggle));
    await tester.pumpAndSettle();
    expect(field().obscureText, isTrue);
  });

  testWidgets('AppTextField password field has eye toggle', (tester) async {
    await tester.pumpWidget(
      _wrap(
        AppTextField(
          label: 'كلمة المرور',
          controller: TextEditingController(text: 'secret123'),
          isPassword: true,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(PasswordVisibilityToggle), findsOneWidget);
    TextFormField field() => tester.widget(find.byType(TextFormField));
    // TextFormField builds a TextField internally.
    TextField inner() => tester.widget(find.byType(TextField));
    expect(field(), isNotNull);
    expect(inner().obscureText, isTrue);
    await tester.tap(find.byType(PasswordVisibilityToggle));
    await tester.pumpAndSettle();
    expect(inner().obscureText, isFalse);
  });

  testWidgets('identity upload card: hint empty, remove when picked', (
    tester,
  ) async {
    var removed = false;
    await tester.pumpWidget(
      _wrap(
        BuildImageField(
          label: 'صورة البطاقة الأمامية',
          fileName: null,
          onTap: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('اضغط لرفع الصورة'), findsOneWidget);
    expect(find.byIcon(Icons.cloud_upload_outlined), findsOneWidget);

    await tester.pumpWidget(
      _wrap(
        BuildImageField(
          label: 'صورة البطاقة الأمامية',
          fileName: 'id-front.jpg',
          onTap: () {},
          onRemove: () => removed = true,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('id-front.jpg'), findsOneWidget);
    expect(find.text('اضغط لتغيير الصورة'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();
    // Deletion is permanent: confirmation popup first.
    expect(removed, isFalse);
    await tester.tap(find.text('حذف الصورة').last);
    await tester.pumpAndSettle();
    expect(removed, isTrue);
  });
}
