import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:louvor_app/core/theme/app_theme.dart';
import 'package:louvor_app/features/songs/domain/entities/song.dart';
import 'package:louvor_app/features/songs/presentation/widgets/song_key_badge.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  final song = Song(
    id: 'song-1',
    title: 'Grande é o Senhor',
    authors: const ['Adhemar de Campos'],
    originalKey: 'C',
    currentKey: 'A',
    lines: const [],
    slug: 'grande-e-o-senhor-adhemar-de-campos',
    createdAt: DateTime.utc(2026, 9, 15),
    updatedAt: DateTime.utc(2026, 9, 15),
  );

  Widget wrap(Widget child, Size size) {
    return MediaQuery(
      data: MediaQueryData(size: size),
      child: MaterialApp(
        theme: AppTheme.dark(),
        home: Scaffold(body: child),
      ),
    );
  }

  Future<void> pumpBadges(
    WidgetTester tester, {
    required Size size,
    bool compact = true,
    Song? override,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      wrap(
        SongKeyBadges(song: override ?? song, compact: compact),
        size,
      ),
    );
  }

  testWidgets('phone cards show only the altered key', (tester) async {
    await pumpBadges(tester, size: const Size(390, 844));

    expect(find.text('Tom alterado: A'), findsOneWidget);
    expect(find.text('Tom original: C'), findsNothing);
  });

  testWidgets('wide cards keep both keys', (tester) async {
    await pumpBadges(tester, size: const Size(800, 600));

    expect(find.text('Tom original: C'), findsOneWidget);
    expect(find.text('Tom alterado: A'), findsOneWidget);
  });

  testWidgets('phone detail still shows both keys', (tester) async {
    await pumpBadges(tester, size: const Size(390, 844), compact: false);

    expect(find.text('Tom original: C'), findsOneWidget);
    expect(find.text('Tom alterado: A'), findsOneWidget);
  });

  testWidgets('phone cards keep the single key when nothing was altered', (tester) async {
    await pumpBadges(
      tester,
      size: const Size(390, 844),
      override: song.copyWith(clearCurrentKey: true),
    );

    expect(find.text('Tom: C'), findsOneWidget);
    expect(find.textContaining('Tom alterado'), findsNothing);
  });
}
