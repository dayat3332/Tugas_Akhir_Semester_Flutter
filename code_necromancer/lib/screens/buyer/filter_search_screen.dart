import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../theme/app_theme.dart';
import '../../providers/blueprint_provider.dart';
import '../../widgets/blueprint_filters_card.dart';

class FilterSearchScreen extends StatefulWidget {
  const FilterSearchScreen({super.key});

  @override
  State<FilterSearchScreen> createState() => _FilterSearchScreenState();
}

class _FilterSearchScreenState extends State<FilterSearchScreen> {
  final GlobalKey<BlueprintFiltersCardState> _filtersKey =
      GlobalKey<BlueprintFiltersCardState>();

  BlueprintFilterData _currentFilter = const BlueprintFilterData();

  void _resetFilters() {
    _filtersKey.currentState?.clearAll();
    final provider = Provider.of<BlueprintProvider?>(context, listen: false);
    provider?.resetFilter();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Semua filter berhasil direset'),
        duration: Duration(seconds: 1),
      ),
    );
  }

  void _applyFilters() {
    final filter =
        _filtersKey.currentState?.currentFilter ?? _currentFilter;
    final provider = Provider.of<BlueprintProvider?>(context, listen: false);

    if (provider != null) {
      // Sinkronkan kata kunci atau tech stack pertama ke searchQuery provider
      if (filter.search.isNotEmpty) {
        provider.setSearchQuery(filter.search);
      } else if (filter.stacks.isNotEmpty) {
        provider.setSearchQuery(filter.stacks.first);
      } else if (filter.publishers.isNotEmpty) {
        provider.setSearchQuery(filter.publishers.first);
      } else {
        provider.setSearchQuery('');
      }

      // Sinkronkan kategori terpilih ke chip kategori provider
      if (filter.categories.isNotEmpty) {
        final cat = filter.categories.first;
        const map = {
          'Populer': 1,
          'Frontend': 2,
          'Backend': 3,
          'Mobile': 4,
          'AI/ML': 5,
        };
        provider.setCategoryIndex(map[cat] ?? 0);
      } else {
        provider.setCategoryIndex(0);
      }
    }

    final resultCount = provider?.filteredBlueprints.length;
    Navigator.of(context).pop(filter);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          resultCount != null
              ? 'Filter diterapkan ($resultCount blueprint ditemukan)'
              : 'Filter berhasil diterapkan',
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<BlueprintProvider?>(context);

    // Kumpulkan daftar publisher unik dari provider (plus fallback default)
    final publisherSet = <String>{
      'NecroArch Studio',
      'Lazarus Vault Lab',
      'CodeNecromancer Official',
      if (provider != null)
        ...provider.blueprints
            .map((b) => b.author.trim())
            .where((a) => a.isNotEmpty),
    };

    // Kumpulkan daftar stack unik dari provider (plus fallback default)
    final stackSet = <String>{
      'Next.js',
      'Laravel',
      'Flutter',
      'FastAPI',
      'React',
      'Rust',
      'Go / Golang',
      if (provider != null)
        ...provider.blueprints
            .map((b) => b.stackLabel.trim())
            .where((s) => s.isNotEmpty),
    };

    final initialSearch = provider?.searchQuery ?? '';
    final activeCount = _currentFilter.activeCount;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
        child: Column(
          children: [
            // Top App Bar
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(
                  bottom: BorderSide(color: Color(0xFFE2E8F0)),
                ),
              ),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(
                      Icons.arrow_back_rounded,
                      color: AppColors.textPrimary,
                    ),
                    tooltip: 'Kembali',
                  ),
                  const Expanded(
                    child: Text(
                      'Filter & Pencarian',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                        letterSpacing: -0.3,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  TextButton(
                    onPressed: _resetFilters,
                    child: const Text(
                      'Reset',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Content Area: Shadcn-style BlueprintFiltersCard
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 16,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 560),
                    child: BlueprintFiltersCard(
                      key: _filtersKey,
                      initialFilter: BlueprintFilterData(search: initialSearch),
                      availableStacks: stackSet.toList(),
                      availablePublishers: publisherSet.toList(),
                      onFilterChange: (filter) {
                        setState(() => _currentFilter = filter);
                      },
                    ),
                  ),
                ),
              ),
            ),

            // Bottom Action Bar
            Container(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 14),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(
                  top: BorderSide(color: Color(0xFFE2E8F0)),
                ),
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: Row(
                    children: [
                      if (activeCount > 0) ...[
                        Expanded(
                          flex: 2,
                          child: SizedBox(
                            height: 46,
                            child: OutlinedButton(
                              onPressed: _resetFilters,
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.textPrimary,
                                side: const BorderSide(
                                  color: Color(0xFFCBD5E1),
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              child: const Text(
                                'Reset',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                      ],
                      Expanded(
                        flex: 3,
                        child: SizedBox(
                          height: 46,
                          child: ElevatedButton(
                            onPressed: _applyFilters,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            child: Text(
                              activeCount > 0
                                  ? 'Terapkan Filter ($activeCount)'
                                  : 'Terapkan Filter',
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
