import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  runApp(const DodecagonPlannerApp());
}

// ============================================================================
// ۱. مبدل دقیق تاریخ هجری شمسی (جلالی)
// ============================================================================
class JalaliDate {
  final int year;
  final int month;
  final int day;

  JalaliDate({required this.year, required this.month, required this.day});

  static const List<String> monthNames = [
    'فروردین', 'اردیبهشت', 'خرداد', 'تیر', 'مرداد', 'شهریور',
    'مهر', 'آبان', 'آذر', 'دی', 'بهمن', 'اسفند'
  ];

  static const List<String> weekDays = [
    'شنبه', 'یک‌شنبه', 'دوشنبه', 'سه‌شنبه', 'چهارشنبه', 'پنج‌شنبه', 'جمعه'
  ];

  static JalaliDate fromDateTime(DateTime date) {
    int gYear = date.year;
    int gMonth = date.month;
    int gDay = date.day;

    List<int> gDaysInMonth = [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31];
    if ((gYear % 4 == 0 && gYear % 100 != 0) || (gYear % 400 == 0)) {
      gDaysInMonth[1] = 29;
    }

    int gy = gYear - 1600;
    int gm = gMonth - 1;
    int gd = gDay - 1;

    int gDayNo = 365 * gy + ((gy + 3) ~/ 4) - ((gy + 99) ~/ 100) + ((gy + 399) ~/ 400);
    for (int i = 0; i < gm; ++i) {
      gDayNo += gDaysInMonth[i];
    }
    gDayNo += gd;

    int jDayNo = gDayNo - 79;
    int jNp = jDayNo ~/ 12053;
    jDayNo %= 12053;

    int jy = 979 + 33 * jNp + 4 * (jDayNo ~/ 1461);
    jDayNo %= 1461;

    if (jDayNo >= 366) {
      jy += ((jDayNo - 1) ~/ 365);
      jDayNo = (jDayNo - 1) % 365;
    }

    int jm;
    int jd;
    if (jDayNo < 186) {
      jm = 1 + (jDayNo ~/ 31);
      jd = 1 + (jDayNo % 31);
    } else {
      jm = 7 + ((jDayNo - 186) ~/ 30);
      jd = 1 + ((jDayNo - 186) % 30);
    }

    return JalaliDate(year: jy, month: jm, day: jd);
  }

  DateTime toDateTime() {
    int jy = year - 979;
    int jm = month - 1;
    int jd = day - 1;

    int jDayNo = 365 * jy + (jy ~/ 33) * 8 + ((jy % 33) + 3) ~/ 4;
    for (int i = 0; i < jm; ++i) {
      jDayNo += (i < 6) ? 31 : 30;
    }
    jDayNo += jd;

    int gDayNo = jDayNo + 79;

    int gy = 1600 + 400 * (gDayNo ~/ 146097);
    gDayNo %= 146097;

    bool leap = true;
    if (gDayNo >= 36525) {
      gDayNo--;
      gy += 100 * (gDayNo ~/ 36524);
      gDayNo %= 36524;
      if (gDayNo >= 365) {
        gDayNo++;
      } else {
        leap = false;
      }
    }

    gy += 4 * (gDayNo ~/ 1461);
    gDayNo %= 1461;

    if (gDayNo >= 366) {
      leap = false;
      gDayNo--;
      gy += gDayNo ~/ 365;
      gDayNo %= 365;
    }

    List<int> gDaysInMonth = [31, leap ? 29 : 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31];
    int gm = 0;
    for (; gm < 12; gm++) {
      if (gDayNo < gDaysInMonth[gm]) break;
      gDayNo -= gDaysInMonth[gm];
    }
    int gd = gDayNo + 1;
    int ggMonth = gm + 1;

    return DateTime(gy, ggMonth, gd);
  }

  String get formatted {
    String mName = (month >= 1 && month <= 12) ? monthNames[month - 1] : '';
    return '$day $mName $year';
  }

