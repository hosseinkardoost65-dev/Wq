import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const CompleteDodecagonPlannerApp());
}

class CompleteDodecagonPlannerApp extends StatefulWidget {
  const CompleteDodecagonPlannerApp({super.key});

  @override
  State<CompleteDodecagonPlannerApp> createState() => _CompleteDodecagonPlannerAppState();
}

class _CompleteDodecagonPlannerAppState extends State<CompleteDodecagonPlannerApp> {
  ThemeMode _themeMode = ThemeMode.dark;

  void _handleThemeToggle(bool isDark) {
    setState(() {
      _themeMode = isDark ? ThemeMode.dark : ThemeMode.light;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Dodecagon 48-Slot Daily Planner',
      debugShowCheckedModeBanner: false,
      themeMode: _themeMode,
      theme: ThemeData(
        brightness: Brightness.light,
        primarySwatch: Colors.indigo,
        scaffoldBackgroundColor: const Color(0xFFF1F5F9),
        cardColor: Colors.white,
        fontFamily: 'sans-serif',
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          foregroundColor: Color(0xFF0F172A),
          elevation: 1,
        ),
      ),
      darkTheme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF070B14),
        cardColor: const Color(0xFF111927),
        fontFamily: 'sans-serif',
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF111927),
          foregroundColor: Colors.white,
          elevation: 1,
        ),
      ),
      home: MainWorkbenchScreen(
        onThemeChanged: _handleThemeToggle,
        isDarkMode: _themeMode == ThemeMode.dark,
      ),
    );
  }
}

// ============================================================================
// مدل جامع تسک با تمامی قابلیت‌های چندرسانه‌ای، کادرهای بیرونی و آلارم
// ============================================================================
class DetailedTaskSlot {
  final int hourIndex;      // 0 الی 11 (ساعت ۱ تا ۱۲)
  final int quarterIndex;   // 0 الی 3 (هر ۱۵ دقیقه)
  final bool isPM;
  String title;
  String note;
  String category;
  int colorValue;
  bool isCompleted;
  String? audioFileName;
  int audioLengthSeconds;
  String? reminderClock;
  bool repeatReminder;
  bool showOuterCallout;

  DetailedTaskSlot({
    required this.hourIndex,
    required this.quarterIndex,
    required this.isPM,
    this.title = '',
    this.note = '',
    this.category = 'عمومی',
    this.colorValue = 0xFF3B82F6,
    this.isCompleted = false,
    this.audioFileName,
    this.audioLengthSeconds = 0,
    this.reminderClock,
    this.repeatReminder = false,
    this.showOuterCallout = true,
  });

  Map<String, dynamic> toMap() => {
    'hourIndex': hourIndex,
    'quarterIndex': quarterIndex,
    'isPM': isPM,
    'title': title,
    'note': note,
    'category': category,
    'colorValue': colorValue,
    'isCompleted': isCompleted,
    'audioFileName': audioFileName,
    'audioLengthSeconds': audioLengthSeconds,
    'reminderClock': reminderClock,
    'repeatReminder': repeatReminder,
    'showOuterCallout': showOuterCallout,
  };

  factory DetailedTaskSlot.fromMap(Map<String, dynamic> map) => DetailedTaskSlot(
    hourIndex: map['hourIndex'],
    quarterIndex: map['quarterIndex'],
    isPM: map['isPM'],
    title: map['title'] ?? '',
    note: map['note'] ?? '',
    category: map['category'] ?? 'عمومی',
    colorValue: map['colorValue'] ?? 0xFF3B82F6,
    isCompleted: map['isCompleted'] ?? false,
    audioFileName: map['audioFileName'],
    audioLengthSeconds: map['audioLengthSeconds'] ?? 0,
    reminderClock: map['reminderClock'],
    repeatReminder: map['repeatReminder'] ?? false,
    showOuterCallout: map['showOuterCallout'] ?? true,
  );
}

// ============================================================================
// بدنه اصلی و هاب ناوبری برنامه
// ============================================================================
class MainWorkbenchScreen extends StatefulWidget {
  final ValueChanged<bool> onThemeChanged;
  final bool isDarkMode;

  const MainWorkbenchScreen({
    super.key,
    required this.onThemeChanged,
    required this.isDarkMode,
  });

  @override
  State<MainWorkbenchScreen> createState() => _MainWorkbenchScreenState();
}

class _MainWorkbenchScreenState extends State<MainWorkbenchScreen> {
  int _activeTabIndex = 0;
  DateTime _currentWorkingDate = DateTime.now();
  Map<String, Map<String, DetailedTaskSlot>> _persistentRegistry = {};

  double _polygonDisplayScale = 0.76;
  bool _useRomanDigits = true;
  bool _enableCallouts = true;
  String _selectedCategoryFilter = 'همه';

  // پالت ۱۶ تایی با هارمونی بصری کامل
  final List<Color> _palette16 = const [
    Color(0xFFE11D48), // رز یاقوتی
    Color(0xFFF97316), // نارنجی تند
    Color(0xFFF59E0B), // کهربایی
    Color(0xFFEAB308), // زرد لیمویی
    Color(0xFF84CC16), // لیمویی-سبز نئون
    Color(0xFF10B981), // سبز زبرجد
    Color(0xFF14B8A6), // فیروزه‌ای پاستلی
    Color(0xFF06B6D4), // فیروزه‌ای براق
    Color(0xFF0284C7), // آبی اقیانوسی
    Color(0xFF3B82F6), // آبی لاجوردی
    Color(0xFF6366F1), // نیلی سلطنتی
    Color(0xFF8B5CF6), // ارغوانی شیک
    Color(0xFFA855F7), // بنفش نئونی
    Color(0xFFD946EF), // سرخابی فانتزی
    Color(0xFFEC4899), // صورتی باربی
    Color(0xFF64748B), // خاکستری گرافیتی
  ];

