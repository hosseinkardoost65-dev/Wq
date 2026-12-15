import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const DodecagonPlannerApp());
}

class DodecagonPlannerApp extends StatefulWidget {
  const DodecagonPlannerApp({super.key});

  @override
  State<DodecagonPlannerApp> createState() => _DodecagonPlannerAppState();
}

class _DodecagonPlannerAppState extends State<DodecagonPlannerApp> {
  ThemeMode _themeMode = ThemeMode.dark;

  void toggleTheme(bool isDark) {
    setState(() {
      _themeMode = isDark ? ThemeMode.dark : ThemeMode.light;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Dodecagon Planner',
      debugShowCheckedModeBanner: false,
      themeMode: _themeMode,
      theme: ThemeData(
        brightness: Brightness.light,
        primarySwatch: Colors.indigo,
        scaffoldBackgroundColor: const Color(0xFFF3F4F6),
        cardColor: Colors.white,
      ),
      darkTheme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF0F172A),
        cardColor: const Color(0xFF1E293B),
      ),
      home: MainNavigationScreen(
        onThemeToggle: toggleTheme,
        isDark: _themeMode == ThemeMode.dark,
      ),
    );
  }
}

class TaskSlot {
  final int hourIndex;
  final int quarterIndex;
  final bool isPM;
  String title;
  int colorValue;
  bool isCompleted;

  TaskSlot({
    required this.hourIndex,
    required this.quarterIndex,
    required this.isPM,
    this.title = '',
    this.colorValue = 0xFF3B82F6,
    this.isCompleted = false,
  });

  Map<String, dynamic> toJson() => {
    'hourIndex': hourIndex,
    'quarterIndex': quarterIndex,
    'isPM': isPM,
    'title': title,
    'colorValue': colorValue,
    'isCompleted': isCompleted,
  };

  factory TaskSlot.fromJson(Map<String, dynamic> json) => TaskSlot(
    hourIndex: json['hourIndex'],
    quarterIndex: json['quarterIndex'],
    isPM: json['isPM'],
    title: json['title'] ?? '',
    colorValue: json['colorValue'] ?? 0xFF3B82F6,
    isCompleted: json['isCompleted'] ?? false,
  );
}

class MainNavigationScreen extends StatefulWidget {
  final Function(bool) onThemeToggle;
  final bool isDark;
  const MainNavigationScreen({super.key, required this.onThemeToggle, required this.isDark});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _currentIndex = 0;
  DateTime _selectedDate = DateTime.now();
  Map<String, Map<String, TaskSlot>> _allDaysData = {};
  double _polygonScale = 0.88;

  // ۱۶ رنگ متنوع، زنده و تفکیک‌شده
  final List<Color> colorPalette = const [
    Color(0xFFEF4444),
    Color(0xFFF97316),
    Color(0xFFF59E0B),
    Color(0xFFEAB308),
    Color(0xFF84CC16),
    Color(0xFF10B981),
    Color(0xFF06B6D4),
    Color(0xFF0EA5E9),
    Color(0xFF3B82F6),
    Color(0xFF6366F1),
    Color(0xFF8B5CF6),
    Color(0xFFA855F7),
    Color(0xFFEC4899),
    Color(0xFFF43F5E),
    Color(0xFF14B8A6),
    Color(0xFF64748B),
  ];

  @override
  void initState() {
    super.initState();
    _loadFromLocalFile();
  }

  String _getDateKey(DateTime date) =>
      "${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}";

  // فایل محلی برنامه برای ذخیره بدون نیاز به هیچ پکیج اضافی
  Future<File> _getLocalFile() async {
    final dir = Directory('/data/user/0/com.planner.app.wq/files');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return File('${dir.path}/planner_data_store.json');
  }

  Future<void> _loadFromLocalFile() async {
    try {
      final file = await _getLocalFile();
      if (await file.exists()) {
        final content = await file.readAsString();
        final Map<String, dynamic> decoded = jsonDecode(content);
        final Map<String, Map<String, TaskSlot>> loaded = {};
        decoded.forEach((dayKey, slotsMap) {
          loaded[dayKey] = {};
          (slotsMap as Map<String, dynamic>).forEach((slotKey, slotJson) {
            loaded[dayKey]![slotKey] = TaskSlot.fromJson(slotJson);
          });
        });
        setState(() {
          _allDaysData = loaded;
        });
      }
    } catch (_) {}
  }

