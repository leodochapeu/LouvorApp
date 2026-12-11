import '../../songs/domain/entities/song.dart';
import '../../songs/domain/song_catalog_lookup.dart';
import 'culto_template.dart';

/// Resolves one pasted template line to a catalog song.
///
/// A manual pick wins when that song is still in the catalog. Otherwise the
/// automatic lookup (title + authors, then YouTube id) is used. Returns null
/// when neither finds a song — the line stays in the "not registered" alert.
Song? resolveCultoTemplateSong({
  required List<Song> catalog,
  required CultoTemplateSong item,
  String? manualSongId,
}) {
  final manualId = manualSongId?.trim();
  if (manualId != null && manualId.isNotEmpty) {
    for (final song in catalog) {
      if (song.id == manualId) return song;
    }
  }

  return SongCatalogLookup.find(
    catalog: catalog,
    title: item.title,
    authors: item.authors,
    referenceUrl: item.referenceUrl,
  );
}