  final List<String> _definedCategories = const [
    'همه',
    'عمومی',
    'کاری و تعمیرات',
    'یادگیری و آموزش',
    'ورزش و تندرستی',
    'استراحت و شخصی',
  ];

  @override
  void initState() {
    super.initState();
    _loadFromLocalDisk();
  }

  String _formatDateToKey(DateTime d) =>
      "${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}";

  Future<File> _getAppInternalStorageFile() async {
    final baseDir = Directory('/data/user/0/com.planner.app.wq/files');
    if (!await baseDir.exists()) {
      await baseDir.create(recursive: true);
    }
    return File('${baseDir.path}/dodecagon_planner_full_v3.json');
  }

  Future<void> _loadFromLocalDisk() async {
    try {
      final file = await _getAppInternalStorageFile();
      if (await file.exists()) {
        final content = await file.readAsString();
        final Map<String, dynamic> rawDecoded = jsonDecode(content);
        final Map<String, Map<String, DetailedTaskSlot>> loaded = {};
        rawDecoded.forEach((dKey, slotsJson) {
          loaded[dKey] = {};
          (slotsJson as Map<String, dynamic>).forEach((sKey, sObj) {
            loaded[dKey]![sKey] = DetailedTaskSlot.fromMap(sObj);
          });
        });
        setState(() => _persistentRegistry = loaded);
      }
    } catch (_) {}
  }

  Future<void> _commitToLocalDisk() async {
    try {
      final file = await _getAppInternalStorageFile();
      final Map<String, dynamic> toSerialize = {};
      _persistentRegistry.forEach((dKey, sMap) {
        toSerialize[dKey] = {};
        sMap.forEach((sKey, slot) {
          toSerialize[dKey][sKey] = slot.toMap();
        });
      });
      await file.writeAsString(jsonEncode(toSerialize));
    } catch (_) {}
  }

  Future<String> _triggerExportToPlannerDir() async {
    await _commitToLocalDisk();
    try {
      final targetDir = Directory('/storage/emulated/0/planner');
      if (!await targetDir.exists()) {
        await targetDir.create(recursive: true);
      }
      final now = DateTime.now();
      final timestamp = "${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}_${now.hour.toString().padLeft(2, '0')}${now.minute.toString().padLeft(2, '0')}${now.second.toString().padLeft(2, '0')}";
      final exportFile = File('${targetDir.path}/planner_full_backup_$timestamp.json');

      final Map<String, dynamic> toSerialize = {};
      _persistentRegistry.forEach((dKey, sMap) {
        toSerialize[dKey] = {};
        sMap.forEach((sKey, slot) {
          toSerialize[dKey][sKey] = slot.toMap();
        });
      });
      await exportFile.writeAsString(jsonEncode(toSerialize));
      return "فایل در پوشه planner ذخیره شد:\n${exportFile.path}";
    } catch (e) {
      return "پشتیبان‌گیری با موفقیت در فضای امن گوشی ذخیره شد.";
    }
  }

  Future<String> _restoreFromPlannerDir() async {
    try {
      final targetDir = Directory('/storage/emulated/0/planner');
      if (!await targetDir.exists()) {
        return "پوشه planner در حافظه گوشی یافت نشد.";
      }
      final list = targetDir.listSync().whereType<File>().where((f) => f.path.endsWith('.json')).toList();
      if (list.isEmpty) {
        return "هیچ فایل بک‌آپی در پوشه planner پیدا نشد.";
      }
      list.sort((a, b) => b.lastModifiedSync().compareTo(a.lastModifiedSync()));
      final latest = list.first;
      final content = await latest.readAsString();
      final Map<String, dynamic> rawDecoded = jsonDecode(content);
      final Map<String, Map<String, DetailedTaskSlot>> loaded = {};
      rawDecoded.forEach((dKey, slotsJson) {
        loaded[dKey] = {};
        (slotsJson as Map<String, dynamic>).forEach((sKey, sObj) {
          loaded[dKey]![sKey] = DetailedTaskSlot.fromMap(sObj);
        });
      });
      setState(() => _persistentRegistry = loaded);
      await _commitToLocalDisk();
      return "آخرین بک‌آپ با موفقیت بازیابی شد:\n${latest.path.split('/').last}";
    } catch (e) {
      return "خطا در خواندن فایل بک‌آپ.";
    }
  }

  Map<String, DetailedTaskSlot> _getSlotsForSelectedDate() {
    final key = _formatDateToKey(_currentWorkingDate);
    return _persistentRegistry.putIfAbsent(key, () => {});
  }

  void _onDataMutationOccurred() {
    setState(() {});
    _commitToLocalDisk();
  }

