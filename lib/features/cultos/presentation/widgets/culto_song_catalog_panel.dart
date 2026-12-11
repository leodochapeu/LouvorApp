import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/widgets/feedback/app_error_view.dart';
import '../../../../core/widgets/feedback/app_loading_indicator.dart';
import '../../../../core/widgets/inputs/app_search_field.dart';
import '../../../../core/widgets/layout/app_card.dart';
import '../../../songs/domain/entities/song.dart';
import '../../../songs/presentation/providers/song_providers.dart';
import '../../../songs/presentation/widgets/song_key_badge.dart';

/// How many catalog songs the culto picker shows before the next page.
const int cultoCatalogPageSize = 20;

/// Songs still available for this culto, filtered by title or author.
List<Song> filterCultoCatalog({
  required List<Song> songs,
  required Set<String> excludedIds,
  required String query,
}) {
  final normalized = query.trim().toLowerCase();
  return [
    for (final song in songs)
      if (!excludedIds.contains(song.id) &&
          (normalized.isEmpty ||
              song.title.toLowerCase().contains(normalized) ||
              song.authors.any((author) => author.toLowerCase().contains(normalized))))
        song,
  ];
}

/// Page count for [length] items. Empty input is still one (empty) page.
int cultoCatalogPageCount(int length) {
  if (length <= 0) return 1;
  return (length + cultoCatalogPageSize - 1) ~/ cultoCatalogPageSize;
}

/// The slice of [items] that belongs on [page] (0-based). Out-of-range pages
/// clamp to the last page.
List<T> cultoCatalogPage<T>(List<T> items, int page) {
  if (items.isEmpty) return const [];
  final safePage = page.clamp(0, cultoCatalogPageCount(items.length) - 1).toInt();
  final start = safePage * cultoCatalogPageSize;
  final end = math.min(start + cultoCatalogPageSize, items.length);
  return items.sublist(start, end);
}

/// Opens the catalog as a panel sliding in from the right. Picking a song
/// closes the panel and returns it.
Future<Song?> showCultoCatalogPicker(
  BuildContext context, {
  Set<String> excludedIds = const {},
  String? initialQuery,
  String title = 'Buscar música para adicionar',
  String? subtitle,
}) {
  return showGeneralDialog<Song>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Fechar',
    barrierColor: Colors.black54,
    transitionDuration: const Duration(milliseconds: 250),
    pageBuilder: (context, _, _) {
      return Align(
        alignment: Alignment.centerRight,
        child: _CultoCatalogPanel(
          title: title,
          subtitle: subtitle,
          excludedIds: excludedIds,
          initialQuery: initialQuery,
        ),
      );
    },
    transitionBuilder: (context, animation, _, child) {
      final offset = Tween<Offset>(
        begin: const Offset(1, 0),
        end: Offset.zero,
      ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOutCubic));
      return SlideTransition(position: offset, child: child);
    },
  );
}

class _CultoCatalogPanel extends ConsumerStatefulWidget {
  const _CultoCatalogPanel({
    required this.title,
    required this.excludedIds,
    this.subtitle,
    this.initialQuery,
  });

  final String title;
  final String? subtitle;
  final Set<String> excludedIds;
  final String? initialQuery;

  @override
  ConsumerState<_CultoCatalogPanel> createState() => _CultoCatalogPanelState();
}

class _CultoCatalogPanelState extends ConsumerState<_CultoCatalogPanel> {
  late final TextEditingController _searchController;
  late String _query;
  int _page = 0;