  Future<void> _saveToLocalFile() async {
    try {
      final file = await _getLocalFile();
      final Map<String, dynamic> rawMap = {};
      _allDaysData.forEach((dayKey, slots) {
        rawMap[dayKey] = {};
        slots.forEach((sKey, sVal) {
          rawMap[dayKey][sKey] = sVal.toJson();
        });
      });
      await file.writeAsString(jsonEncode(rawMap));
    } catch (_) {}
  }

  // بک‌آپ اختصاصی در پوشه planner در حافظه داخلی گوشی
  Future<String> _exportBackupToPlannerFolder() async {
    await _saveToLocalFile();
    try {
      final plannerDir = Directory('/storage/emulated/0/planner');
      if (!await plannerDir.exists()) {
        await plannerDir.create(recursive: true);
      }
      final dateStamp = DateTime.now().toIso8601String().replaceAll(':', '-').split('.').first;
      final file = File('${plannerDir.path}/backup_$dateStamp.json');
      
      final Map<String, dynamic> rawMap = {};
      _allDaysData.forEach((dKey, slots) {
        rawMap[dKey] = {};
        slots.forEach((sKey, sVal) => rawMap[dKey][sKey] = sVal.toJson());
      });
      await file.writeAsString(jsonEncode(rawMap));
      return "بک‌آپ در مسیر زیر با موفقیت ذخیره شد:\n${file.path}";
    } catch (e) {
      return "اطلاعات در حافظه داخلی ذخیره است اما دسترسی مستقیم به فولدر عمومی مجاز نبود.";
    }
  }

  Map<String, TaskSlot> _getCurrentDaySlots() {
    final key = _getDateKey(_selectedDate);
    if (!_allDaysData.containsKey(key)) {
      _allDaysData[key] = {};
    }
    return _allDaysData[key]!;
  }

  void _onSlotUpdate() {
    setState(() {});
    _saveToLocalFile();
  }

  @override
  Widget build(BuildContext context) {
    final currentSlots = _getCurrentDaySlots();

    final screens = [
      PlannerScreen(
        date: _selectedDate,
        slots: currentSlots,
        colorPalette: colorPalette,
        polygonScale: _polygonScale,
        onScaleChanged: (val) {
          setState(() => _polygonScale = val);
        },
        onDateChange: (newDate) => setState(() => _selectedDate = newDate),
        onUpdated: _onSlotUpdate,
      ),
      AnalysisScreen(allData: _allDaysData),
      SettingsScreen(
        isDark: widget.isDark,
        onThemeToggle: widget.onThemeToggle,
        polygonScale: _polygonScale,
        onScaleChanged: (val) {
          setState(() => _polygonScale = val);
        },
        onBackup: _exportBackupToPlannerFolder,
      ),
    ];

    return Scaffold(
      body: screens[_currentIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (idx) => setState(() => _currentIndex = idx),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.access_time_rounded), label: 'برنامه روزانه'),
          NavigationDestination(icon: Icon(Icons.pie_chart_outline_rounded), label: 'آنالیز و آمار'),
          NavigationDestination(icon: Icon(Icons.settings_outlined), label: 'تنظیمات'),
        ],
      ),
    );
  }
}

class PlannerScreen extends StatefulWidget {
  final DateTime date;
  final Map<String, TaskSlot> slots;
  final List<Color> colorPalette;
  final double polygonScale;
  final ValueChanged<double> onScaleChanged;
  final Function(DateTime) onDateChange;
  final VoidCallback onUpdated;

  const PlannerScreen({
    super.key,
    required this.date,
    required this.slots,
    required this.colorPalette,
    required this.polygonScale,
    required this.onScaleChanged,
    required this.onDateChange,
    required this.onUpdated,
  });

  @override
  State<PlannerScreen> createState() => _PlannerScreenState();
}

class _PlannerScreenState extends State<PlannerScreen> {
  bool _isPM = false;
  final Set<String> _selectedSlots = {};

