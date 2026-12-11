import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:louvor_app/core/theme/app_theme.dart';
import 'package:louvor_app/features/cultos/domain/culto_template.dart';
import 'package:louvor_app/features/cultos/presentation/widgets/missing_template_songs_alert.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('offers Selecionar and Cadastrar for a missing song', (tester) async {
    int? selectedIndex;
    CultoTemplateSong? registered;
    const song = CultoTemplateSong(
      title: 'Nada é melhor que ti',
      authors: [],
    );
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        home: Scaffold(
          body: MissingTemplateSongsAlert(
            songs: const [(index: 3, song: song)],
            onRegister: (item) => registered = item,
            onSelect: (index) => selectedIndex = index,
          ),
        ),
      ),
    );

    expect(find.text('Selecionar'), findsOneWidget);
    expect(find.text('Cadastrar'), findsOneWidget);

    await tester.tap(find.text('Selecionar'));
    expect(selectedIndex, 3);
    expect(registered, isNull);

    await tester.tap(find.text('Cadastrar'));
    expect(registered, song);
  });
}