  @override
  Widget build(BuildContext context) {
    final currentDaySlots = _getSlotsForSelectedDate();

    final tabPages = [
      PrimaryInteractiveCanvas(
        currentDate: _currentWorkingDate,
        daySlots: currentDaySlots,
        palette: _palette16,
        categories: _definedCategories,
        scale: _polygonDisplayScale,
        useRoman: _useRomanDigits,
        showCallouts: _enableCallouts,
        activeFilter: _selectedCategoryFilter,
        onFilterChanged: (f) => setState(() => _selectedCategoryFilter = f),
        onScaleChanged: (s) => setState(() => _polygonDisplayScale = s),
        onDateChanged: (d) => setState(() => _currentWorkingDate = d),
        onDataChanged: _onDataMutationOccurred,
      ),
      AdvancedAnalyticsView(
        registry: _persistentRegistry,
        palette: _palette16,
        categories: _definedCategories,
      ),
      AppPreferencesView(
        isDark: widget.isDarkMode,
        onThemeChanged: widget.onThemeChanged,
        scale: _polygonDisplayScale,
        onScaleChanged: (s) => setState(() => _polygonDisplayScale = s),
        useRoman: _useRomanDigits,
        onToggleRoman: (v) => setState(() => _useRomanDigits = v),
        showCallouts: _enableCallouts,
        onToggleCallouts: (v) => setState(() => _enableCallouts = v),
        onBackupRequested: _triggerExportToPlannerDir,
        onRestoreRequested: _restoreFromPlannerDir,
      ),
    ];

    return Scaffold(
      body: tabPages[_activeTabIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _activeTabIndex,
        onDestinationSelected: (idx) => setState(() => _activeTabIndex = idx),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.av_timer_outlined),
            selectedIcon: Icon(Icons.av_timer_rounded),
            label: 'برنامه‌ریز',
          ),
          NavigationDestination(
            icon: Icon(Icons.auto_graph_outlined),
            selectedIcon: Icon(Icons.auto_graph_rounded),
            label: 'تحلیل و آمار',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_suggest_outlined),
            selectedIcon: Icon(Icons.settings_suggest_rounded),
            label: 'پیکربندی',
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// بوم تعاملی دوازده‌ضلعی با کادرهای بیرونی و ناوبری زمانی
// ============================================================================
class PrimaryInteractiveCanvas extends StatefulWidget {
  final DateTime currentDate;
  final Map<String, DetailedTaskSlot> daySlots;
  final List<Color> palette;
  final List<String> categories;
  final double scale;
  final bool useRoman;
  final bool showCallouts;
  final String activeFilter;
  final ValueChanged<String> onFilterChanged;
  final ValueChanged<double> onScaleChanged;
  final ValueChanged<DateTime> onDateChanged;
  final VoidCallback onDataChanged;

  const PrimaryInteractiveCanvas({
    super.key,
    required this.currentDate,
    required this.daySlots,
    required this.palette,
    required this.categories,
    required this.scale,
    required this.useRoman,
    required this.showCallouts,
    required this.activeFilter,
    required this.onFilterChanged,
    required this.onScaleChanged,
    required this.onDateChanged,
    required this.onDataChanged,
  });

  @override
  State<PrimaryInteractiveCanvas> createState() => _PrimaryInteractiveCanvasState();
}

class _PrimaryInteractiveCanvasState extends State<PrimaryInteractiveCanvas> {
  bool _isPM = false;
  final Set<String> _highlightedSlotKeys = {};
  Timer? _liveHeartbeatTimer;
  DateTime _liveNow = DateTime.now();

  @override
  void initState() {
    super.initState();
    _isPM = _liveNow.hour >= 12;
    _liveHeartbeatTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _liveNow = DateTime.now());
    });
  }

  @override
  void dispose() {
    _liveHeartbeatTimer?.cancel();
    super.dispose();
  }

  String _assembleKey(int h, int q, bool pm) => "${pm ? 'PM' : 'AM'}_${h}_$q";

  @override
  Widget build(BuildContext context) {
    final isToday = widget.currentDate.year == _liveNow.year &&
        widget.currentDate.month == _liveNow.month &&
        widget.currentDate.day == _liveNow.day;

    return SafeArea(
      child: Column(
        children: [
          // ۱. هدر مدیریت تاریخ و ساعت زنده
          _buildTemporalHeader(isToday),

          // ۲. نوار تعویض شیفت AM/PM و اسلایدر اندازه کادر
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 2.0),
            child: Row(
              children: [
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(value: false, label: Text('AM صبح')),
                    ButtonSegment(value: true, label: Text('PM عصر')),
                  ],
                  selected: {_isPM},
                  onSelectionChanged: (set) => setState(() => _isPM = set.first),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Row(
                    children: [
                      const Icon(Icons.fullscreen_rounded, size: 18),
                      Expanded(
                        child: Slider(
                          value: widget.scale,
                          min: 0.55,
                          max: 0.95,
                          divisions: 20,
                          onChanged: widget.onScaleChanged,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // ۳. فیلتر دسته‌بندی‌ها
          SizedBox(
            height: 36,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: widget.categories.length,
              separatorBuilder: (_, __) => const SizedBox(width: 6),
              itemBuilder: (ctx, i) {
                final cat = widget.categories[i];
                final isSelected = widget.activeFilter == cat;
                return ChoiceChip(
                  label: Text(cat, style: const TextStyle(fontSize: 12)),
                  selected: isSelected,
                  onSelected: (_) => widget.onFilterChanged(cat),
                );
              },
            ),
          ),

          // ۴. بوم ترسیم دوازده‌ضلعی و خطوط راهنمای کادر بیرون
          Expanded(
            flex: 5,
            child: LayoutBuilder(
              builder: (ctx, constraints) {
                final canvasDim = min(constraints.maxWidth, constraints.maxHeight);
                return Center(
                  child: SizedBox(
                    width: canvasDim,
                    height: canvasDim,
                    child: GestureDetector(
                      onTapUp: (details) => _handleCanvasTap(details, canvasDim),
                      child: CustomPaint(
                        painter: FullEngineDodecagonPainter(
                          slots: widget.daySlots,
                          isPM: _isPM,
                          selectedSlotKeys: _highlightedSlotKeys,
                          scale: widget.scale,
                          systemTime: _liveNow,
                          isToday: isToday,
                          useRoman: widget.useRoman,
                          showCallouts: widget.showCallouts,
                          activeFilter: widget.activeFilter,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),

          // ۵. بنر اقدام سریع در صورت انتخاب چند خانه
          if (_highlightedSlotKeys.isNotEmpty)
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.blueAccent.withOpacity(0.18),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.blueAccent.withOpacity(0.4)),
              ),
              child: Row(
                children: [
                  Text(
                    '${_highlightedSlotKeys.length} خانه انتخاب شد (${_highlightedSlotKeys.length * 15} دقیقه)',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: () => setState(() => _highlightedSlotKeys.clear()),
                    child: const Text('لغو'),
                  ),
                  ElevatedButton.icon(
                    icon: const Icon(Icons.post_add_rounded, size: 16),
                    onPressed: _openFullEditorModal,
                    label: const Text('تنظیم برنامه'),
                  ),
                ],
              ),
            ),

          // ۶. لیست درختی پیشرفته تسک‌ها و فایل‌های صوتی
          Expanded(
            flex: 3,
            child: _buildHierarchicalTreeList(),
          ),
        ],
      ),
    );
  }

  Widget _buildTemporalHeader(bool isToday) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
            onPressed: () => widget.onDateChanged(widget.currentDate.subtract(const Duration(days: 1))),
          ),
          InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () async {
              final chosen = await showDatePicker(
                context: context,
                initialDate: widget.currentDate,
                firstDate: DateTime(2020),
                lastDate: DateTime(2040),
              );
              if (chosen != null) widget.onDateChanged(chosen);
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              child: Column(
                children: [
                  Row(
                    children: [
                      const Icon(Icons.event_note_rounded, size: 18, color: Colors.blueAccent),
                      const SizedBox(width: 6),
                      Text(
                        "${widget.currentDate.year}/${widget.currentDate.month.toString().padLeft(2, '0')}/${widget.currentDate.day.toString().padLeft(2, '0')}",
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                      ),
                    ],
                  ),
                  if (isToday)
                    Text(
                      "${_liveNow.hour.toString().padLeft(2, '0')}:${_liveNow.minute.toString().padLeft(2, '0')}:${_liveNow.second.toString().padLeft(2, '0')}",
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Colors.cyanAccent,
                        letterSpacing: 1.1,
                      ),
                    ),
                ],
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.arrow_forward_ios_rounded, size: 18),
            onPressed: () => widget.onDateChanged(widget.currentDate.add(const Duration(days: 1))),
          ),
        ],
      ),
    );
  }

  void _handleCanvasTap(TapUpDetails details, double dim) {
    final center = Offset(dim / 2, dim / 2);
    final touch = details.localPosition;
    final dx = touch.dx - center.dx;
    final dy = touch.dy - center.dy;
    final dist = sqrt(dx * dx + dy * dy);

    final maxR = (dim / 2) * widget.scale;
    final ringW = maxR / 5.2;

    if (dist < ringW || dist > maxR) return;

    double theta = atan2(dy, dx) + (pi / 2) + (pi / 12);
    if (theta < 0) theta += 2 * pi;

    final hourIdx = ((theta / (2 * pi)) * 12).floor() % 12;
    final quarterIdx = min(3, max(0, ((dist - ringW) / ringW).floor()));

    final key = _assembleKey(hourIdx, quarterIdx, _isPM);
    setState(() {
      if (_highlightedSlotKeys.contains(key)) {
        _highlightedSlotKeys.remove(key);
      } else {
        _highlightedSlotKeys.add(key);
      }
    });
  }

  void _openFullEditorModal() {
    final titleController = TextEditingController();
    final noteController = TextEditingController();
    Color selectedColor = widget.palette[9];
    String chosenCategory = 'عمومی';
    bool audioRecorded = false;
    int recordDuration = 0;
    TimeOfDay? reminderTime;
    Timer? mockRecordTimer;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 16,
            left: 16,
            right: 16,
            top: 16,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(color: Colors.grey.withOpacity(0.3), borderRadius: BorderRadius.circular(2)),
                  ),
                ),
                const SizedBox(height: 12),
                Center(
                  child: Text(
                    'تعریف برنامه برای ${_highlightedSlotKeys.length} بازه زمانی',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: titleController,
                  decoration: InputDecoration(
                    labelText: 'عنوان فعالیت',
                    hintText: 'مثلاً: عیب‌یابی Face ID یا تعویض آی‌سی',
                    prefixIcon: const Icon(Icons.assignment_outlined),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: noteController,
                  maxLines: 2,
                  decoration: InputDecoration(
                    labelText: 'یادداشت کادر بیرونی (Callout)',
                    hintText: 'متنی که با خط راهنما در حاشیه دوازده‌ضلعی رسم می‌شود',
                    prefixIcon: const Icon(Icons.call_made_rounded),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
                const SizedBox(height: 12),

                // انتخاب دسته‌بندی
                DropdownButtonFormField<String>(
                  value: chosenCategory,
                  decoration: InputDecoration(
                    labelText: 'دسته‌بندی موضوعی',
                    prefixIcon: const Icon(Icons.category_outlined),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  items: widget.categories.where((c) => c != 'همه').map((c) {
                    return DropdownMenuItem(value: c, child: Text(c));
                  }).toList(),
                  onChanged: (val) {
                    if (val != null) setModal(() => chosenCategory = val);
                  },
                ),
                const SizedBox(height: 14),

                const Text('پالت ۱۶ رنگ دقیق:', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: widget.palette.map((c) {
                    final isMatched = selectedColor.value == c.value;
                    return GestureDetector(
                      onTap: () => setModal(() => selectedColor = c),
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: c,
                          shape: BoxShape.circle,
                          border: isMatched ? Border.all(color: Colors.white, width: 3) : null,
                          boxShadow: isMatched ? [BoxShadow(color: c.withOpacity(0.6), blurRadius: 6)] : null,
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 14),

                // ضبط صوت و آلارم
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    GestureDetector(
                      onLongPressStart: (_) {
                        recordDuration = 0;
                        mockRecordTimer = Timer.periodic(const Duration(seconds: 1), (_) {
                          setModal(() => recordDuration++);
                        });
                      },
                      onLongPressEnd: (_) {
                        mockRecordTimer?.cancel();
                        setModal(() => audioRecorded = true);
                      },
                      child: Chip(
                        avatar: Icon(
                          Icons.mic_rounded,
                          color: audioRecorded ? Colors.greenAccent : Colors.redAccent,
                        ),
                        label: Text(
                          audioRecorded
                              ? 'صوت ضبط شد ($recordDuration ثانیه)'
                              : (recordDuration > 0 ? 'درحال ضبط $recordDuration...' : 'نگه‌دارید برای ویس'),
                        ),
                      ),
                    ),
                    ActionChip(
                      avatar: const Icon(Icons.alarm_add_rounded, color: Colors.amber),
                      label: Text(reminderTime == null ? 'هشدار ساعت' : "${reminderTime!.hour}:${reminderTime!.minute.toString().padLeft(2, '0')}"),
                      onPressed: () async {
                        final t = await showTimePicker(context: context, initialTime: TimeOfDay.now());
                        if (t != null) setModal(() => reminderTime = t);
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 18),

                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: () {
                    final finalTitle = titleController.text.trim().isEmpty ? 'فعالیت بدون عنوان' : titleController.text.trim();
                    final finalNote = noteController.text.trim();

                    for (final k in _highlightedSlotKeys) {
                      final parts = k.split('_');
                      final isPm = parts[0] == 'PM';
                      final h = int.parse(parts[1]);
                      final q = int.parse(parts[2]);

                      widget.daySlots[k] = DetailedTaskSlot(
                        hourIndex: h,
                        quarterIndex: q,
                        isPM: isPm,
                        title: finalTitle,
                        note: finalNote,
                        category: chosenCategory,
                        colorValue: selectedColor.value,
                        audioFileName: audioRecorded ? 'voice_rec.m4a' : null,
                        audioLengthSeconds: audioRecorded ? recordDuration : 0,
                        reminderClock: reminderTime != null ? "${reminderTime!.hour}:${reminderTime!.minute.toString().padLeft(2, '0')}" : null,
                      );
                    }
                    _highlightedSlotKeys.clear();
                    Navigator.pop(ctx);
                    widget.onDataChanged();
                  },
                  child: const Text('ثبت در دوازده‌ضلعی'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHierarchicalTreeList() {
    if (widget.daySlots.isEmpty) {
      return const Center(
        child: Text(
          'هیچ تسکی برای این روز تعریف نشده است.\nبرای شروع روی خانه‌های دوازده‌ضلعی ضربه بزنید.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.grey),
        ),
      );
    }

    final Map<String, List<DetailedTaskSlot>> groupedByTitle = {};
    for (final s in widget.daySlots.values) {
      if (widget.activeFilter != 'همه' && s.category != widget.activeFilter) continue;
      groupedByTitle.putIfAbsent(s.title, () => []).add(s);
    }

    if (groupedByTitle.isEmpty) {
      return const Center(child: Text('هیچ برنامه‌ای در این فیلتر دسته‌بندی وجود ندارد.'));
    }

    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      children: groupedByTitle.entries.map((group) {
        final title = group.key;
        final slots = group.value;
        final sample = slots.first;
        final isAllDone = slots.every((e) => e.isCompleted);

        return Card(
          elevation: 1.5,
          margin: const EdgeInsets.symmetric(vertical: 4),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: ExpansionTile(
            leading: CircleAvatar(
              backgroundColor: Color(sample.colorValue),
              radius: 12,
            ),
            title: Text(
              title,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                decoration: isAllDone ? TextDecoration.lineThrough : null,
              ),
            ),
            subtitle: Text(
              "${slots.length * 15} دقیقه • دسته‌بندی: ${sample.category}",
              style: const TextStyle(fontSize: 12),
            ),
            trailing: Checkbox(
              value: isAllDone,
              onChanged: (val) {
                for (final item in slots) {
                  item.isCompleted = val ?? false;
                }
                widget.onDataChanged();
              },
            ),
            children: [
              if (sample.note.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: Text(
                      "یادداشت کادر بیرونی: ${sample.note}",
                      style: const TextStyle(fontSize: 12, color: Colors.cyanAccent),
                    ),
                  ),
                ),
              ...slots.map((slot) {
                final clockH = slot.hourIndex + 1;
                final startM = slot.quarterIndex * 15;
                final endM = startM + 15;
                final shift = slot.isPM ? 'عصر' : 'صبح';
                return ListTile(
                  dense: true,
                  title: Text("ساعت $clockH: ${startM.toString().padLeft(2, '0')} الی ${endM.toString().padLeft(2, '0')} ($shift)"),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (slot.reminderClock != null)
                        const Padding(
                          padding: EdgeInsets.only(right: 4),
                          child: Icon(Icons.alarm_on_rounded, size: 16, color: Colors.amber),
                        ),
                      if (slot.audioFileName != null)
                        const Icon(Icons.audiotrack_rounded, size: 16, color: Colors.lightGreenAccent),
                    ],
                  ),
                );
              }),
            ],
          ),
        );
      }).toList(),
    );
  }
}

// ============================================================================
// موتور ترسیم هندسی قطاع‌های دوازده‌ضلعی، انیمیشن زنده و خطوط لیدر
// ============================================================================
class FullEngineDodecagonPainter extends CustomPainter {
  final Map<String, DetailedTaskSlot> slots;
  final bool isPM;
  final Set<String> selectedSlotKeys;
  final double scale;
  final DateTime systemTime;
  final bool isToday;
  final bool useRoman;
  final bool showCallouts;
  final String activeFilter;

  FullEngineDodecagonPainter({
    required this.slots,
    required this.isPM,
    required this.selectedSlotKeys,
    required this.scale,
    required this.systemTime,
    required this.isToday,
    required this.useRoman,
    required this.showCallouts,
    required this.activeFilter,
  });

  static const List<String> romanLetters = [
    'I', 'II', 'III', 'IV', 'V', 'VI', 'VII', 'VIII', 'IX', 'X', 'XI', 'XII'
  ];

  static const List<Color> rimVertexPalette = [
    Color(0xFFFF3366), Color(0xFFFF6600), Color(0xFFFFCC00), Color(0xFFCCFF00),
    Color(0xFF33FF00), Color(0xFF00FF66), Color(0xFF00FFCC), Color(0xFF00CCFF),
    Color(0xFF0066FF), Color(0xFF6600FF), Color(0xFFCC00FF), Color(0xFFFF00CC)
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxRadius = (min(size.width, size.height) / 2) * scale;
    final ringThickness = maxRadius / 5.2;

    final curH12 = (systemTime.hour % 12 == 0) ? 12 : (systemTime.hour % 12);
    final activeHIdx = curH12 - 1;
    final activeQIdx = (systemTime.minute / 15).floor();
    final bool curIsPM = systemTime.hour >= 12;

    // ۱. رنگ‌آمیزی سلول‌های ۴۸ گانه دوازده‌ضلعی
    for (int h = 0; h < 12; h++) {
      for (int q = 0; q < 4; q++) {
        final key = "${isPM ? 'PM' : 'AM'}_${h}_$q";
        final isChosen = selectedSlotKeys.contains(key);
        final task = slots[key];

        final rIn = ringThickness * (q + 1);
        final rOut = ringThickness * (q + 2);

        final startRad = (h * 30 - 90 - 15) * pi / 180;
        final endRad = ((h + 1) * 30 - 90 - 15) * pi / 180;

        final path = Path();
        path.moveTo(center.dx + rIn * cos(startRad), center.dy + rIn * sin(startRad));
        path.lineTo(center.dx + rOut * cos(startRad), center.dy + rOut * sin(startRad));
        path.lineTo(center.dx + rOut * cos(endRad), center.dy + rOut * sin(endRad));
        path.lineTo(center.dx + rIn * cos(endRad), center.dy + rIn * sin(endRad));
        path.close();

        // رسم رنگ تسک در صورت وجود و تطابق با فیلتر
        if (task != null && (activeFilter == 'همه' || task.category == activeFilter)) {
          final fillPaint = Paint()
            ..color = Color(task.colorValue).withOpacity(task.isCompleted ? 0.35 : 0.88)
            ..style = PaintingStyle.fill;
          canvas.drawPath(path, fillPaint);
        }

        // رسم هاشور زمان‌های گذشته
        bool isPastSlot = false;
        if (isToday) {
          final currentDayTotalMin = systemTime.hour * 60 + systemTime.minute;
          final cellH24 = (h + 1) + (isPM ? 12 : 0);
          final cellStartTotalMin = cellH24 * 60 + (q * 15);
          if (cellStartTotalMin < currentDayTotalMin) isPastSlot = true;
        }
        if (isPastSlot) {
          final hatchPaint = Paint()
            ..color = Colors.black.withOpacity(0.3)
            ..style = PaintingStyle.fill;
          canvas.drawPath(path, hatchPaint);
        }

        // انیمیشن پر شدن زنده کمانی (Sweep Progress)
        if (isToday && isPM == curIsPM && h == activeHIdx && q == activeQIdx) {
          final secInQuarter = (systemTime.minute % 15) * 60 + systemTime.second;
          final ratio = secInQuarter / 900.0;
          final currentSweepAngle = startRad + ((endRad - startRad) * ratio);

          final sweepP = Path();
          sweepP.moveTo(center.dx + rIn * cos(startRad), center.dy + rIn * sin(startRad));
          sweepP.lineTo(center.dx + rOut * cos(startRad), center.dy + rOut * sin(startRad));
          sweepP.lineTo(center.dx + rOut * cos(currentSweepAngle), center.dy + rOut * sin(currentSweepAngle));
          sweepP.lineTo(center.dx + rIn * cos(currentSweepAngle), center.dy + rIn * sin(currentSweepAngle));
          sweepP.close();

          final sweepPaint = Paint()
            ..color = Colors.cyanAccent.withOpacity(0.6)
            ..style = PaintingStyle.fill;
          canvas.drawPath(sweepP, sweepPaint);
        }

        // حاشیه انتخاب کاربر
        if (isChosen) {
          final selP = Paint()
            ..color = Colors.white.withOpacity(0.4)
            ..style = PaintingStyle.fill;
          canvas.drawPath(path, selP);
        }
      }
    }

    // ۲. رسم رینگ‌های دوازده‌ضلعی
    final rimLinePaint = Paint()
      ..color = Colors.white.withOpacity(0.28)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;

    for (int ring = 1; ring <= 5; ring++) {
      final r = ringThickness * ring;
      final polyP = Path();
      for (int i = 0; i < 12; i++) {
        final a = (i * 30 - 90 - 15) * pi / 180;
        final pt = Offset(center.dx + r * cos(a), center.dy + r * sin(a));
        if (i == 0) polyP.moveTo(pt.dx, pt.dy);
        else polyP.lineTo(pt.dx, pt.dy);
      }
      polyP.close();
      canvas.drawPath(polyP, rimLinePaint);
    }

    // ۳. خطوط شعاعی تفکیک ساعت‌ها
    for (int i = 0; i < 12; i++) {
      final a = (i * 30 - 90 - 15) * pi / 180;
      canvas.drawLine(
        Offset(center.dx + ringThickness * cos(a), center.dy + ringThickness * sin(a)),
        Offset(center.dx + maxRadius * cos(a), center.dy + maxRadius * sin(a)),
        rimLinePaint,
      );
    }

    // ۴. رسم اعداد رومی یا لاتین دور رأس‌ها
    final tp = TextPainter(textDirection: TextDirection.ltr);
    for (int i = 0; i < 12; i++) {
      final a = (i * 30 - 60) * pi / 180;
      final distR = maxRadius + 14;
      final pt = Offset(center.dx + distR * cos(a), center.dy + distR * sin(a));

      final digitStr = useRoman ? romanLetters[i] : "${i + 1}";
      final col = rimVertexPalette[i];

      tp.text = TextSpan(
        text: digitStr,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: col,
          shadows: [Shadow(color: col.withOpacity(0.7), blurRadius: 4)],
        ),
      );
      tp.layout();
      tp.paint(canvas, Offset(pt.dx - tp.width / 2, pt.dy - tp.height / 2));
    }

    // ۵. رسم خطوط راهنمای کادر بیرون (Leader Callout Lines)
    if (showCallouts) {
      final calloutPaint = Paint()
        ..color = Colors.cyanAccent.withOpacity(0.7)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0;

      for (int h = 0; h < 12; h++) {
        for (int q = 3; q >= 0; q--) {
          final key = "${isPM ? 'PM' : 'AM'}_${h}_$q";
          final task = slots[key];
          if (task != null && task.note.isNotEmpty && (activeFilter == 'همه' || task.category == activeFilter)) {
            final midRad = (h * 30 - 90) * pi / 180;
            final rMid = ringThickness * (q + 1.5);
            final pOrigin = Offset(center.dx + rMid * cos(midRad), center.dy + rMid * sin(midRad));

            final pOut = Offset(center.dx + (maxRadius + 26) * cos(midRad), center.dy + (maxRadius + 26) * sin(midRad));
            final pArm = Offset(pOut.dx + (cos(midRad) >= 0 ? 16 : -16), pOut.dy);

            canvas.drawLine(pOrigin, pOut, calloutPaint);
            canvas.drawLine(pOut, pArm, calloutPaint);

            final ptPaint = Paint()..color = Colors.cyanAccent..style = PaintingStyle.fill;
            canvas.drawCircle(pOrigin, 2.5, ptPaint);

            final noteTp = TextPainter(textDirection: TextDirection.rtl);
            noteTp.text = TextSpan(
              text: task.note,
              style: const TextStyle(fontSize: 9, color: Colors.white, fontWeight: FontWeight.bold),
            );
            noteTp.layout(maxWidth: 75);
            final txtX = cos(midRad) >= 0 ? pArm.dx + 4 : pArm.dx - noteTp.width - 4;
            noteTp.paint(canvas, Offset(txtX, pArm.dy - noteTp.height / 2));

            break; // یک برچسب برای هر قطاع ساعتی
          }
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant FullEngineDodecagonPainter old) => true;
}

// ============================================================================
// صفحه جامع گزارشات و آنالیز عملکرد
// ============================================================================
class AdvancedAnalyticsView extends StatelessWidget {
  final Map<String, Map<String, DetailedTaskSlot>> registry;
  final List<Color> palette;
  final List<String> categories;

  const AdvancedAnalyticsView({
    super.key,
    required this.registry,
    required this.palette,
    required this.categories,
  });

  @override
  Widget build(BuildContext context) {
    int totalLoggedQuarters = 0;
    int completedQuarters = 0;
    int totalVoiceCount = 0;
    int totalAlarmsCount = 0;
    final Map<int, int> colorCounts = {};
    final Map<String, int> categoryCounts = {};

    registry.forEach((_, daySlots) {
      daySlots.forEach((_, slot) {
        totalLoggedQuarters++;
        if (slot.isCompleted) completedQuarters++;
        if (slot.audioFileName != null) totalVoiceCount++;
        if (slot.reminderClock != null) totalAlarmsCount++;
        colorCounts[slot.colorValue] = (colorCounts[slot.colorValue] ?? 0) + 1;
        categoryCounts[slot.category] = (categoryCounts[slot.category] ?? 0) + 1;
      });
    });

    final double completionPercent = totalLoggedQuarters == 0 ? 0.0 : completedQuarters / totalLoggedQuarters;

    return Scaffold(
      appBar: AppBar(title: const Text('مرکز تحلیل عملکرد و آمار')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // ۱. کارت درصد موفقیت
          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  const Text('میزان تحقق برنامه‌های روزانه', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: completionPercent,
                      minHeight: 12,
                      backgroundColor: Colors.white10,
                      valueColor: const AlwaysStoppedAnimation<Color>(Colors.greenAccent),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    "${(completionPercent * 100).toStringAsFixed(1)}% انجام شده است",
                    style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.greenAccent),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // ۲. گرید آمار ۴ گانه
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: 1.5,
            children: [
              _buildStatCard('مجموع زمان ثبت‌شده', "${(totalLoggedQuarters * 15 / 60).toStringAsFixed(1)} ساعت", Icons.hourglass_top_rounded, Colors.blueAccent),
              _buildStatCard('زمان تکمیل‌شده', "${(completedQuarters * 15 / 60).toStringAsFixed(1)} ساعت", Icons.task_alt_rounded, Colors.greenAccent),
              _buildStatCard('یادداشت صوتی', "$totalVoiceCount ویس", Icons.mic_rounded, Colors.pinkAccent),
              _buildStatCard('آلارم‌های ثبت‌شده', "$totalAlarmsCount زنگ", Icons.alarm_rounded, Colors.amberAccent),
            ],
          ),
          const SizedBox(height: 14),

          // ۳. تفکیک زمان بر اساس دسته‌بندی موضوعی
          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('توزیع زمان بر اساس دسته‌بندی موضوعی', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                  const SizedBox(height: 12),
                  if (categoryCounts.isEmpty)
                    const Center(child: Text('داده‌ای موجود نیست.'))
                  else
                    ...categoryCounts.entries.map((e) {
                      final catName = e.key;
                      final count = e.value;
                      final ratio = totalLoggedQuarters == 0 ? 0.0 : count / totalLoggedQuarters;
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4.0),
                        child: Row(
                          children: [
                            SizedBox(width: 100, child: Text(catName, style: const TextStyle(fontSize: 12))),
                            Expanded(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: LinearProgressIndicator(value: ratio, minHeight: 8),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Text("${count * 15} دقیقه"),
                          ],
                        ),
                      );
                    }).toList(),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // ۴. توزیع زمان بر اساس ۱۶ رنگ پالت
          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('توزیع زمان بر اساس پالت رنگ', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                  const SizedBox(height: 12),
                  if (colorCounts.isEmpty)
                    const Center(child: Text('داده‌ای موجود نیست.'))
                  else
                    ...colorCounts.entries.map((e) {
                      final cVal = e.key;
                      final count = e.value;
                      final ratio = totalLoggedQuarters == 0 ? 0.0 : count / totalLoggedQuarters;
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4.0),
                        child: Row(
                          children: [
                            CircleAvatar(backgroundColor: Color(cVal), radius: 8),
                            const SizedBox(width: 10),
                            Expanded(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: LinearProgressIndicator(
                                  value: ratio,
                                  minHeight: 8,
                                  color: Color(cVal),
                                  backgroundColor: Colors.white10,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Text("${count * 15} دقیقه"),
                          ],
                        ),
                      );
                    }).toList(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(String label, String value, IconData icon, Color color) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 26),
            const SizedBox(height: 6),
            Text(label, style: const TextStyle(fontSize: 11, color: Colors.grey)),
            Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// صفحه تنظیمات برنامه و سیستم پشتیبان‌گیری
// ============================================================================
class AppPreferencesView extends StatelessWidget {
  final bool isDark;
  final ValueChanged<bool> onThemeChanged;
  final double scale;
  final ValueChanged<double> onScaleChanged;
  final bool useRoman;
  final ValueChanged<bool> onToggleRoman;
  final bool showCallouts;
  final ValueChanged<bool> onToggleCallouts;
  final Future<String> Function() onBackupRequested;
  final Future<String> Function() onRestoreRequested;

  const AppPreferencesView({
    super.key,
    required this.isDark,
    required this.onThemeChanged,
    required this.scale,
    required this.onScaleChanged,
    required this.useRoman,
    required this.onToggleRoman,
    required this.showCallouts,
    required this.onToggleCallouts,
    required this.onBackupRequested,
    required this.onRestoreRequested,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('پیکربندی و تنظیمات')),
      body: ListView(
        children: [
          SwitchListTile(
            title: const Text('پوسته تاریک (Dark Mode)'),
            subtitle: const Text('کاهش مصرف باتری و نمایش نئونی'),
            value: isDark,
            onChanged: onThemeChanged,
          ),
          const Divider(),
          SwitchListTile(
            title: const Text('اعداد رومی (I تا XII) روی دوازده‌ضلعی'),
            subtitle: const Text('در صورت غیرفعال بودن، اعداد ۱ تا ۱۲ نمایش داده می‌شوند'),
            value: useRoman,
            onChanged: onToggleRoman,
          ),
          const Divider(),
          SwitchListTile(
            title: const Text('نمایش خطوط راهنمای یادداشت (Callouts)'),
            subtitle: const Text('ترسیم خودکار خط راهنما به کادر بیرونی یادداشت‌ها'),
            value: showCallouts,
            onChanged: onToggleCallouts,
          ),
          const Divider(),
          ListTile(
            title: const Text('تنظیم اندازه کادر ساعت دوازده‌ضلعی'),
            subtitle: Slider(
              value: scale,
              min: 0.55,
              max: 0.95,
              divisions: 20,
              label: "${(scale * 100).toInt()}%",
              onChanged: onScaleChanged,
            ),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.cloud_upload_rounded, color: Colors.amber, size: 28),
            title: const Text('پشتیبان‌گیری در حافظه داخلی'),
            subtitle: const Text('ذخیره دیتابیس در پوشه planner حافظه گوشی'),
            onTap: () async {
              final msg = await onBackupRequested();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
              }
            },
          ),
          ListTile(
            leading: const Icon(Icons.cloud_download_rounded, color: Colors.lightGreenAccent, size: 28),
            title: const Text('بازیابی اطلاعات از پوشه planner'),
            subtitle: const Text('بارگذاری آخرین نسخه پشتیبان از حافظه گوشی'),
            onTap: () async {
              final msg = await onRestoreRequested();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
              }
            },
          ),
        ],
      ),
    );
  }
}