  String _slotKey(int h, int q, bool pm) => "${pm ? 'PM' : 'AM'}_${h}_$q";

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  icon: const Icon(Icons.chevron_left_rounded, size: 30),
                  onPressed: () => widget.onDateChange(widget.date.subtract(const Duration(days: 1))),
                ),
                TextButton.icon(
                  onPressed: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: widget.date,
                      firstDate: DateTime(2023),
                      lastDate: DateTime(2030),
                    );
                    if (picked != null) widget.onDateChange(picked);
                  },
                  icon: const Icon(Icons.calendar_month_rounded),
                  label: Text(
                    "${widget.date.year}/${widget.date.month.toString().padLeft(2, '0')}/${widget.date.day.toString().padLeft(2, '0')}",
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.chevron_right_rounded, size: 30),
                  onPressed: () => widget.onDateChange(widget.date.add(const Duration(days: 1))),
                ),
              ],
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ChoiceChip(
                label: const Text('AM (صبح / ظهر)'),
                selected: !_isPM,
                onSelected: (val) => setState(() => _isPM = !val),
              ),
              const SizedBox(width: 12),
              ChoiceChip(
                label: const Text('PM (عصر / شب)'),
                selected: _isPM,
                onSelected: (val) => setState(() => _isPM = val),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 2.0),
            child: Row(
              children: [
                const Icon(Icons.zoom_out, size: 18),
                Expanded(
                  child: Slider(
                    value: widget.polygonScale,
                    min: 0.60,
                    max: 1.0,
                    divisions: 20,
                    label: "${(widget.polygonScale * 100).toInt()}%",
                    onChanged: widget.onScaleChanged,
                  ),
                ),
                const Icon(Icons.zoom_in, size: 18),
              ],
            ),
          ),
          Expanded(
            flex: 5,
            child: Center(
              child: AspectRatio(
                aspectRatio: 1.0,
                child: GestureDetector(
                  onTapUp: (details) => _handlePolygonTap(details, context),
                  child: CustomPaint(
                    painter: DodecagonPainter(
                      slots: widget.slots,
                      isPM: _isPM,
                      selectedSlotKeys: _selectedSlots,
                      scale: widget.polygonScale,
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (_selectedSlots.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              color: Colors.blueAccent.withOpacity(0.15),
              child: Row(
                children: [
                  Text('${_selectedSlots.length} خانه انتخاب شد'),
                  const Spacer(),
                  TextButton(
                    onPressed: () => setState(() => _selectedSlots.clear()),
                    child: const Text('لغو'),
                  ),
                  ElevatedButton(
                    onPressed: _openBatchAssignDialog,
                    child: const Text('تخصیص تسک'),
                  ),
                ],
              ),
            ),
          Expanded(
            flex: 3,
            child: _buildTasksList(),
          ),
        ],
      ),
    );
  }

  void _handlePolygonTap(TapUpDetails details, BuildContext context) {
    final RenderBox renderBox = context.findRenderObject() as RenderBox;
    final center = Offset(renderBox.size.width / 2, renderBox.size.height / 2);
    final tapPos = details.localPosition;
    final dx = tapPos.dx - center.dx;
    final dy = tapPos.dy - center.dy;
    final distance = sqrt(dx * dx + dy * dy);

    final baseRadius = (min(renderBox.size.width, renderBox.size.height) / 2) * widget.polygonScale;
    final ringWidth = baseRadius / 5.2;

    if (distance < ringWidth || distance > baseRadius) return;

    double angle = atan2(dy, dx) + (pi / 2) + (pi / 12);
    if (angle < 0) angle += 2 * pi;
    final hourIndex = ((angle / (2 * pi)) * 12).floor() % 12;
    final quarterIndex = min(3, max(0, ((distance - ringWidth) / ringWidth).floor()));

    final key = _slotKey(hourIndex, quarterIndex, _isPM);
    setState(() {
      if (_selectedSlots.contains(key)) {
        _selectedSlots.remove(key);
      } else {
        _selectedSlots.add(key);
      }
    });
  }

  void _openBatchAssignDialog() {
    final titleController = TextEditingController();
    Color selectedColor = widget.colorPalette.first;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom, left: 16, right: 16, top: 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('تخصیص به ${_selectedSlots.length} خانهٔ انتخاب شده',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              TextField(
                controller: titleController,
                decoration: const InputDecoration(labelText: 'عنوان تسک (اختیاری)'),
              ),
              const SizedBox(height: 12),
              const Align(alignment: Alignment.centerRight, child: Text('انتخاب رنگ:')),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: widget.colorPalette.map((col) {
                  return GestureDetector(
                    onTap: () => setSheetState(() => selectedColor = col),
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: col,
                        shape: BoxShape.circle,
                        border: selectedColor == col ? Border.all(color: Colors.white, width: 3) : null,
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                style: ElevatedButton.styleFrom(minimumSize: const Size.fromHeight(45)),
                onPressed: () {
                  final text = titleController.text.trim().isEmpty ? 'بدون عنوان' : titleController.text.trim();
                  for (final key in _selectedSlots) {
                    final parts = key.split('_');
                    final isPm = parts[0] == 'PM';
                    final h = int.parse(parts[1]);
                    final q = int.parse(parts[2]);
                    widget.slots[key] = TaskSlot(
                      hourIndex: h,
                      quarterIndex: q,
                      isPM: isPm,
                      title: text,
                      colorValue: selectedColor.value,
                    );
                  }
                  _selectedSlots.clear();
                  Navigator.pop(ctx);
                  widget.onUpdated();
                },
                child: const Text('ثبت و ذخیره'),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTasksList() {
    final list = widget.slots.values.toList();
    if (list.isEmpty) {
      return const Center(child: Text('هنوز برنامه‌ای برای این روز ثبت نشده است.'));
    }
    return ListView.builder(
      itemCount: list.length,
      itemBuilder: (ctx, idx) {
        final task = list[idx];
        return CheckboxListTile(
          value: task.isCompleted,
          title: Text(task.title, style: TextStyle(decoration: task.isCompleted ? TextDecoration.lineThrough : null)),
          subtitle: Text("ساعت: ${task.hourIndex + 1} (ربع ${task.quarterIndex + 1}) - ${task.isPM ? 'عصر' : 'صبح'}"),
          secondary: CircleAvatar(backgroundColor: Color(task.colorValue), radius: 12),
          onChanged: (val) {
            setState(() => task.isCompleted = val ?? false);
            widget.onUpdated();
          },
        );
      },
    );
  }
}

class DodecagonPainter extends CustomPainter {
  final Map<String, TaskSlot> slots;
  final bool isPM;
  final Set<String> selectedSlotKeys;
  final double scale;

  DodecagonPainter({
    required this.slots,
    required this.isPM,
    required this.selectedSlotKeys,
    required this.scale,
  });

  static const List<String> romanNumerals = [
    'I', 'II', 'III', 'IV', 'V', 'VI', 'VII', 'VIII', 'IX', 'X', 'XI', 'XII'
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxRadius = (min(size.width, size.height) / 2) * scale;
    final ringWidth = maxRadius / 5.2;

    for (int h = 0; h < 12; h++) {
      for (int q = 0; q < 4; q++) {
        final key = "${isPM ? 'PM' : 'AM'}_${h}_$q";
        final isSelected = selectedSlotKeys.contains(key);
        final task = slots[key];

        final rInner = ringWidth * (q + 1);
        final rOuter = ringWidth * (q + 2);

        final startAngle = (h * 30 - 90 - 15) * pi / 180;
        final endAngle = ((h + 1) * 30 - 90 - 15) * pi / 180;

        final path = Path();
        path.moveTo(center.dx + rInner * cos(startAngle), center.dy + rInner * sin(startAngle));
        path.lineTo(center.dx + rOuter * cos(startAngle), center.dy + rOuter * sin(startAngle));
        path.lineTo(center.dx + rOuter * cos(endAngle), center.dy + rOuter * sin(endAngle));
        path.lineTo(center.dx + rInner * cos(endAngle), center.dy + rInner * sin(endAngle));
        path.close();

        if (task != null) {
          final fillPaint = Paint()
            ..color = Color(task.colorValue).withOpacity(task.isCompleted ? 0.35 : 0.85)
            ..style = PaintingStyle.fill;
          canvas.drawPath(path, fillPaint);
        }

        if (isSelected) {
          final selectPaint = Paint()
            ..color = Colors.white.withOpacity(0.4)
            ..style = PaintingStyle.fill;
          canvas.drawPath(path, selectPaint);
        }
      }
    }

    final linePaint = Paint()
      ..color = Colors.white.withOpacity(0.25)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    for (int ring = 1; ring <= 5; ring++) {
      final r = ringWidth * ring;
      final polyPath = Path();
      for (int i = 0; i < 12; i++) {
        final a = (i * 30 - 90 - 15) * pi / 180;
        final p = Offset(center.dx + r * cos(a), center.dy + r * sin(a));
        if (i == 0) {
          polyPath.moveTo(p.dx, p.dy);
        } else {
          polyPath.lineTo(p.dx, p.dy);
        }
      }
      polyPath.close();
      canvas.drawPath(polyPath, linePaint);
    }

    for (int i = 0; i < 12; i++) {
      final a = (i * 30 - 90 - 15) * pi / 180;
      canvas.drawLine(
        Offset(center.dx + ringWidth * cos(a), center.dy + ringWidth * sin(a)),
        Offset(center.dx + maxRadius * cos(a), center.dy + maxRadius * sin(a)),
        linePaint,
      );
    }

    final textPainter = TextPainter(textDirection: TextDirection.ltr);
    for (int i = 0; i < 12; i++) {
      final a = (i * 30 - 60) * pi / 180;
      final labelR = maxRadius + 14;
      final pos = Offset(center.dx + labelR * cos(a), center.dy + labelR * sin(a));

      textPainter.text = TextSpan(
        text: romanNumerals[i],
        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.cyanAccent),
      );
      textPainter.layout();
      textPainter.paint(canvas, Offset(pos.dx - textPainter.width / 2, pos.dy - textPainter.height / 2));
    }
  }

  @override
  bool shouldRepaint(covariant DodecagonPainter oldDelegate) => true;
}

class AnalysisScreen extends StatelessWidget {
  final Map<String, Map<String, TaskSlot>> allData;
  const AnalysisScreen({super.key, required this.allData});

  @override
  Widget build(BuildContext context) {
    int total = 0;
    int completed = 0;

    allData.forEach((_, slots) {
      slots.forEach((_, slot) {
        total++;
        if (slot.isCompleted) completed++;
      });
    });

    final percent = total == 0 ? 0 : ((completed / total) * 100).toInt();

    return Scaffold(
      appBar: AppBar(title: const Text('آمار و تحلیل عملکرد')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Card(
              child: ListTile(
                title: const Text('درصد موفقیت تسک‌ها'),
                subtitle: LinearProgressIndicator(value: total == 0 ? 0 : completed / total),
                trailing: Text('$percent%', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: ListTile(
                title: const Text('کل بازه‌های برنامه‌ریزی شده'),
                trailing: Text('$total ربع‌ساعت (${(total * 15 / 60).toStringAsFixed(1)} ساعت)'),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: ListTile(
                title: const Text('تسک‌های انجام شده'),
                trailing: Text('$completed مورد'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class SettingsScreen extends StatelessWidget {
  final bool isDark;
  final Function(bool) onThemeToggle;
  final double polygonScale;
  final ValueChanged<double> onScaleChanged;
  final Future<String> Function() onBackup;

  const SettingsScreen({
    super.key,
    required this.isDark,
    required this.onThemeToggle,
    required this.polygonScale,
    required this.onScaleChanged,
    required this.onBackup,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('تنظیمات')),
      body: ListView(
        children: [
          SwitchListTile(
            title: const Text('حالت شب (Dark Mode)'),
            value: isDark,
            onChanged: onThemeToggle,
          ),
          const Divider(),
          ListTile(
            title: const Text('تنظیم اندازه کادر ساعت دوازده‌ضلعی'),
            subtitle: Slider(
              value: polygonScale,
              min: 0.60,
              max: 1.0,
              divisions: 20,
              label: "${(polygonScale * 100).toInt()}%",
              onChanged: onScaleChanged,
            ),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.folder_special_rounded, color: Colors.amber),
            title: const Text('تهیه پشتیبان در حافظه گوشی'),
            subtitle: const Text('ذخیره در پوشه planner حافظه داخلی'),
            onTap: () async {
              final res = await onBackup();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(res)),
                );
              }
            },
          ),
        ],
      ),
    );
  }
}
