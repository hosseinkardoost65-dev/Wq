import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';

void main() {
  runApp(const DodecagonPlannerApp());
}

class DodecagonPlannerApp extends StatelessWidget {
  const DodecagonPlannerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'برنامه‌ریزی روزانه دوازده‌ضلعی',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        scaffoldBackgroundColor: const Color(0xFFF4F6F9),
        useMaterial3: true,
      ),
      home: const MainNavigationScreen(),
    );
  }
}

/// محاسبات کامل تقویم هجری شمسی (جلالی)
class JalaliDate {
  final int year;
  final int month;
  final int day;

  const JalaliDate(this.year, this.month, this.day);

  static const List<String> monthNames = [
    'فروردین', 'اردیبهشت', 'خرداد', 'تیر', 'مرداد', 'شهریور',
    'مهر', 'آبان', 'آذر', 'دی', 'بهمن', 'اسفند'
  ];

  static const List<String> weekDays = [
    'دوشنبه', 'سه‌شنبه', 'چهارشنبه', 'پنج‌شنبه', 'جمعه', 'شنبه', 'یکشنبه'
  ];

  static const List<String> weekDaysShort = [
    'ش', 'ی', 'د', 'س', 'چ', 'پ', 'ج'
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

    return JalaliDate(jy, jm, jd);
  }

  DateTime toDateTime() {
    int jy = year - 979;
    int jm = month - 1;
    int jd = day - 1;

    int jDayNo = 365 * jy + (jy ~/ 33) * 8 + (((jy % 33) + 3) ~/ 4);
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

    List<int> gDaysInMonth = [
      31, (leap ? 29 : 28), 31, 30, 31, 30, 31, 31, 30, 31, 30, 31
    ];
    int gm = 0;
    while (gm < 12 && gDayNo >= gDaysInMonth[gm]) {
      gDayNo -= gDaysInMonth[gm];
      gm++;
    }
    return DateTime(gy, gm + 1, gDayNo + 1);
  }

  static int daysInMonth(int year, int month) {
    if (month <= 6) return 31;
    if (month <= 11) return 30;
    // سال کبیسه جلالی
    int rem = (year - 979) % 33;
    bool isLeap = (rem == 1 || rem == 5 || rem == 9 || rem == 13 || rem == 17 || rem == 22 || rem == 26 || rem == 30);
    return isLeap ? 30 : 29;
  }

  String get formatted => '$day ${monthNames[month - 1]} $year';
  String get keyFormat => '$year-${month.toString().padLeft(2, '0')}-${day.toString().padLeft(2, '0')}';
}

/// مدل داده هر خانه یا تسک (با امکان ثبت صدا و تصویر)
class CellData {
  Color color;
  String note;
  bool isDone;
  String? audioPath;
  String? imagePath;

  CellData({
    required this.color,
    required this.note,
    this.isDone = false,
    this.audioPath,
    this.imagePath,
  });
}

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _currentTab = 0;
  final Map<String, Map<int, CellData>> _dailyStorage = {};

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _currentTab == 0
          ? PlannerScreen(dailyStorage: _dailyStorage)
          : AnalyticsScreen(dailyStorage: _dailyStorage),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentTab,
        onDestinationSelected: (idx) => setState(() => _currentTab = idx),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.calendar_today_outlined),
            selectedIcon: Icon(Icons.calendar_today),
            label: 'برنامه روزانه',
          ),
          NavigationDestination(
            icon: Icon(Icons.pie_chart_outline),
            selectedIcon: Icon(Icons.pie_chart),
            label: 'آنالیز و آمار',
          ),
        ],
      ),
    );
  }
}

class PlannerScreen extends StatefulWidget {
  final Map<String, Map<int, CellData>> dailyStorage;
  const PlannerScreen({super.key, required this.dailyStorage});

  @override
  State<PlannerScreen> createState() => _PlannerScreenState();
}

class _PlannerScreenState extends State<PlannerScreen> {
  DateTime _selectedDate = DateTime.now();
  late Timer _clockTimer;
  DateTime _now = DateTime.now();

  // کنترل اندازه دوازده‌ضلعی
  double _scaleFactor = 0.58;

  final List<Color> _palette = const [
    Color(0xFFE53935), Color(0xFFFB8C00), Color(0xFFFDD835),
    Color(0xFF43A047), Color(0xFF00ACC1), Color(0xFF1E88E5),
    Color(0xFF8E24AA), Color(0xFFD81B60), Color(0xFF6D4C41),
    Color(0xFF546E7A),
  ];

  final Set<int> _selectedCellKeys = {};
  final TextEditingController _noteController = TextEditingController();
  Color _selectedColor = const Color(0xFF1E88E5);

  bool _hasVoiceNote = false;
  bool _hasPhoto = false;

