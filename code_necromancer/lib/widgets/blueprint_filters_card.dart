import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'price_effort_slider.dart';

/// Model data hasil filter dari [BlueprintFiltersCard] (port native dari `TaskFilter`).
class BlueprintFilterData {
  final String search;
  final List<String> auditStatuses;
  final List<String> categories;
  final List<String> stacks;
  final List<String> publishers;
  final DateTime? dateFrom;
  final DateTime? dateTo;
  final int priceTierIndex;

  const BlueprintFilterData({
    this.search = '',
    this.auditStatuses = const [],
    this.categories = const [],
    this.stacks = const [],
    this.publishers = const [],
    this.dateFrom,
    this.dateTo,
    this.priceTierIndex = 5,
  });

  int get activeCount =>
      (search.trim().isNotEmpty ? 1 : 0) +
      (auditStatuses.isNotEmpty ? 1 : 0) +
      (categories.isNotEmpty ? 1 : 0) +
      (stacks.isNotEmpty ? 1 : 0) +
      (publishers.isNotEmpty ? 1 : 0) +
      (dateFrom != null || dateTo != null ? 1 : 0) +
      (priceTierIndex < kPriceTiers.length - 1 ? 1 : 0);

  bool get isEmpty => activeCount == 0;
}

/// Native Flutter port dari shadcn `TaskFilters` yang diadaptasi untuk CodeNecromancer.
///
/// Menyediakan:
/// - Shadcn Card header dengan counter filter aktif
/// - InputGroup pencarian dengan tombol clear
/// - Toggle buttons (default / outline) untuk Status Audit & Kategori
/// - Select dropdown multi-pilih + removable Badges untuk Tech Stack & Publisher
/// - Date picker range (Dari Tanggal / Sampai Tanggal)
/// - Separator + tombol Clear All
class BlueprintFiltersCard extends StatefulWidget {
  final BlueprintFilterData initialFilter;
  final List<String> availableStacks;
  final List<String> availablePublishers;
  final ValueChanged<BlueprintFilterData>? onFilterChange;

  const BlueprintFiltersCard({
    super.key,
    this.initialFilter = const BlueprintFilterData(),
    this.availableStacks = const [
      'Next.js',
      'Laravel',
      'Flutter',
      'FastAPI',
      'React',
      'Rust',
      'Go / Golang',
    ],
    this.availablePublishers = const [
      'NecroArch Studio',
      'Lazarus Vault Lab',
      'CodeNecromancer Official',
    ],
    this.onFilterChange,
  });

  @override
  State<BlueprintFiltersCard> createState() => BlueprintFiltersCardState();
}

class BlueprintFiltersCardState extends State<BlueprintFiltersCard> {
  static const List<String> _auditOptions = [
    'AST Verified',
    'Health 100%',
    'Docs & Tests',
    'Commercial',
  ];

  static const List<String> _categoryOptions = [
    'Populer',
    'Frontend',
    'Backend',
    'Mobile',
    'AI/ML',
  ];

  late final TextEditingController _searchController;
  late List<String> _auditStatuses;
  late List<String> _categories;
  late List<String> _stacks;
  late List<String> _publishers;
  DateTime? _dateFrom;
  DateTime? _dateTo;
  late int _priceTierIndex;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(text: widget.initialFilter.search);
    _auditStatuses = List<String>.from(widget.initialFilter.auditStatuses);
    _categories = List<String>.from(widget.initialFilter.categories);
    _stacks = List<String>.from(widget.initialFilter.stacks);
    _publishers = List<String>.from(widget.initialFilter.publishers);
    _dateFrom = widget.initialFilter.dateFrom;
    _dateTo = widget.initialFilter.dateTo;
    _priceTierIndex = widget.initialFilter.priceTierIndex;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  BlueprintFilterData get currentFilter => BlueprintFilterData(
        search: _searchController.text.trim(),
        auditStatuses: List.unmodifiable(_auditStatuses),
        categories: List.unmodifiable(_categories),
        stacks: List.unmodifiable(_stacks),
        publishers: List.unmodifiable(_publishers),
        dateFrom: _dateFrom,
        dateTo: _dateTo,
        priceTierIndex: _priceTierIndex,
      );

  void _emitChange() {
    widget.onFilterChange?.call(currentFilter);
  }

