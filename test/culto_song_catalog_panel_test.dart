import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:louvor_app/core/theme/app_theme.dart';
import 'package:louvor_app/features/cultos/presentation/widgets/culto_song_catalog_panel.dart';
import 'package:louvor_app/features/songs/domain/entities/song.dart';
import 'package:louvor_app/features/songs/domain/song_slug.dart';
import 'package:louvor_app/features/songs/presentation/providers/song_providers.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  Song song(int index, {String? title, List<String> authors = const ['Autor']}) {
    final name = title ?? 'Canção $index';
    return Song(
      id: 'song-$index',
      title: name,
      authors: authors,
      originalKey: 'C',
      lines: const [],
      slug: SongSlug.from(title: name, authors: authors),
      createdAt: DateTime.utc(2026, 1, 1),
      updatedAt: DateTime.utc(2026, 1, 1),
    );
  }

  final songs = [for (var i = 1; i <= 22; i++) song(i)];

  test('pages the catalog 20 songs at a time', () {
    expect(cultoCatalogPageCount(22), 2);
    expect(cultoCatalogPage(songs, 0), hasLength(20));
    expect(cultoCatalogPage(songs, 1).map((item) => item.title), [
      'Canção 21',
      'Canção 22',
    ]);
  });

  test('filter drops songs already in the culto and matches title or author', () {
    final filtered = filterCultoCatalog(
      songs: [
        song(1, title: 'Nova fase', authors: const ['Ana Diniz']),
        song(2, title: 'Óleo de alegria'),
      ],
      excludedIds: const {'song-2'},
      query: 'ana',
    );

    expect(filtered.map((item) => item.id), ['song-1']);
  });

  testWidgets('side panel paginates and closes when a song is chosen', (tester) async {
    Song? picked;
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          songsStreamProvider.overrideWith((ref) => Stream.value(songs)),
        ],
        child: MaterialApp(
          theme: AppTheme.dark(),
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () async {
                  picked = await showCultoCatalogPicker(context);
                },
                child: const Text('Abrir'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();

    expect(find.text('Buscar música para adicionar'), findsOneWidget);
    expect(find.text('Canção 1'), findsOneWidget);
    expect(find.text('Canção 22'), findsNothing);
    expect(find.textContaining('de 22'), findsOneWidget);

    await tester.tap(find.byTooltip('Próxima página'));
    await tester.pumpAndSettle();

    expect(find.text('Canção 1'), findsNothing);
    expect(find.text('Canção 22'), findsOneWidget);

    await tester.tap(find.text('Canção 22'));
    await tester.pumpAndSettle();

    expect(picked?.id, 'song-22');
    expect(find.text('Canção 22'), findsNothing);
    expect(find.text('Abrir'), findsOneWidget);
  });
}
