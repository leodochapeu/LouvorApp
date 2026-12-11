import 'package:flutter_test/flutter_test.dart';
import 'package:louvor_app/features/cultos/domain/culto_template.dart';
import 'package:louvor_app/features/cultos/domain/culto_template_match.dart';
import 'package:louvor_app/features/songs/domain/entities/song.dart';
import 'package:louvor_app/features/songs/domain/song_slug.dart';

void main() {
  Song song({
    required String id,
    required String title,
    List<String> authors = const [],
  }) {
    return Song(
      id: id,
      title: title,
      authors: authors,
      originalKey: 'C',
      lines: const [],
      slug: SongSlug.from(title: title, authors: authors),
      createdAt: DateTime.utc(2026, 1, 1),
      updatedAt: DateTime.utc(2026, 1, 1),
    );
  }

  const pasted = CultoTemplateSong(
    title: 'Nada é melhor que ti',
    authors: ['Autor desconhecido'],
  );

  test('a manual pick is used when the name does not match', () {
    final chosen = song(id: 'chosen', title: 'Nada é melhor', authors: const ['Outro']);

    final resolved = resolveCultoTemplateSong(
      catalog: [chosen],
      item: pasted,
      manualSongId: 'chosen',
    );

    expect(resolved?.id, 'chosen');
  });

  test('falls back to the catalog lookup when the manual id is gone', () {
    final match = song(
      id: 'auto',
      title: pasted.title,
      authors: pasted.authors,
    );

    final resolved = resolveCultoTemplateSong(
      catalog: [match],
      item: pasted,
      manualSongId: 'missing',
    );

    expect(resolved?.id, 'auto');
  });

  test('returns null when nothing matches', () {
    final resolved = resolveCultoTemplateSong(
      catalog: [song(id: 'other', title: 'Outra')],
      item: pasted,
    );

    expect(resolved, isNull);
  });
}