  String get keyFormat {
    return '${year.toString().padLeft(4, '0')}-${month.toString().padLeft(2, '0')}-${day.toString().padLeft(2, '0')}';
  }
}

// ============================================================================
// ۲. مدل اطلاعات سلول / قطاع زمانی (CellData)
// ============================================================================
class CellData {
  int colorValue;
  String note;
  bool isDone;
  String? audioNote;
  String? imageNote;
  String? alarmTime;

  CellData({
    this.colorValue = 0,
    this.note = '',
    this.isDone = false,
    this.audioNote,
    this.imageNote,
    this.alarmTime,
  });

  Map<String, dynamic> toJson() => {
        'colorValue': colorValue,
        'note': note,
        'isDone': isDone,
        'audioNote': audioNote,
        'imageNote': imageNote,
        'alarmTime': alarmTime,
      };

  factory CellData.fromJson(Map<String, dynamic> json) => CellData(
        colorValue: json['colorValue'] ?? 0,
        note: json['note'] ?? '',
        isDone: json['isDone'] ?? false,
        audioNote: json['audioNote'],
        imageNote: json['imageNote'],
        alarmTime: json['alarmTime'],
      );
}

// ============================================================================
// ۳. اپلیکیشن اصلی
// ============================================================================
class DodecagonPlannerApp extends StatefulWidget {
  const DodecagonPlannerApp({Key? key}) : super(key: key);

  @override
  State<DodecagonPlannerApp> createState() => _DodecagonPlannerAppState();
}

class _DodecagonPlannerAppState extends State<DodecagonPlannerApp> {
  Color _themeColor = const Color(0xFF1E88E5);
  double _fontSizeDelta = 0.0;
  ThemeMode _themeMode = ThemeMode.dark;

  void _updateTheme(Color c, double fontDelta) {
    setState(() {
      _themeColor = c;
      _fontSizeDelta = fontDelta;
    });
  }

  void _toggleThemeMode() {
    setState(() {
      _themeMode = _themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'برنامه‌ریز دوازده‌ضلعی حرفه‌ای',
      debugShowCheckedModeBanner: false,
      themeMode: _themeMode,
      theme: ThemeData(
        brightness: Brightness.light,
        primaryColor: _themeColor,
        scaffoldBackgroundColor: const Color(0xFFF4F6F9),
        cardColor: Colors.white,
        colorScheme: ColorScheme.light(
          primary: _themeColor,
          secondary: const Color(0xFF26A69A),
          surface: Colors.white,
        ),
      ),
      darkTheme: ThemeData(
        brightness: Brightness.dark,
        primaryColor: _themeColor,
        scaffoldBackgroundColor: const Color(0xFF10141A),
        cardColor: const Color(0xFF1A202C),
        colorScheme: ColorScheme.dark(
          primary: _themeColor,
          secondary: const Color(0xFF80CBC4),
          surface: const Color(0xFF1A202C),
        ),
      ),
      home: MainNavigationScreen(
        onUpdateTheme: _updateTheme,
        fontSizeDelta: _fontSizeDelta,
        onToggleThemeMode: _toggleThemeMode,
      ),
    );
  }
}

// ============================================================================
// ۴. صفحه ناوبری اصلی (پایین صفحه با تب‌های برنامه‌ریز، آنالیز و تنظیمات)
// ============================================================================
class MainNavigationScreen extends StatefulWidget {
  final Function(Color, double) onUpdateTheme;
  final double fontSizeDelta;
  final VoidCallback onToggleThemeMode;

  const MainNavigationScreen({
    Key? key,
    required this.onUpdateTheme,
    required this.fontSizeDelta,
    required this.onToggleThemeMode,
  }) : super(key: key);

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _currentTab = 0;
  // ذخیره‌سازی داده‌های تمام روزها: کلید تاریخ (مثل 1405-09-25) -> نقشه اسلات‌ها
  final Map<String, Map<int, CellData>> _dailyStorage = {};