  @override
  void initState() {
    super.initState();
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
    return _selectedDate.year == _now.year &&
        _selectedDate.month == _now.month &&
        _selectedDate.day == _now.day;
  }

  bool get _isPastDay {
    DateTime today = DateTime(_now.year, _now.month, _now.day);
    DateTime current = DateTime(_selectedDate.year, _selectedDate.month, _selectedDate.day);
    return current.isBefore(today);
  }

  int get _currentCellIndex {
    int hour24 = _now.hour;
    int base = hour24 >= 12 ? 48 : 0;
    int hour12 = hour24 % 12;
    int ring = _now.minute ~/ 15;
    return base + (hour12 * 4 + ring);
  }

  void _changeDay(int deltaDays) {
    setState(() {
      _selectedDate = _selectedDate.add(Duration(days: deltaDays));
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

  void _showCalendarDialog() {
    showDialog(
      context: context,
      builder: (ctx) {
        return JalaliMonthCalendarDialog(
          initialDate: _selectedDate,
          onDateSelected: (newDate) {
            setState(() {
              _selectedDate = newDate;
              _selectedCellKeys.clear();
              _noteController.clear();
            });
          },
        );
      },
    );
  }

  void _toggleCellSelection(int key) {
    setState(() {
      if (_selectedCellKeys.contains(key)) {
        _selectedCellKeys.remove(key);
      } else {
        _selectedCellKeys.add(key);
      }

      if (_selectedCellKeys.length == 1) {
        int firstKey = _selectedCellKeys.first;
        if (_currentDayCells.containsKey(firstKey)) {
          var item = _currentDayCells[firstKey]!;
          _noteController.text = item.note;
          _selectedColor = item.color;
          _hasVoiceNote = item.audioPath != null;
          _hasPhoto = item.imagePath != null;
        } else {
          _noteController.text = '';
          _selectedColor = _palette[5];
          _hasVoiceNote = false;
          _hasPhoto = false;
        }
      }
    });
  }

  void _saveSelectedCells() {
    if (_selectedCellKeys.isEmpty) return;
    String text = _noteController.text.trim();
    if (text.isEmpty) text = 'بدون عنوان';

    setState(() {
      for (int key in _selectedCellKeys) {
        _currentDayCells[key] = CellData(
          color: _selectedColor,
          note: text,
          isDone: _currentDayCells[key]?.isDone ?? false,
          audioPath: _hasVoiceNote ? 'recorded_audio_$key.m4a' : null,
          imagePath: _hasPhoto ? 'attached_image_$key.jpg' : null,
        );
      }
      _selectedCellKeys.clear();
      _noteController.clear();
      _hasVoiceNote = false;
      _hasPhoto = false;
    });
    FocusScope.of(context).unfocus();
  }

  void _deleteSelectedCells() {
    setState(() {
      for (int key in _selectedCellKeys) {
        _currentDayCells.remove(key);
      }
      _selectedCellKeys.clear();
      _noteController.clear();
      _hasVoiceNote = false;
      _hasPhoto = false;
    });
  }

  int _keyToMinutes(int key) {
    bool isPm = key >= 48;
    int subKey = isPm ? key - 48 : key;
    int hour = subKey ~/ 4;
    int ring = subKey % 4;
    int hour24 = (isPm ? 12 : 0) + hour;
    return hour24 * 60 + (ring * 15);
  }

  String _formatTime(int totalMinutes) {
    int h = (totalMinutes ~/ 60) % 24;
    int m = totalMinutes % 60;
    return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';
  }

  List<String> _getMergedTimeRanges(List<int> keys) {
    if (keys.isEmpty) return [];
    List<int> sorted = List.from(keys)..sort();
    List<String> ranges = [];

    int startMin = _keyToMinutes(sorted[0]);
    int endMin = startMin + 15;

    for (int i = 1; i < sorted.length; i++) {
      int curMin = _keyToMinutes(sorted[i]);
      if (curMin == endMin) {
        endMin += 15;
      } else {
        ranges.add('از ${_formatTime(startMin)} تا ${_formatTime(endMin)}');
        startMin = curMin;
        endMin = startMin + 15;
      }
    }
    ranges.add('از ${_formatTime(startMin)} تا ${_formatTime(endMin)}');
    return ranges;
  }

  @override
  Widget build(BuildContext context) {
    JalaliDate jalali = JalaliDate.fromDateTime(_selectedDate);
    String weekDayName = JalaliDate.weekDays[_selectedDate.weekday - 1];

    Map<String, List<MapEntry<int, CellData>>> groupedTasks = {};
    for (var entry in _currentDayCells.entries) {
      String groupKey = '${entry.value.note}_${entry.value.color.value}';
      groupedTasks.putIfAbsent(groupKey, () => []).add(entry);
    }

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        title: Text(
          'ساعت زنده: ${_now.hour.toString().padLeft(2, '0')}:${_now.minute.toString().padLeft(2, '0')}:${_now.second.toString().padLeft(2, '0')}',
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        actions: [
          if (!_isToday)
            IconButton(
              icon: const Icon(Icons.today, color: Colors.blueAccent),
              tooltip: 'بازگشت به امروز',
              onPressed: _goToToday,
            )
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            children: [
              // نوار ورق زدن تاریخ و کلیک برای باز شدن تقویم ماهانه
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 3, offset: Offset(0, 1))],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back_ios_new, size: 18),
                      tooltip: 'روز قبل',
                      onPressed: () => _changeDay(-1),
                    ),
                    InkWell(
                      onTap: _showCalendarDialog,
                      borderRadius: BorderRadius.circular(8),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.calendar_month, size: 16, color: Colors.blueAccent),
                                const SizedBox(width: 6),
                                Text(
                                  '$weekDayName، ${jalali.formatted}',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: _isToday ? Colors.blue.shade800 : Colors.black87,
                                  ),
                                ),
                              ],
                            ),
                            if (_isToday)
                              const Text('امروز (لمس برای باز کردن تقویم)', style: TextStyle(fontSize: 9.5, color: Colors.green, fontWeight: FontWeight.bold)),
                          ],
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.arrow_forward_ios, size: 18),
                      tooltip: 'روز بعد',
                      onPressed: () => _changeDay(1),
                    ),
                  ],
                ),
              ),

              // نوار تنظیم اندازه (Zoom/Scale) دوازده‌ضلعی
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14.0),
                child: Row(
                  children: [
                    const Icon(Icons.zoom_out, size: 16, color: Colors.grey),
                    Expanded(
                      child: SliderTheme(
                        data: SliderTheme.of(context).copyWith(
                          trackHeight: 2.5,
                          thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
                        ),
                        child: Slider(
                          value: _scaleFactor,
                          min: 0.40,
                          max: 0.72,
                          onChanged: (val) => setState(() => _scaleFactor = val),
                        ),
                      ),
                    ),
                    const Icon(Icons.zoom_in, size: 16, color: Colors.grey),
                    const SizedBox(width: 4),
                    const Text('اندازه ساعت', style: TextStyle(fontSize: 10, color: Colors.grey)),
                  ],
                ),
              ),

              // دو دوازده‌ضلعی صبح و عصر
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6.0),
                child: Row(
                  children: [
                    Expanded(
                      child: _buildClockCard(
                        title: 'صبح (AM)',
                        isPm: false,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: _buildClockCard(
                        title: 'عصر (PM)',
                        isPm: true,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 8),

              // پنل انتخاب چندتایی + ضبط صدا و تصویر
              if (_selectedCellKeys.isNotEmpty) ...[
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 10),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.blueAccent.withOpacity(0.5)),
                    boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, 2))],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.close, size: 18),
                            onPressed: () => setState(() => _selectedCellKeys.clear()),
                          ),
                          Text(
                            'تعداد پارت‌های انتخابی: ${_selectedCellKeys.length}',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.blueAccent),
                          ),
                          TextButton(
                            onPressed: () => setState(() => _selectedCellKeys.clear()),
                            child: const Text('انصراف', style: TextStyle(fontSize: 11)),
                          )
                        ],
                      ),
                      Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 6,
                        children: _palette.map((c) {
                          return GestureDetector(
                            onTap: () => setState(() => _selectedColor = c),
                            child: Container(
                              width: 24,
                              height: 24,
                              decoration: BoxDecoration(
                                color: c,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: _selectedColor == c ? Colors.black : Colors.transparent,
                                  width: 2.5,
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _noteController,
                        textDirection: TextDirection.rtl,
                        style: const TextStyle(fontSize: 13),
                        decoration: const InputDecoration(
                          hintText: 'عنوان کار (خالی = بدون عنوان)...',
                          border: OutlineInputBorder(),
                          isDense: true,
                          contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                        ),
                      ),
                      const SizedBox(height: 6),

                      // دکمه‌های ضمیمه کردن عکس و ضبط صدا
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: _hasVoiceNote ? Colors.green : Colors.blueGrey,
                              side: BorderSide(color: _hasVoiceNote ? Colors.green : Colors.grey.shade400),
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            ),
                            icon: Icon(_hasVoiceNote ? Icons.mic : Icons.mic_none, size: 16),
                            label: Text(_hasVoiceNote ? 'صدا ثبت شد' : 'ضبط صدا', style: const TextStyle(fontSize: 11)),
                            onPressed: () {
                              setState(() => _hasVoiceNote = !_hasVoiceNote);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(_hasVoiceNote ? 'یادداشت صوتی ضمیمه شد' : 'یادداشت صوتی حذف شد'),
                                  duration: const Duration(seconds: 1),
                                ),
                              );
                            },
                          ),
                          const SizedBox(width: 10),
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: _hasPhoto ? Colors.purple : Colors.blueGrey,
                              side: BorderSide(color: _hasPhoto ? Colors.purple : Colors.grey.shade400),
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            ),
                            icon: Icon(_hasPhoto ? Icons.photo : Icons.add_a_photo_outlined, size: 16),
                            label: Text(_hasPhoto ? 'تصویر پیوست شد' : 'افزودن تصویر', style: const TextStyle(fontSize: 11)),
                            onPressed: () {
                              setState(() => _hasPhoto = !_hasPhoto);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(_hasPhoto ? 'تصویر ضمیمه شد' : 'تصویر حذف شد'),
                                  duration: const Duration(seconds: 1),
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          TextButton.icon(
                            onPressed: _deleteSelectedCells,
                            icon: const Icon(Icons.delete_outline, color: Colors.red, size: 16),
                            label: const Text('حذف تسک', style: TextStyle(color: Colors.red, fontSize: 11)),
                          ),
                          const Spacer(),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                            ),
                            onPressed: _saveSelectedCells,
                            child: const Text('تخصیص تسک', style: TextStyle(fontSize: 12)),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 8),

              // چک‌لیست درختی کارهای روز انتخابی
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 10),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 3, offset: Offset(0, 1))],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('تعداد دسته‌ها: ${groupedTasks.length}', style: const TextStyle(fontSize: 11, color: Colors.grey)),
                        Text('کارهای ${jalali.day} ${JalaliDate.monthNames[jalali.month - 1]}', textDirection: TextDirection.rtl, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                      ],
                    ),
                    const Divider(height: 14),
                    if (groupedTasks.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(14.0),
                        child: Text(
                          'برای این تاریخ هنوز برنامه‌ای ثبت نشده است.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.grey, fontSize: 12),
                        ),
                      )
                    else
                      ...groupedTasks.entries.map((group) {
                        var taskList = group.value;
                        String note = taskList.first.value.note;
                        Color groupColor = taskList.first.value.color;
                        bool hasAudio = taskList.any((e) => e.value.audioPath != null);
                        bool hasImg = taskList.any((e) => e.value.imagePath != null);
                        List<int> keys = taskList.map((e) => e.key).toList();
                        List<String> mergedRanges = _getMergedTimeRanges(keys);
                        bool allDone = taskList.every((e) => e.value.isDone);

                        return Container(
                          margin: const EdgeInsets.symmetric(vertical: 3),
                          decoration: BoxDecoration(
                            border: Border.all(color: groupColor.withOpacity(0.5), width: 1.2),
                            borderRadius: BorderRadius.circular(8),
                            color: groupColor.withOpacity(0.04),
                          ),
                          child: Theme(
                            data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                            child: ExpansionTile(
                              dense: true,
                              leading: Checkbox(
                                value: allDone,
                                activeColor: groupColor,
                                onChanged: (val) {
                                  setState(() {
                                    for (var item in taskList) {
                                      item.value.isDone = val ?? false;
                                    }
                                  });
                                },
                              ),
                              title: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      note,
                                      textDirection: TextDirection.rtl,
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13,
                                        color: allDone ? Colors.grey : groupColor,
                                        decoration: allDone ? TextDecoration.lineThrough : null,
                                      ),
                                    ),
                                  ),
                                  if (hasAudio)
                                    const Padding(
                                      padding: EdgeInsets.symmetric(horizontal: 2),
                                      child: Icon(Icons.mic, size: 14, color: Colors.green),
                                    ),
                                  if (hasImg)
                                    const Padding(
                                      padding: EdgeInsets.symmetric(horizontal: 2),
                                      child: Icon(Icons.image, size: 14, color: Colors.purple),
                                    ),
                                ],
                              ),
                              subtitle: Text(
                                'مجموع: ${keys.length * 15} دقیقه (${mergedRanges.join(' ، ')})',
                                textDirection: TextDirection.rtl,
                                style: const TextStyle(fontSize: 10, color: Colors.black54),
                              ),
                              trailing: Container(
                                width: 12,
                                height: 12,
                                decoration: BoxDecoration(color: groupColor, shape: BoxShape.circle),
                              ),
                              children: [
                                Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.stretch,
                                    children: [
                                      const Text('بازه(های) زمانی:', textDirection: TextDirection.rtl, style: TextStyle(fontSize: 10, color: Colors.grey)),
                                      const SizedBox(height: 2),
                                      ...mergedRanges.map((r) => Text('• $r', textDirection: TextDirection.rtl, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600))),
                                      if (hasAudio || hasImg) ...[
                                        const SizedBox(height: 6),
                                        Row(
                                          children: [
                                            if (hasAudio)
                                              Chip(
                                                avatar: const Icon(Icons.play_circle_fill, size: 16, color: Colors.green),
                                                label: const Text('پخش صدا', style: TextStyle(fontSize: 10)),
                                                backgroundColor: Colors.green.shade50,
                                              ),
                                            const SizedBox(width: 6),
                                            if (hasImg)
                                              Chip(
                                                avatar: const Icon(Icons.remove_red_eye, size: 16, color: Colors.purple),
                                                label: const Text('مشاهده تصویر', style: TextStyle(fontSize: 10)),
                                                backgroundColor: Colors.purple.shade50,
                                              ),
                                          ],
                                        ),
                                      ],
                                      const SizedBox(height: 4),
                                      Align(
                                        alignment: Alignment.centerLeft,
                                        child: TextButton.icon(
                                          onPressed: () {
                                            setState(() {
                                              for (var k in keys) {
                                                _currentDayCells.remove(k);
                                              }
                                            });
                                          },
                                          icon: const Icon(Icons.delete, size: 14, color: Colors.red),
                                          label: const Text('حذف این گروه', style: TextStyle(color: Colors.red, fontSize: 10)),
                                        ),
                                      )
                                    ],
                                  ),
                                )
                              ],
                            ),
                          ),
                        );
                      }),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildClockCard({required String title, required bool isPm}) {
    int baseKey = isPm ? 48 : 0;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, 1))],
      ),
      child: Column(
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: isPm ? Colors.deepPurple : Colors.blueGrey,
            ),
          ),
          const SizedBox(height: 4),
          LayoutBuilder(
            builder: (ctx, constraints) {
              double size = constraints.maxWidth;
              return GestureDetector(
                onTapUp: (details) {
                  Offset local = details.localPosition;
                  Offset center = Offset(size / 2, size / 2);
                  Offset d = local - center;
                  double r = d.distance;
                  double maxR = (size / 2) * _scaleFactor;
                  if (r > maxR) return;

                  double angle = math.atan2(d.dy, d.dx);
                  double normAngle = (angle + math.pi / 2) % (2 * math.pi);
                  if (normAngle < 0) normAngle += 2 * math.pi;

                  int hour = (normAngle / (2 * math.pi / 12)).floor();
                  int ring = (r / (maxR / 4)).floor();
                  if (ring > 3) ring = 3;

                  int cellKey = baseKey + (hour * 4 + ring);
                  _toggleCellSelection(cellKey);
                },
                child: SizedBox(
                  width: size,
                  height: size,
                  child: CustomPaint(
                    painter: MiniDodecagonPainter(
                      cells: _currentDayCells,
                      baseKey: baseKey,
                      currentTime: _now,
                      selectedKeys: _selectedCellKeys,
                      currentCellIndex: _currentCellIndex,
                      isToday: _isToday,
                      isPastDay: _isPastDay,
                      scaleFactor: _scaleFactor,
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

/// تقویم پاپ‌آپ کامل هجری شمسی (جلالی)
class JalaliMonthCalendarDialog extends StatefulWidget {
  final DateTime initialDate;
  final ValueChanged<DateTime> onDateSelected;

  const JalaliMonthCalendarDialog({
    super.key,
    required this.initialDate,
    required this.onDateSelected,
  });

  @override
  State<JalaliMonthCalendarDialog> createState() => _JalaliMonthCalendarDialogState();
}

class _JalaliMonthCalendarDialogState extends State<JalaliMonthCalendarDialog> {
  late int _jYear;
  late int _jMonth;

  @override
  void initState() {
    super.initState();
    JalaliDate j = JalaliDate.fromDateTime(widget.initialDate);
    _jYear = j.year;
    _jMonth = j.month;
  }

  void _prevMonth() {
    setState(() {
      if (_jMonth == 1) {
        _jMonth = 12;
        _jYear--;
      } else {
        _jMonth--;
      }
    });
  }

  void _nextMonth() {
    setState(() {
      if (_jMonth == 12) {
        _jMonth = 1;
        _jYear++;
      } else {
        _jMonth++;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    int daysCount = JalaliDate.daysInMonth(_jYear, _jMonth);
    // روز اول ماه چه روزی از هفته است
    DateTime firstDayG = JalaliDate(_jYear, _jMonth, 1).toDateTime();
    // در فلاتر دوشنبه = 1 ... یکشنبه = 7 است. برای تقویم شمسی: شنبه = 0
    int firstWeekdayShamsi = (firstDayG.weekday + 1) % 7;

    JalaliDate selectedJalali = JalaliDate.fromDateTime(widget.initialDate);

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        padding: const EdgeInsets.all(14),
        width: 320,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // سربرگ ماه و سال شمسی
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  icon: const Icon(Icons.arrow_back_ios, size: 16),
                  onPressed: _prevMonth,
                ),
                Text(
                  '${JalaliDate.monthNames[_jMonth - 1]} $_jYear',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                ),
                IconButton(
                  icon: const Icon(Icons.arrow_forward_ios, size: 16),
                  onPressed: _nextMonth,
                ),
              ],
            ),
            const Divider(),
            // سربرگ روزهای هفته
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: JalaliDate.weekDaysShort.reversed.map((d) {
                return SizedBox(
                  width: 32,
                  child: Text(
                    d,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 11,
                      color: d == 'ج' ? Colors.red : Colors.blueGrey,
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 6),
            // جدول روزها
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 7,
                mainAxisSpacing: 4,
                crossAxisSpacing: 4,
              ),
              itemCount: 42, // ۶ ردیف ۷تایی
              itemBuilder: (ctx, index) {
                // نمایش از راست به چپ
                int col = 6 - (index % 7);
                int row = index ~/ 7;
                int cellIndex = row * 7 + col;

                int dayNumber = cellIndex - firstWeekdayShamsi + 1;
                if (dayNumber < 1 || dayNumber > daysCount) {
                  return const SizedBox.shrink();
                }

                bool isSelected = (_jYear == selectedJalali.year &&
                    _jMonth == selectedJalali.month &&
                    dayNumber == selectedJalali.day);

                DateTime currentCellDateTime = JalaliDate(_jYear, _jMonth, dayNumber).toDateTime();
                DateTime now = DateTime.now();
                bool isToday = (currentCellDateTime.year == now.year &&
                    currentCellDateTime.month == now.month &&
                    currentCellDateTime.day == now.day);

                return InkWell(
                  onTap: () {
                    widget.onDateSelected(currentCellDateTime);
                    Navigator.pop(context);
                  },
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    decoration: BoxDecoration(
                      color: isSelected
                          ? Colors.blueAccent
                          : (isToday ? Colors.blue.shade50 : Colors.transparent),
                      shape: BoxShape.circle,
                      border: isToday && !isSelected
                          ? Border.all(color: Colors.blueAccent, width: 1.5)
                          : null,
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '$dayNumber',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: isSelected || isToday ? FontWeight.bold : FontWeight.normal,
                        color: isSelected ? Colors.white : (col == 6 ? Colors.red : Colors.black87),
                      ),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('بستن'),
              ),
            )
          ],
        ),
      ),
    );
  }
}

class MiniDodecagonPainter extends CustomPainter {
  final Map<int, CellData> cells;
  final int baseKey;
  final DateTime currentTime;
  final Set<int> selectedKeys;
  final int currentCellIndex;
  final bool isToday;
  final bool isPastDay;
  final double scaleFactor;

  MiniDodecagonPainter({
    required this.cells,
    required this.baseKey,
    required this.currentTime,
    required this.selectedKeys,
    required this.currentCellIndex,
    required this.isToday,
    required this.isPastDay,
    required this.scaleFactor,
  });

  final List<String> romanNumerals = const [
    'XII', 'I', 'II', 'III', 'IV', 'V',
    'VI', 'VII', 'VIII', 'IX', 'X', 'XI'
  ];

  final List<Color> romanColors = const [
    Color(0xFFD32F2F), Color(0xFFE65100), Color(0xFFF57F17),
    Color(0xFF2E7D32), Color(0xFF00838F), Color(0xFF1565C0),
    Color(0xFF6A1B9A), Color(0xFFAD1457), Color(0xFF4E342E),
    Color(0xFF37474F), Color(0xFF00695C), Color(0xFFBF360C)
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxR = (math.min(size.width, size.height) / 2) * scaleFactor;
    final ringStep = maxR / 4;

    final linePaint = Paint()
      ..color = Colors.black45
      ..strokeWidth = 0.8
      ..style = PaintingStyle.stroke;

    final hatchPaint = Paint()
      ..color = Colors.black.withOpacity(0.08)
      ..strokeWidth = 1.0;

    bool isCurrentAm = currentTime.hour < 12;
    bool isClockAm = (baseKey == 0);
    double partitionProgress = 0.0;
    if (isToday && (isCurrentAm == isClockAm)) {
      int secondInQuarter = (currentTime.minute % 15) * 60 + currentTime.second;
      partitionProgress = secondInQuarter / 900.0;
    }

    // 1. رسم و رنگ‌آمیزی سلول‌ها
    for (int hour = 0; hour < 12; hour++) {
      for (int ring = 0; ring < 4; ring++) {
        int key = baseKey + (hour * 4 + ring);
        double rInner = ring * ringStep;
        double rOuter = (ring + 1) * ringStep;
        double aStart = -math.pi / 2 + hour * (2 * math.pi / 12);
        double aEnd = aStart + (2 * math.pi / 12);

        Path path = Path();
        if (rInner == 0) {
          path.moveTo(center.dx, center.dy);
          path.lineTo(center.dx + rOuter * math.cos(aStart), center.dy + rOuter * math.sin(aStart));
          path.arcToPoint(
            Offset(center.dx + rOuter * math.cos(aEnd), center.dy + rOuter * math.sin(aEnd)),
            radius: Radius.circular(rOuter),
          );
          path.close();
        } else {
          path.moveTo(center.dx + rInner * math.cos(aStart), center.dy + rInner * math.sin(aStart));
          path.lineTo(center.dx + rOuter * math.cos(aStart), center.dy + rOuter * math.sin(aStart));
          path.arcToPoint(
            Offset(center.dx + rOuter * math.cos(aEnd), center.dy + rOuter * math.sin(aEnd)),
            radius: Radius.circular(rOuter),
          );
          path.lineTo(center.dx + rInner * math.cos(aEnd), center.dy + rInner * math.sin(aEnd));
          path.arcToPoint(
            Offset(center.dx + rInner * math.cos(aStart), center.dy + rInner * math.sin(aStart)),
            radius: Radius.circular(rInner),
            clockwise: false,
          );
          path.close();
        }

        if (cells.containsKey(key)) {
          canvas.drawPath(
            path,
            Paint()
              ..color = cells[key]!.color
              ..style = PaintingStyle.fill,
          );
        }

        // های‌لایت کمانی دقیق با گذر زمان (از ابتدای زاویه تا انتها با گذشت ثانیه‌ها)
        if (isToday && key == currentCellIndex && (isCurrentAm == isClockAm)) {
          double aCurrent = aStart + (aEnd - aStart) * partitionProgress;
          Path progressPath = Path();
          if (rInner == 0) {
            progressPath.moveTo(center.dx, center.dy);
            progressPath.lineTo(center.dx + rOuter * math.cos(aStart), center.dy + rOuter * math.sin(aStart));
            progressPath.arcToPoint(
              Offset(center.dx + rOuter * math.cos(aCurrent), center.dy + rOuter * math.sin(aCurrent)),
              radius: Radius.circular(rOuter),
            );
            progressPath.close();
          } else {
            progressPath.moveTo(center.dx + rInner * math.cos(aStart), center.dy + rInner * math.sin(aStart));
            progressPath.lineTo(center.dx + rOuter * math.cos(aStart), center.dy + rOuter * math.sin(aStart));
            progressPath.arcToPoint(
              Offset(center.dx + rOuter * math.cos(aCurrent), center.dy + rOuter * math.sin(aCurrent)),
              radius: Radius.circular(rOuter),
            );
            progressPath.lineTo(center.dx + rInner * math.cos(aCurrent), center.dy + rInner * math.sin(aCurrent));
            progressPath.arcToPoint(
              Offset(center.dx + rInner * math.cos(aStart), center.dy + rInner * math.sin(aStart)),
              radius: Radius.circular(rInner),
              clockwise: false,
            );
            progressPath.close();
          }

          canvas.drawPath(
            progressPath,
            Paint()
              ..color = Colors.redAccent.withOpacity(0.55)
              ..style = PaintingStyle.fill,
          );

          canvas.drawPath(
            path,
            Paint()
              ..color = Colors.redAccent
              ..strokeWidth = 1.6
              ..style = PaintingStyle.stroke,
          );
        }

        // هاشور کم‌رنگ برای زمان‌های گذشته
        bool isPastTime = isPastDay || (isToday && key < currentCellIndex);
        if (isPastTime) {
          canvas.save();
          canvas.clipPath(path);
          Rect bounds = path.getBounds();
          for (double x = bounds.left - bounds.height; x < bounds.right + bounds.height; x += 5) {
            canvas.drawLine(Offset(x, bounds.top), Offset(x + bounds.height, bounds.bottom), hatchPaint);
          }
          canvas.restore();
        }

        if (selectedKeys.contains(key)) {
          canvas.drawPath(
            path,
            Paint()
              ..color = Colors.amber.withOpacity(0.65)
              ..style = PaintingStyle.fill,
          );
          canvas.drawPath(
            path,
            Paint()
              ..color = Colors.black87
              ..strokeWidth = 1.8
              ..style = PaintingStyle.stroke,
          );
        }
      }
    }

    // 2. حلقه‌های متحدالمرکز
    for (int ring = 1; ring <= 4; ring++) {
      double r = ring * ringStep;
      Path poly = Path();
      for (int i = 0; i < 12; i++) {
        double a = -math.pi / 2 + i * (2 * math.pi / 12);
        double x = center.dx + r * math.cos(a);
        double y = center.dy + r * math.sin(a);
        if (i == 0) {
          poly.moveTo(x, y);
        } else {
          poly.lineTo(x, y);
        }
      }
      poly.close();
      canvas.drawPath(poly, linePaint);
    }

    // 3. خطوط شعاعی
    for (int i = 0; i < 12; i++) {
      double a = -math.pi / 2 + i * (2 * math.pi / 12);
      double x = center.dx + maxR * math.cos(a);
      double y = center.dy + maxR * math.sin(a);
      canvas.drawLine(center, Offset(x, y), linePaint);
    }

    // 4. اعداد روی رأس‌های دوازده‌ضلعی
    final textPainter = TextPainter(textDirection: TextDirection.ltr);
    final double vertexTextRadius = maxR + 10.0;

    for (int i = 0; i < 12; i++) {
      double aVertex = -math.pi / 2 + i * (2 * math.pi / 12);
      double x = center.dx + vertexTextRadius * math.cos(aVertex);
      double y = center.dy + vertexTextRadius * math.sin(aVertex);

      textPainter.text = TextSpan(
        text: romanNumerals[i],
        style: TextStyle(
          color: romanColors[i],
          fontSize: 8.8,
          fontWeight: FontWeight.w900,
          shadows: const [
            Shadow(color: Colors.white, blurRadius: 2),
            Shadow(color: Colors.white, blurRadius: 4),
          ],
        ),
      );
      textPainter.layout();

      textPainter.paint(
        canvas,
        Offset(x - textPainter.width / 2, y - textPainter.height / 2),
      );
    }
  }

  @override
  bool shouldRepaint(covariant MiniDodecagonPainter oldDelegate) => true;
}

/// صفحه آنالیز و آمار عملکرد
class AnalyticsScreen extends StatelessWidget {
  final Map<String, Map<int, CellData>> dailyStorage;
  const AnalyticsScreen({super.key, required this.dailyStorage});

  @override
  Widget build(BuildContext context) {
    Map<String, int> taskMinutes = {};
    Map<String, Color> taskColors = {};
    int totalMinutes = 0;

    for (var dayMap in dailyStorage.values) {
      for (var cell in dayMap.values) {
        taskMinutes[cell.note] = (taskMinutes[cell.note] ?? 0) + 15;
        taskColors[cell.note] = cell.color;
        totalMinutes += 15;
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('آنالیز و آمار عملکرد', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        centerTitle: true,
        backgroundColor: Colors.white,
        elevation: 0.5,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, 2))],
                ),
                child: Column(
                  children: [
                    const Text('نمودار سهم فعالیت‌ها (Pie Chart)', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 16),
                    if (totalMinutes == 0)
                      const Padding(
                        padding: EdgeInsets.all(24.0),
                        child: Text('هنوز اطلاعاتی برای آنالیز ثبت نشده است.', style: TextStyle(color: Colors.grey)),
                      )
                    else ...[
                      SizedBox(
                        width: 170,
                        height: 170,
                        child: CustomPaint(
                          painter: PieChartPainter(taskMinutes: taskMinutes, taskColors: taskColors, total: totalMinutes),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text('مجموع ساعات ثبت‌شده: ${(totalMinutes / 60).toStringAsFixed(1)} ساعت', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                    ]
                  ],
                ),
              ),
              const SizedBox(height: 16),
              if (taskMinutes.isNotEmpty)
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, 1))],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text('جزئیات زمان اختصاص‌یافته:', textDirection: TextDirection.rtl, style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                      const Divider(),
                      ...taskMinutes.entries.map((e) {
                        double percent = (e.value / totalMinutes) * 100;
                        Color c = taskColors[e.key] ?? Colors.blue;
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('${percent.toStringAsFixed(1)}٪  (${e.value} دقیقه)', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                              Row(
                                children: [
                                  Text(e.key, style: const TextStyle(fontSize: 12)),
                                  const SizedBox(width: 6),
                                  Container(width: 10, height: 10, decoration: BoxDecoration(color: c, shape: BoxShape.circle)),
                                ],
                              ),
                            ],
                          ),
                        );
                      }),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class PieChartPainter extends CustomPainter {
  final Map<String, int> taskMinutes;
  final Map<String, Color> taskColors;
  final int total;

  PieChartPainter({required this.taskMinutes, required this.taskColors, required this.total});

  @override
  void paint(Canvas canvas, Size size) {
    if (total == 0) return;
    Offset center = Offset(size.width / 2, size.height / 2);
    double radius = size.width / 2;
    double startAngle = -math.pi / 2;

    for (var entry in taskMinutes.entries) {
      double sweepAngle = (entry.value / total) * 2 * math.pi;
      Color color = taskColors[entry.key] ?? Colors.blue;

      final paint = Paint()
        ..color = color
        ..style = PaintingStyle.fill;

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        sweepAngle,
        true,
        paint,
      );

      final strokePaint = Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5;

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        sweepAngle,
        true,
        strokePaint,
      );

      startAngle += sweepAngle;
    }

    canvas.drawCircle(center, radius * 0.45, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