  @override
  void initState() {
    super.initState();
    _query = widget.initialQuery?.trim() ?? '';
    _searchController = TextEditingController(text: _query);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _setQuery(String value) {
    setState(() {
      _query = value;
      _page = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final screenWidth = MediaQuery.sizeOf(context).width;
    final panelWidth = screenWidth < 600 ? screenWidth * 0.92 : 420.0;
    final songsAsync = ref.watch(songsStreamProvider);

    return Material(
      color: theme.colorScheme.surface,
      elevation: 16,
      child: SizedBox(
        width: panelWidth,
        height: MediaQuery.sizeOf(context).height,
        child: Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
          child: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(AppSizes.md, AppSizes.sm, AppSizes.xs, 0),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(widget.title, style: theme.textTheme.titleMedium),
                              if (widget.subtitle != null) ...[
                                const SizedBox(height: AppSizes.xs),
                                Text(
                                  widget.subtitle!,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Fechar',
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(AppSizes.md, AppSizes.sm, AppSizes.md, AppSizes.sm),
                  child: AppSearchField(
                    controller: _searchController,
                    hint: 'Buscar por música ou autor',
                    onChanged: _setQuery,
                  ),
                ),
                Expanded(
                  child: songsAsync.when(
                    skipError: true,
                    skipLoadingOnReload: true,
                    loading: () => const AppLoadingIndicator(),
                    error: (error, _) => AppErrorView.fromWatch(
                      error: error,
                      message: 'Não foi possível carregar as músicas.',
                      onRetry: () => ref.invalidate(songsStreamProvider),
                    ),
                    data: (songs) => _CatalogList(
                      songs: filterCultoCatalog(
                        songs: songs,
                        excludedIds: widget.excludedIds,
                        query: _query,
                      ),
                      page: _page,
                      catalogIsEmpty: songs.isEmpty,
                      hasQuery: _query.trim().isNotEmpty,
                      onPageChanged: (page) => setState(() => _page = page),
                      onSelect: (song) => Navigator.of(context).pop(song),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CatalogList extends StatelessWidget {
  const _CatalogList({
    required this.songs,
    required this.page,
    required this.catalogIsEmpty,
    required this.hasQuery,
    required this.onPageChanged,
    required this.onSelect,
  });

  final List<Song> songs;
  final int page;
  final bool catalogIsEmpty;
  final bool hasQuery;
  final ValueChanged<int> onPageChanged;
  final ValueChanged<Song> onSelect;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (songs.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(AppSizes.lg),
        child: Text(
          catalogIsEmpty
              ? 'Nenhuma música cadastrada ainda.'
              : hasQuery
                  ? 'Nenhuma música encontrada. Limpe a busca para ver todas.'
                  : 'Todas as músicas já estão neste culto.',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
          textAlign: TextAlign.center,
        ),
      );
    }

    final pageCount = cultoCatalogPageCount(songs.length);
    final safePage = page.clamp(0, pageCount - 1).toInt();
    final visible = cultoCatalogPage(songs, safePage);
    final start = safePage * cultoCatalogPageSize + 1;
    final end = start + visible.length - 1;

    return Column(
      children: [
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(AppSizes.md, 0, AppSizes.md, AppSizes.sm),
            itemCount: visible.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSizes.xs),
            itemBuilder: (context, index) {
              final song = visible[index];
              return _CatalogSongTile(
                song: song,
                onAdd: () => onSelect(song),
              );
            },
          ),
        ),
        if (pageCount > 1)
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSizes.xs, 0, AppSizes.xs, AppSizes.sm),
            child: Row(
              children: [
                IconButton(
                  tooltip: 'Página anterior',
                  onPressed: safePage == 0 ? null : () => onPageChanged(safePage - 1),
                  icon: const Icon(Icons.chevron_left),
                ),
                Expanded(
                  child: Text(
                    '$start–$end de ${songs.length}',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall,
                  ),
                ),
                IconButton(
                  tooltip: 'Próxima página',
                  onPressed: safePage >= pageCount - 1 ? null : () => onPageChanged(safePage + 1),
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _CatalogSongTile extends StatelessWidget {
  const _CatalogSongTile({required this.song, required this.onAdd});

  final Song song;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppCard(
      onTap: onAdd,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        children: [
          const Icon(Icons.add_circle_outline),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  song.title,
                  style: theme.textTheme.titleSmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  song.authorsLabel,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          SongKeyBadge(label: 'Tom original', musicalKey: song.originalKey),
        ],
      ),
    );
  }
}
