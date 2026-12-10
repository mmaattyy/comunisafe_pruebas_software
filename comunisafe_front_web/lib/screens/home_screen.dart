import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:provider/provider.dart';
import '../config/colors.dart';
import '../config/category_config.dart';
import '../config/utils.dart';
import '../models/mock_data.dart';
import '../models/report.dart';
import '../models/user_profile.dart';
import '../providers/theme_provider.dart';
import '../providers/app_data_provider.dart';
import '../widgets/app_screen.dart';
import '../widgets/app_text_input.dart';
import '../widgets/bottom_sheet_modal.dart';
import '../widgets/community_map_card.dart';
import '../widgets/empty_state.dart';
import '../widgets/report_card.dart';
import 'report_detail_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({Key? key}) : super(key: key);

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _mapExpanded = false;
  String _searchQuery = '';
  List<String> _selectedCategories = [];
  String _sortBy = 'recent'; // 'recent' | 'popular' | 'comments'
  late ScrollController _scrollController;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >= _scrollController.position.maxScrollExtent * 0.9) {
      final appData = Provider.of<AppDataProvider>(context, listen: false);
      appData.loadMoreReports(
        category: _selectedCategories.isNotEmpty ? _selectedCategories.first : null,
      );
    }
  }

  String _getInitials(String nameStr) {
    final parts = nameStr.trim().split(' ');
    if (parts.length >= 2) {
      final first = parts[0].isNotEmpty ? parts[0][0] : '';
      final second = parts[1].isNotEmpty ? parts[1][0] : '';
      return '$first$second'.toUpperCase();
    }
    return nameStr.isNotEmpty
        ? nameStr
            .substring(0, nameStr.length > 2 ? 2 : nameStr.length)
            .toUpperCase()
        : '';
  }

  void _showSearchBottomSheet(
      BuildContext context, AppDataProvider appData, AppColors colors) {
    String localQuery = _searchQuery;

    // Use StatefulBuilder inside bottom sheet to rebuild results instantly as you type
    BottomSheetModal.show(
      context,
      title: 'Buscar reportes',
      child: StatefulBuilder(
        builder: (context, setLocalState) {
          final results = appData.reports.where((report) {
            final q = localQuery.trim().toLowerCase();
            if (q.isEmpty) return false;
            return report.title.toLowerCase().contains(q) ||
                report.description.toLowerCase().contains(q) ||
                report.location.toLowerCase().contains(q);
          }).toList();

          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppTextInput(
                label: 'Buscar',
                placeholder: 'Ej. bache, plaza, accidente...',
                icon: LucideIcons.search,
                value: localQuery,
                onChanged: (val) {
                  setLocalState(() {
                    localQuery = val;
                  });
                  setState(() {
                    _searchQuery = val;
                  });
                },
              ),
              const SizedBox(height: Spacing.md),
              if (results.isNotEmpty)
                Container(
                  constraints: BoxConstraints(
                    maxHeight: MediaQuery.of(context).size.height * 0.35,
                  ),
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: results.take(6).length,
                    separatorBuilder: (context, index) => const Divider(),
                    itemBuilder: (context, index) {
                      final report = results[index];
                      return ListTile(
                        title: Text(
                          report.title,
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                        subtitle: Text(report.location),
                        onTap: () {
                          Navigator.pop(context);
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) =>
                                  ReportDetailScreen(reportId: report.id),
                            ),
                          );
                        },
                      );
                    },
                  ),
                )
              else if (localQuery.trim().length >= 3)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  child: Text(
                    'No encontramos reportes con tu búsqueda.',
                    style: TextStyle(color: colors.textMuted, fontSize: 14),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  void _showFilterBottomSheet(
      BuildContext context, AppDataProvider appData, AppColors colors) {
    BottomSheetModal.show(
      context,
      title: 'Filtros',
      child: StatefulBuilder(
        builder: (context, setLocalState) {
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Categorías',
                style: TextStyle(
                  color: colors.text,
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: categoriesList.map((cat) {
                  final active = _selectedCategories.contains(cat);
                  return FilterChip(
                    label: Text(
                      cat,
                      style: TextStyle(
                        color: active ? Colors.white : colors.textMuted,
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    ),
                    selected: active,
                    selectedColor: colors.primary,
                    checkmarkColor: Colors.white,
                    backgroundColor: colors.surfaceMuted,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                      side: BorderSide(color: colors.border),
                    ),
                    onSelected: (selected) {
                      setLocalState(() {
                        if (selected) {
                          _selectedCategories.add(cat);
                        } else {
                          _selectedCategories.remove(cat);
                        }
                      });
                      setState(() {});
                      appData.refreshReports(
                        category: _selectedCategories.isNotEmpty ? _selectedCategories.first : null,
                      );
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: Spacing.xl),
              Text(
                'Ordenar por',
                style: TextStyle(
                  color: colors.text,
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              Column(
                children: [
                  _buildSortOption('recent', 'Más recientes', colors, setLocalState),
                  const SizedBox(height: 8),
                  _buildSortOption('popular', 'Más populares', colors, setLocalState),
                  const SizedBox(height: 8),
                  _buildSortOption('comments', 'Más comentados', colors, setLocalState),
                ],
              ),
              const SizedBox(height: Spacing.xl),
              Center(
                child: TextButton(
                  onPressed: () {
                    setLocalState(() {
                      _selectedCategories = [];
                      _sortBy = 'recent';
                    });
                    setState(() {});
                    appData.refreshReports();
                    Navigator.pop(context);
                  },
                  child: Text(
                    'Limpiar filtros',
                    style: TextStyle(
                      color: colors.primary,
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSortOption(
      String key, String label, AppColors colors, StateSetter setLocalState) {
    final active = _sortBy == key;
    return GestureDetector(
      onTap: () {
        setLocalState(() {
          _sortBy = key;
        });
        setState(() {});
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: Spacing.md, vertical: 14),
        decoration: BoxDecoration(
          color: active ? colors.primary : colors.surfaceMuted,
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: active ? Colors.white : colors.textMuted,
            fontSize: 14,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Provider.of<ThemeProvider>(context).isDark;
    final colors = isDark ? darkColors : lightColors;
    final appData = Provider.of<AppDataProvider>(context);

    // Apply filtering and sorting
    final filteredReports = appData.reports.where((report) {
      if (_selectedCategories.isNotEmpty) {
        return _selectedCategories.contains(report.category);
      }
      return true;
    }).toList();

    if (_sortBy == 'popular') {
      filteredReports.sort((a, b) => b.likes.compareTo(a.likes));
    } else if (_sortBy == 'comments') {
      filteredReports.sort((a, b) => b.comments.compareTo(a.comments));
    } else {
      filteredReports.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    }

    final totalFilters =
        _selectedCategories.length + (_sortBy != 'recent' ? 1 : 0);

    final mapReportsCount =
        appData.reports.where((report) => report.coordinates != null).length;
    final urgentMapReportsCount = appData.reports
        .where(
            (report) => report.coordinates != null && report.severity != 'normal')
        .length;

    return AppScreen(
      scrollable: true,
      controller: _scrollController,
      onRefresh: () async {
        await appData.refreshReports(
          category: _selectedCategories.isNotEmpty ? _selectedCategories.first : null,
        );
      },
      padding: const EdgeInsets.symmetric(horizontal: Spacing.lg, vertical: Spacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [colors.primary, colors.primaryLight],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      _getInitials(appData.profile.name),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'ComuniSafe',
                        style: TextStyle(
                          color: colors.primary,
                          fontSize: 24,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Text(
                        'Hola, ${appData.profile.name.split(" ")[0]}',
                        style: TextStyle(
                          color: colors.textMuted,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              Row(
                children: [
                  GestureDetector(
                    onTap: () =>
                        _showSearchBottomSheet(context, appData, colors),
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: colors.surfaceMuted,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(LucideIcons.search, color: colors.primary, size: 19),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      GestureDetector(
                        onTap: () =>
                            _showFilterBottomSheet(context, appData, colors),
                        child: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: colors.surfaceMuted,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(LucideIcons.sliders_horizontal,
                              color: colors.primary, size: 19),
                        ),
                      ),
                      if (totalFilters > 0)
                        Positioned(
                          top: -2,
                          right: -2,
                          child: Container(
                            width: 20,
                            height: 20,
                            decoration: const BoxDecoration(
                              color: Colors.red,
                              shape: BoxShape.circle,
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              '$totalFilters',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: Spacing.lg),
          GestureDetector(
            onTap: () {
              setState(() {
                _mapExpanded = !_mapExpanded;
              });
            },
            child: Container(
              padding: const EdgeInsets.all(Spacing.lg),
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: BorderRadius.circular(AppRadius.lg),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: colors.surfaceMuted,
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Icon(LucideIcons.map, color: colors.primary, size: 20),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Mapa de reportes',
                              style: TextStyle(
                                color: colors.text,
                                fontSize: 17,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            Text(
                              _mapExpanded
                                  ? 'Toca para ocultar el mapa y volver al feed.'
                                  : 'Ábrelo solo cuando quieras revisar zonas y puntos cercanos.',
                              style: TextStyle(
                                color: colors.textMuted,
                                fontSize: 13,
                                height: 1.3,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: colors.surfaceMuted,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          _mapExpanded
                              ? LucideIcons.chevron_up
                              : LucideIcons.chevron_down,
                          color: colors.primary,
                          size: 18,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: Spacing.md),
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 11),
                          decoration: BoxDecoration(
                            color: colors.surfaceMuted,
                            borderRadius: BorderRadius.circular(AppRadius.md),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '$mapReportsCount',
                                style: TextStyle(
                                  color: colors.primary,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                'puntos ubicados',
                                style: TextStyle(
                                  color: colors.textMuted,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 11),
                          decoration: BoxDecoration(
                            color: colors.surfaceMuted,
                            borderRadius: BorderRadius.circular(AppRadius.md),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '$urgentMapReportsCount',
                                style: TextStyle(
                                  color: colors.primary,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                'puntos urgentes',
                                style: TextStyle(
                                  color: colors.textMuted,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (_mapExpanded) ...[
            const SizedBox(height: Spacing.md),
            CommunityMapCard(
              reports: appData.reports,
              onOpenReport: (reportId) {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) =>
                        ReportDetailScreen(reportId: reportId),
                  ),
                );
              },
            ),
          ],
          if (totalFilters > 0) ...[
            const SizedBox(height: Spacing.lg),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ..._selectedCategories.map(
                  (cat) => Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                    decoration: BoxDecoration(
                      color: colors.surfaceMuted,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                    child: Text(
                      cat,
                      style: TextStyle(
                        color: colors.primary,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
                if (_sortBy != 'recent')
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                    decoration: BoxDecoration(
                      color: colors.surfaceMuted,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                    child: Text(
                      _sortBy == 'popular'
                          ? 'Más populares'
                          : 'Más comentados',
                      style: TextStyle(
                        color: colors.primary,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
              ],
            ),
          ],
          const SizedBox(height: Spacing.lg),
          if (filteredReports.isNotEmpty) ...[
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: filteredReports.length,
              separatorBuilder: (context, index) =>
                  const SizedBox(height: Spacing.lg),
              itemBuilder: (context, index) {
                final report = filteredReports[index];
                final reportAuthorSnapshot =
                    getAuthorSnapshot(report, appData.reports, appData.profile);

                return ReportCard(
                  report: report,
                  authorSince: reportAuthorSnapshot.since,
                  authorReportCount: reportAuthorSnapshot.reportCount,
                  onPress: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) =>
                            ReportDetailScreen(reportId: report.id),
                      ),
                    );
                  },
                  onLikePress: () async {
                    await appData.toggleLike(report.id);
                  },
                );
              },
            ),
            if (appData.isLoadingMore)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: Spacing.md),
                child: Center(
                  child: CircularProgressIndicator(
                    color: colors.primary,
                  ),
                ),
              ),
          ]
          else
            EmptyState(
              title: 'No hay reportes con esos filtros',
              description:
                  'Prueba quitando categorías o cambiando el tipo de orden para explorar más publicaciones.',
              icon: LucideIcons.search,
              actionTitle: 'Limpiar filtros',
              onAction: () {
                setState(() {
                  _selectedCategories = [];
                  _sortBy = 'recent';
                });
              },
            ),
          const SizedBox(height: 120), // Bottom padding for navigation bar
        ],
      ),
    );
  }

  // Local helper simulating React Native getAuthorSnapshot helper
  AuthorSnapshot getAuthorSnapshot(
      Report report, List<Report> reports, UserProfile profile) {
    if (report.authorId == profile.id) {
      return AuthorSnapshot(
        name: profile.name,
        since: profile.since,
        reportCount: reports.where((item) => item.authorId == profile.id).length,
      );
    }
    final extProfile = authorProfiles[report.authorId];
    return AuthorSnapshot(
      name: report.authorName,
      since: extProfile?.since ?? 'Reciente',
      reportCount: extProfile?.reportCount ?? 1,
    );
  }
}

class AuthorSnapshot {
  final String name;
  final String since;
  final int reportCount;

  AuthorSnapshot({
    required this.name,
    required this.since,
    required this.reportCount,
  });
}