  void clearAll() {
    setState(() {
      _searchController.clear();
      _auditStatuses.clear();
      _categories.clear();
      _stacks.clear();
      _publishers.clear();
      _dateFrom = null;
      _dateTo = null;
      _priceTierIndex = kPriceTiers.length - 1;
    });
    _emitChange();
  }

  void _toggleItem(List<String> list, String item) {
    setState(() {
      if (list.contains(item)) {
        list.remove(item);
      } else {
        list.add(item);
      }
    });
    _emitChange();
  }

  Future<void> _pickDate({required bool isStart}) async {
    final now = DateTime.now();
    final initial = (isStart ? _dateFrom : _dateTo) ?? now;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.primary,
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: AppColors.textPrimary,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() {
        if (isStart) {
          _dateFrom = picked;
        } else {
          _dateTo = picked;
        }
      });
      _emitChange();
    }
  }

  String _formatDate(DateTime? d) {
    if (d == null) return '';
    final y = d.year.toString().padLeft(4, '0');
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '$y-$m-$day';
  }

  @override
  Widget build(BuildContext context) {
    final activeCount = currentFilter.activeCount;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // CardHeader (shadcn CardTitle + CardDescription)
            const Text(
              'Filters',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
                letterSpacing: -0.4,
                height: 1.15,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              activeCount > 0
                  ? '$activeCount active filter${activeCount != 1 ? 's' : ''}'
                  : 'No active filters',
              style: const TextStyle(
                fontSize: 13.5,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 18),

            // InputGroup: Search
            Container(
              height: 42,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFCBD5E1)),
              ),
              child: Row(
                children: [
                  const Padding(
                    padding: EdgeInsets.only(left: 12, right: 8),
                    child: Icon(
                      Icons.search_rounded,
                      size: 17,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      onChanged: (_) {
                        setState(() {});
                        _emitChange();
                      },
                      style: const TextStyle(
                        fontSize: 13.5,
                        color: AppColors.textPrimary,
                      ),
                      decoration: const InputDecoration(
                        hintText: 'Cari blueprint, stack, atau author…',
                        hintStyle: TextStyle(
                          fontSize: 13.5,
                          color: AppColors.textTertiary,
                        ),
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        filled: false,
                        isDense: true,
                        contentPadding: EdgeInsets.symmetric(vertical: 10),
                      ),
                    ),
                  ),
                  if (_searchController.text.isNotEmpty)
                    IconButton(
                      onPressed: () {
                        setState(() => _searchController.clear());
                        _emitChange();
                      },
                      icon: const Icon(
                        Icons.close_rounded,
                        size: 16,
                        color: AppColors.textSecondary,
                      ),
                      splashRadius: 16,
                      tooltip: 'Clear search',
                    ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // Grid 2-Kolom Responsif: Status Audit & Kategori
            LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth >= 420;
                final auditSection = _buildToggleSection(
                  label: 'Audit & Kualitas',
                  options: _auditOptions,
                  selected: _auditStatuses,
                  onToggle: (v) => _toggleItem(_auditStatuses, v),
                );
                final categorySection = _buildToggleSection(
                  label: 'Kategori',
                  options: _categoryOptions,
                  selected: _categories,
                  onToggle: (v) => _toggleItem(_categories, v),
                );

                if (wide) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: auditSection),
                      const SizedBox(width: 16),
                      Expanded(child: categorySection),
                    ],
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    auditSection,
                    const SizedBox(height: 16),
                    categorySection,
                  ],
                );
              },
            ),
            const SizedBox(height: 18),

            // Select + Removable Badges: Tech Stack
            if (widget.availableStacks.isNotEmpty) ...[
              _buildMultiSelectSection(
                label: 'Tech Stack',
                placeholder: 'Pilih tech stack',
                options: widget.availableStacks,
                selected: _stacks,
                onSelect: (v) => _toggleItem(_stacks, v),
                onRemove: (v) => _toggleItem(_stacks, v),
              ),
              const SizedBox(height: 16),
            ],

            // Select + Removable Badges: Publisher / Studio
            if (widget.availablePublishers.isNotEmpty) ...[
              _buildMultiSelectSection(
                label: 'Publisher / Studio',
                placeholder: 'Pilih publisher',
                options: widget.availablePublishers,
                selected: _publishers,
                onSelect: (v) => _toggleItem(_publishers, v),
                onRemove: (v) => _toggleItem(_publishers, v),
              ),
              const SizedBox(height: 16),
            ],

            // Slider Harga (Native EffortSlider dengan Pixel Trail & Sparks)
            const Text(
              'Rentang Harga (IDR)',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 8),
            PriceEffortSlider(
              selectedIndex: _priceTierIndex,
              recommendedIndex: 1,
              onChanged: (idx) {
                setState(() => _priceTierIndex = idx);
                _emitChange();
              },
            ),
            const SizedBox(height: 18),

            // Rentang Tanggal Rilis (2-Kolom: Dari & Sampai)
            Row(
              children: [
                Expanded(
                  child: _buildDateField(
                    label: 'Rilis Dari',
                    date: _dateFrom,
                    onTap: () => _pickDate(isStart: true),
                    onClear: () {
                      setState(() => _dateFrom = null);
                      _emitChange();
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildDateField(
                    label: 'Rilis Sampai',
                    date: _dateTo,
                    onTap: () => _pickDate(isStart: false),
                    onClear: () {
                      setState(() => _dateTo = null);
                      _emitChange();
                    },
                  ),
                ),
              ],
            ),

            // Separator + Footer Clear All (hanya muncul jika ada filter aktif)
            if (activeCount > 0) ...[
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Divider(height: 1, color: Color(0xFFE2E8F0)),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '$activeCount active filter${activeCount != 1 ? 's' : ''}',
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: clearAll,
                    icon: const Icon(Icons.close_rounded, size: 15),
                    label: const Text('Clear All'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.textPrimary,
                      side: const BorderSide(color: Color(0xFFCBD5E1)),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      minimumSize: const Size(0, 34),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      textStyle: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildToggleSection({
    required String label,
    required List<String> options,
    required List<String> selected,
    required ValueChanged<String> onToggle,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: options.map((opt) {
            final active = selected.contains(opt);
            return InkWell(
              onTap: () => onToggle(opt),
              borderRadius: BorderRadius.circular(8),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 140),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: active ? AppColors.textPrimary : Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: active
                        ? AppColors.textPrimary
                        : const Color(0xFFCBD5E1),
                  ),
                ),
                child: Text(
                  opt,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: active ? Colors.white : AppColors.textPrimary,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildMultiSelectSection({
    required String label,
    required String placeholder,
    required List<String> options,
    required List<String> selected,
    required ValueChanged<String> onSelect,
    required ValueChanged<String> onRemove,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          height: 42,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: const Color(0xFFCBD5E1)),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              isExpanded: true,
              value: null,
              hint: Text(
                placeholder,
                style: const TextStyle(
                  fontSize: 13.5,
                  color: AppColors.textTertiary,
                ),
              ),
              icon: const Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 18,
                color: AppColors.textSecondary,
              ),
              borderRadius: BorderRadius.circular(10),
              dropdownColor: Colors.white,
              items: options.map((opt) {
                final isPicked = selected.contains(opt);
                return DropdownMenuItem<String>(
                  value: opt,
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          opt,
                          style: const TextStyle(
                            fontSize: 13.5,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      if (isPicked)
                        const Icon(
                          Icons.check_rounded,
                          size: 16,
                          color: AppColors.primary,
                        ),
                    ],
                  ),
                );
              }).toList(),
              onChanged: (value) {
                if (value != null) onSelect(value);
              },
            ),
          ),
        ),
        if (selected.isNotEmpty) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: selected.map((item) {
              return Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      item,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(width: 5),
                    GestureDetector(
                      onTap: () => onRemove(item),
                      child: const Icon(
                        Icons.close_rounded,
                        size: 14,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ],
      ],
    );
  }

  Widget _buildDateField({
    required String label,
    required DateTime? date,
    required VoidCallback onTap,
    required VoidCallback onClear,
  }) {
    final text = _formatDate(date);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 8),
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: Container(
            height: 42,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFCBD5E1)),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.calendar_today_rounded,
                  size: 15,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    text.isNotEmpty ? text : 'YYYY-MM-DD',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: text.isNotEmpty
                          ? AppColors.textPrimary
                          : AppColors.textTertiary,
                    ),
                  ),
                ),
                if (date != null)
                  GestureDetector(
                    onTap: onClear,
                    child: const Icon(
                      Icons.close_rounded,
                      size: 15,
                      color: AppColors.textSecondary,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