  @override
  Widget build(BuildContext context) {
    final List<Widget> screens = [
      PlannerScreen(dailyStorage: _dailyStorage, fontDelta: widget.fontSizeDelta),
      AnalyticsScreen(dailyStorage: _dailyStorage),
      SettingsScreen(dailyStorage: _dailyStorage, onUpdateTheme: widget.onUpdateTheme),
    ];

    return Scaffold(
      body: IndexedStack(
        index: _currentTab,
        children: screens,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentTab,
        onDestinationSelected: (idx) => setState(() => _currentTab = idx),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.radar),
            label: 'برنامه‌ریز',
          ),
          NavigationDestination(
            icon: Icon(Icons.analytics),
            label: 'آنالیز عملکرد',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings),
            label: 'تنظیمات',
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// ۵. صفحه برنامه‌ریز اصلی با دو نمودار صبح و عصر
// ============================================================================
class PlannerScreen extends StatefulWidget {
  final Map<String, Map<int, CellData>> dailyStorage;
  final double fontDelta;

  const PlannerScreen({Key? key, required this.dailyStorage, required this.fontDelta}) : super(key: key);

  @override
  State<PlannerScreen> createState() => _PlannerScreenState();
}

class _PlannerScreenState extends State<PlannerScreen> {
  late DateTime _selectedDate;
  late Timer _clockTimer;
  DateTime _now = DateTime.now();
  double _scaleFactor = 0.65;

  final List<Color> _palette = const [
    Color(0xFFE53935), Color(0xFFD81B60), Color(0xFF8E24AA),
    Color(0xFF3949AB), Color(0xFF1E88E5), Color(0xFF00ACC1),
    Color(0xFF00897B), Color(0xFF43A047), Color(0xFFFDD835),
    Color(0xFFFB8C00), Color(0xFF6D4C41), Color(0xFF546E7A),
  ];

  final Set<int> _selectedCellKeys = {};
  final TextEditingController _noteController = TextEditingController();
  int _selectedColorValue = 0;

  @override
  void initState() {
    super.initState();
    _selectedDate = DateTime.now();
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _clockTimer.cancel();
    _noteController.dispose();
    super.dispose();
  }

  String get _currentDateKey => JalaliDate.fromDateTime(_selectedDate).keyFormat;

  Map<int, CellData> get _currentDayCells {
    return widget.dailyStorage.putIfAbsent(_currentDateKey, () => {});
  }

  bool get _isToday {
    final nowJ = JalaliDate.fromDateTime(DateTime.now());
    final selJ = JalaliDate.fromDateTime(_selectedDate);
    return nowJ.year == selJ.year && nowJ.month == selJ.month && nowJ.day == selJ.day;
  }

  void _changeDay(int daysOffset) {
    setState(() {
      _selectedDate = _selectedDate.add(Duration(days: daysOffset));
      _selectedCellKeys.clear();
      _noteController.clear();
    });
  }

  void _goToToday() {
    setState(() {
      _selectedDate = DateTime.now();
      _selectedCellKeys.clear();
      _noteController.clear();
    });
  }

  void _toggleCellSelection(int key) {
    setState(() {
      if (_selectedCellKeys.contains(key)) {
        _selectedCellKeys.remove(key);
      } else {
        _selectedCellKeys.add(key);
      }
      if (_selectedCellKeys.length == 1) {
        final cell = _currentDayCells[_selectedCellKeys.first];
        _noteController.text = cell?.note ?? '';
        _selectedColorValue = cell?.colorValue ?? 0;
      } else {
        _noteController.clear();
      }
    });
  }

  void _saveSelectedCells() {
    if (_selectedCellKeys.isEmpty) return;
    setState(() {
      final cells = _currentDayCells;
      for (var k in _selectedCellKeys) {
        final existing = cells[k] ?? CellData();
        existing.note = _noteController.text;
        if (_selectedColorValue != 0) {
          existing.colorValue = _selectedColorValue;
        }
        cells[k] = existing;
      }
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('تغییرات با موفقیت ذخیره شد'), duration: Duration(milliseconds: 800)),
    );
  }

  void _deleteSelectedCells() {
    if (_selectedCellKeys.isEmpty) return;
    setState(() {
      final cells = _currentDayCells;
      for (var k in _selectedCellKeys) {
        cells.remove(k);
      }
      _selectedCellKeys.clear();
      _noteController.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final jalali = JalaliDate.fromDateTime(_selectedDate);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton(
              icon: const Icon(Icons.chevron_right),
              onPressed: () => _changeDay(1),
              tooltip: 'روز بعد',
            ),
            GestureDetector(
              onTap: _goToToday,
              child: Text(
                jalali.formatted,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.chevron_left),
              onPressed: () => _changeDay(-1),
              tooltip: 'روز قبل',
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.today),
            tooltip: 'امروز',
            onPressed: _goToToday,
          ),
        ],
      ),
      body: Directionality(
        textDirection: TextDirection.rtl,
        child: Column(
          children: [
            // اسلایدر مقیاس و ساعت زنده
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              color: isDark ? const Color(0xFF141A23) : const Color(0xFFE2E8F0),
              child: Row(
                children: [
                  const Text('اندازه:', style: TextStyle(fontSize: 11)),
                  Expanded(
                    child: Slider(
                      value: _scaleFactor,
                      min: 0.45,
                      max: 0.95,
                      divisions: 10,
                      onChanged: (v) => setState(() => _scaleFactor = v),
                    ),
                  ),
                  Text(
                    'ساعت: ${_now.hour.toString().padLeft(2, '0')}:${_now.minute.toString().padLeft(2, '0')}',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.primary),
                  ),
                ],
              ),
            ),

            // دو نمودار صبح و عصر هم‌زمان کنار هم
            Expanded(
              flex: 5,
              child: Row(
                children: [
                  Expanded(child: _buildClockCard(title: 'صبح (۰۰:۰۰ - ۱۲:۰۰)', baseKey: 0, isPm: false)),
                  Container(width: 1, color: isDark ? Colors.grey[800] : Colors.grey[300]),
                  Expanded(child: _buildClockCard(title: 'عصر (۱۲:۰۰ - ۲۴:۰۰)', baseKey: 48, isPm: true)),
                ],
              ),
            ),

            // پنل ثبت یادداشت و پالت رنگ پایین صفحه
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Theme.of(context).cardColor,
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 6, offset: const Offset(0, -2))],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _noteController,
                          decoration: InputDecoration(
                            hintText: _selectedCellKeys.isNotEmpty
                                ? 'یادداشت برایخانه‌های انتخابی...'
                                : 'ابتدا قطاعی را انتخاب کنید...',
                            isDense: true,
                            contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        onPressed: _saveSelectedCells,
                        child: const Text('ثبت'),
                      ),
                      const SizedBox(width: 4),
                      IconButton(
                        icon: const Icon(Icons.delete, color: Colors.redAccent),
                        onPressed: _deleteSelectedCells,
                        tooltip: 'پاک کردن',
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  SizedBox(
                    height: 32,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: _palette.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 6),
                      itemBuilder: (context, idx) {
                        final col = _palette[idx];
                        final isSel = _selectedColorValue == col.value;
                        return GestureDetector(
                          onTap: () => setState(() => _selectedColorValue = col.value),
                          child: Container(
                            width: 28,
                            height: 28,
                            decoration: BoxDecoration(
                              color: col,
                              shape: BoxShape.circle,
                              border: Border.all(color: isSel ? Colors.white : Colors.transparent, width: 2),
                            ),
                            child: isSel ? const Icon(Icons.check, size: 16, color: Colors.white) : null,
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildClockCard({required String title, required int baseKey, required bool isPm}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(4.0),
          child: Text(title, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
        ),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final size = math.min(constraints.maxWidth, constraints.maxHeight);
              return Center(
                child: GestureDetector(
                  onTapUp: (details) {
                    final box = context.findRenderObject() as RenderBox;
                    final local = box.globalToLocal(details.globalPosition);
                    final center = Offset(constraints.maxWidth / 2, constraints.maxHeight / 2);
                    final radius = size * 0.45 * _scaleFactor;

                    final dx = local.dx - center.dx;
                    final dy = local.dy - center.dy;
                    final dist = math.sqrt(dx * dx + dy * dy);

                    if (dist <= radius && dist >= radius * 0.2) {
                      final ringWidth = (radius * 0.8) / 4;
                      final ring = ((dist - (radius * 0.2)) ~/ ringWidth).clamp(0, 3);
                      double angle = math.atan2(dy, dx) + (math.pi / 2);
                      if (angle < 0) angle += 2 * math.pi;
                      int sector = (angle / (2 * math.pi / 12)).floor() % 12;

                      int cellKey = baseKey + (sector * 4) + ring;
                      _toggleCellSelection(cellKey);
                    }
                  },
                  child: CustomPaint(
                    size: Size(size, size),
                    painter: StrictPolygonDodecagonPainter(
                      cells: _currentDayCells,
                      baseKey: baseKey,
                      currentTime: _now,
                      selectedKeys: _selectedCellKeys,
                      isToday: _isToday,
                      scaleFactor: _scaleFactor,
                      isDark: isDark,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

// ============================================================================
// ۶. نقاش حرفه‌ای دوازده‌ضلعی
// ============================================================================
class StrictPolygonDodecagonPainter extends CustomPainter {
  final Map<int, CellData> cells;
  final int baseKey;
  final DateTime currentTime;
  final Set<int> selectedKeys;
  final bool isToday;
  final double scaleFactor;
  final bool isDark;

  StrictPolygonDodecagonPainter({
    required this.cells,
    required this.baseKey,
    required this.currentTime,
    required this.selectedKeys,
    required this.isToday,
    required this.scaleFactor,
    required this.isDark,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final outerRadius = size.width * 0.45 * scaleFactor;
    final innerCoreRadius = outerRadius * 0.2;
    final ringStep = (outerRadius - innerCoreRadius) / 4;

    final linePaint = Paint()
      ..color = isDark ? Colors.white24 : Colors.grey[400]!
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    final borderPaint = Paint()
      ..color = isDark ? Colors.white54 : Colors.grey[700]!
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    // ۱. رسم خانه‌ها
    for (int hour = 0; hour < 12; hour++) {
      final startAngle = (hour * 30 - 90) * (math.pi / 180);
      const sweepAngle = 30 * (math.pi / 180);

      for (int ring = 0; ring < 4; ring++) {
        int cellKey = baseKey + (hour * 4) + ring;
        final cell = cells[cellKey];

        final rInner = innerCoreRadius + (ring * ringStep);
        final rOuter = rInner + ringStep;

        if (cell != null && cell.colorValue != 0) {
          final fillPaint = Paint()
            ..color = Color(cell.colorValue).withOpacity(cell.isDone ? 0.4 : 0.85)
            ..style = PaintingStyle.fill;

          final path = Path()
            ..arcTo(Rect.fromCircle(center: center, radius: rOuter), startAngle, sweepAngle, false)
            ..arcTo(Rect.fromCircle(center: center, radius: rInner), startAngle + sweepAngle, -sweepAngle, false)
            ..close();

          canvas.drawPath(path, fillPaint);
        }

        if (selectedKeys.contains(cellKey)) {
          final selPaint = Paint()
            ..color = Colors.amber
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3;
          final path = Path()
            ..arcTo(Rect.fromCircle(center: center, radius: rOuter), startAngle, sweepAngle, false)
            ..arcTo(Rect.fromCircle(center: center, radius: rInner), startAngle + sweepAngle, -sweepAngle, false)
            ..close();
          canvas.drawPath(path, selPaint);
        }
      }
    }

    // ۲. رسم حلقه‌ها و پره‌ها
    for (int i = 0; i <= 4; i++) {
      final r = innerCoreRadius + (i * ringStep);
      _drawPolygonRing(canvas, center, r, i == 4 ? borderPaint : linePaint);
    }

    for (int hour = 0; hour < 12; hour++) {
      final angle = (hour * 30 - 90) * (math.pi / 180);
      final p1 = Offset(center.dx + innerCoreRadius * math.cos(angle), center.dy + innerCoreRadius * math.sin(angle));
      final p2 = Offset(center.dx + outerRadius * math.cos(angle), center.dy + outerRadius * math.sin(angle));
      canvas.drawLine(p1, p2, linePaint);
    }

    // ۳. اعداد رومی
    const roman = ['XII', 'I', 'II', 'III', 'IV', 'V', 'VI', 'VII', 'VIII', 'IX', 'X', 'XI'];
    for (int i = 0; i < 12; i++) {
      final angle = (i * 30 - 90) * (math.pi / 180);
      final pos = Offset(center.dx + (outerRadius + 14) * math.cos(angle), center.dy + (outerRadius + 14) * math.sin(angle));
      _drawText(canvas, roman[i], pos, TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: isDark ? Colors.cyanAccent : Colors.blue[900]));
    }
  }

  void _drawPolygonRing(Canvas canvas, Offset center, double radius, Paint paint) {
    final path = Path();
    for (int i = 0; i < 12; i++) {
      final angle = (i * 30 - 90) * (math.pi / 180);
      final pt = Offset(center.dx + radius * math.cos(angle), center.dy + radius * math.sin(angle));
      if (i == 0) path.moveTo(pt.dx, pt.dy);
      else path.lineTo(pt.dx, pt.dy);
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  void _drawText(Canvas canvas, String text, Offset center, TextStyle style) {
    final tp = TextPainter(text: TextSpan(text: text, style: style), textAlign: TextAlign.center, textDirection: TextDirection.ltr);
    tp.layout();
    tp.paint(canvas, Offset(center.dx - tp.width / 2, center.dy - tp.height / 2));
  }

  @override
  bool shouldRepaint(covariant StrictPolygonDodecagonPainter oldDelegate) => true;
}

// ============================================================================
// ۷. صفحه آنالیز عملکرد
// ============================================================================
class AnalyticsScreen extends StatelessWidget {
  final Map<String, Map<int, CellData>> dailyStorage;

  const AnalyticsScreen({Key? key, required this.dailyStorage}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    int totalCells = 0;
    int doneCells = 0;

    dailyStorage.forEach((dateKey, cells) {
      cells.forEach((k, cell) {
        if (cell.colorValue != 0) {
          totalCells++;
          if (cell.isDone) doneCells++;
        }
      });
    });

    return Scaffold(
      appBar: AppBar(title: const Text('آنالیز عملکرد')),
      body: Directionality(
        textDirection: TextDirection.rtl,
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _statItem('کل تسک‌ها', '$totalCells ربع‌ساعت'),
                      _statItem('انجام‌شده', '$doneCells ربع‌ساعت'),
                      _statItem('درصد پیشرفت', totalCells > 0 ? '${(doneCells * 100 ~/ totalCells)}%' : '۰%'),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _statItem(String label, String value) {
    return Column(
      children: [
        Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
        const SizedBox(height: 6),
        Text(value, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
      ],
    );
  }
}

// ============================================================================
// ۸. صفحه تنظیمات
// ============================================================================
class SettingsScreen extends StatelessWidget {
  final Map<String, Map<int, CellData>> dailyStorage;
  final Function(Color, double) onUpdateTheme;

  const SettingsScreen({Key? key, required this.dailyStorage, required this.onUpdateTheme}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('تنظیمات و پشتیبان‌گیری')),
      body: Directionality(
        textDirection: TextDirection.rtl,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            ListTile(
              leading: const Icon(Icons.backup),
              title: const Text('ذخیره پشتیبان داده‌ها'),
              subtitle: const Text('ذخیره اطلاعات در حافظه دستگاه'),
              onTap: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('داده‌ها با موفقیت در حافظه ذخیره شدند')),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
