import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';

void main() {
  runApp(const DodecagonPlannerApp());
}

class DodecagonPlannerApp extends StatefulWidget {
  const DodecagonPlannerApp({super.key});

  @override
  State<DodecagonPlannerApp> createState() => _DodecagonPlannerAppState();
}

class _DodecagonPlannerAppState extends State<DodecagonPlannerApp> {
  Color _themeColor = const Color(0xFF1E88E5);
  double _fontSizeDelta = 0.0;

  void updateTheme(Color c, double fontDelta) {
    setState(() {
      _themeColor = c;
      _fontSizeDelta = fontDelta;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'برنامه‌ریزی روزانه دوازده‌ضلعی',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.light,
        scaffoldBackgroundColor: const Color(0xFFF8FAFC),
        primaryColor: _themeColor,
        colorScheme: ColorScheme.fromSeed(seedColor: _themeColor, brightness: Brightness.light),
        useMaterial3: true,
      ),
      darkTheme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF0F172A),
        primaryColor: _themeColor,
        colorScheme: ColorScheme.fromSeed(seedColor: _themeColor, brightness: Brightness.dark),
        useMaterial3: true,
      ),
      themeMode: ThemeMode.system,
      home: MainNavigationScreen(
        onUpdateTheme: updateTheme,
        fontSizeDelta: _fontSizeDelta,
      ),
    );
  }
}

/// تقویم و تبدیل تاریخ شمسی (جلالی)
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

  static const List<String> weekDaysShort = ['ش', 'ی', 'د', 'س', 'چ', 'پ', 'ج'];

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
    int rem = (year - 979) % 33;
    bool isLeap = (rem == 1 || rem == 5 || rem == 9 || rem == 13 || rem == 17 || rem == 22 || rem == 26 || rem == 30);
    return isLeap ? 30 : 29;
  }

  String get formatted => '$day ${monthNames[month - 1]} $year';
  String get keyFormat => '$year-${month.toString().padLeft(2, '0')}-${day.toString().padLeft(2, '0')}';
}

/// مدل داده هر خانه
class CellData {
  Color color;
  String note;
  bool isDone;
  String? audioNote;
  String? imageNote;
  String? alarmTime; // مثلا 14:30

  CellData({
    required this.color,
    required this.note,
    this.isDone = false,
    this.audioNote,
    this.imageNote,
    this.alarmTime,
  });

  Map<String, dynamic> toJson() => {
    'color': color.value,
    'note': note,
    'isDone': isDone,
    'audioNote': audioNote,
    'imageNote': imageNote,
    'alarmTime': alarmTime,
  };

  factory CellData.fromJson(Map<String, dynamic> json) => CellData(
    color: Color(json['color'] as int),
    note: json['note'] as String,
    isDone: json['isDone'] as bool? ?? false,
    audioNote: json['audioNote'] as String?,
    imageNote: json['imageNote'] as String?,
    alarmTime: json['alarmTime'] as String?,
  );
}

class MainNavigationScreen extends StatefulWidget {
  final Function(Color, double) onUpdateTheme;
  final double fontSizeDelta;
  const MainNavigationScreen({
    super.key,
    required this.onUpdateTheme,
    required this.fontSizeDelta,
  });

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _currentTab = 0;
  final Map<String, Map<int, CellData>> _dailyStorage = {};

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentTab,
        children: [
          PlannerScreen(dailyStorage: _dailyStorage, fontDelta: widget.fontSizeDelta),
          AnalyticsScreen(dailyStorage: _dailyStorage),
          SettingsScreen(
            dailyStorage: _dailyStorage,
            onUpdateTheme: widget.onUpdateTheme,
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentTab,
        onDestinationSelected: (idx) => setState(() => _currentTab = idx),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.access_time_rounded),
            selectedIcon: Icon(Icons.access_time_filled),
            label: 'برنامه روزانه',
          ),
          NavigationDestination(
            icon: Icon(Icons.pie_chart_outline),
            selectedIcon: Icon(Icons.pie_chart),
            label: 'آنالیز و آمار',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: 'تنظیمات و بک‌آپ',
          ),
        ],
      ),
    );
  }
}

class PlannerScreen extends StatefulWidget {
  final Map<String, Map<int, CellData>> dailyStorage;
  final double fontDelta;
  const PlannerScreen({super.key, required this.dailyStorage, required this.fontDelta});

  @override
  State<PlannerScreen> createState() => _PlannerScreenState();
}

class _PlannerScreenState extends State<PlannerScreen> {
  DateTime _selectedDate = DateTime.now();
  late Timer _clockTimer;
  DateTime _now = DateTime.now();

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

  bool _isRecording = false;
  int _recordedSeconds = 0;
  Timer? _recordTimer;
  String? _currentAudioFile;
  String? _currentImageFile;
  String? _assignedAlarm;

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
    _recordTimer?.cancel();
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
      _currentAudioFile = null;
      _currentImageFile = null;
      _assignedAlarm = null;
    });
  }

  void _goToToday() {
    setState(() {
      _selectedDate = DateTime.now();
      _selectedCellKeys.clear();
      _noteController.clear();
      _currentAudioFile = null;
      _currentImageFile = null;
      _assignedAlarm = null;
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
          _currentAudioFile = item.audioNote;
          _currentImageFile = item.imageNote;
          _assignedAlarm = item.alarmTime;
        } else {
          _noteController.text = '';
          _selectedColor = _palette[5];
          _currentAudioFile = null;
          _currentImageFile = null;
          _assignedAlarm = null;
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
          audioNote: _currentAudioFile,
          imageNote: _currentImageFile,
          alarmTime: _assignedAlarm,
        );
      }
      _selectedCellKeys.clear();
      _noteController.clear();
      _currentAudioFile = null;
      _currentImageFile = null;
      _assignedAlarm = null;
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
      _currentAudioFile = null;
      _currentImageFile = null;
      _assignedAlarm = null;
    });
  }

  void _startHoldRecording() {
    setState(() {
      _isRecording = true;
      _recordedSeconds = 0;
    });
    _recordTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      setState(() => _recordedSeconds++);
    });
  }

  void _stopHoldRecording() {
    _recordTimer?.cancel();
    setState(() {
      _isRecording = false;
      if (_recordedSeconds >= 1) {
        _currentAudioFile = 'voice_${DateTime.now().millisecondsSinceEpoch}.m4a';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('صوت به مدت $_recordedSeconds ثانیه ضبط و متصل شد.'),
            duration: const Duration(seconds: 1),
          ),
        );
      }
    });
  }

  void _pickTimeAlarm() async {
    TimeOfDay? t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (t != null) {
      setState(() {
        _assignedAlarm = '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
      });
    }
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
          style: TextStyle(fontSize: 14 + widget.fontDelta, fontWeight: FontWeight.bold),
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
      bottomNavigationBar: SafeArea(
        child: Container(
          decoration: const BoxDecoration(color: Color(0xFFFFFFFF), border: Border(top: BorderSide(color: Color(0xFF1E293B), width: 1.2)), boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 6, offset: Offset(0, -2))]),
          child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Padding(padding: const EdgeInsets.fromLTRB(10, 6, 10, 0), child: Text(_selectedCellKeys.isEmpty ? 'پنل ثابت تسک: خانه‌ای را لمس کنید، عنوان و رنگ را انتخاب و تخصیص تسک را بزنید.' : 'تعداد پارت‌های انتخابی: ${_selectedCellKeys.length}', textDirection: TextDirection.rtl, style: TextStyle(fontSize: 11 + widget.fontDelta, fontWeight: FontWeight.bold, color: const Color(0xFF0F172A)))),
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
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12 + widget.fontDelta, color: Colors.blueAccent),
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
                        style: TextStyle(fontSize: 13 + widget.fontDelta),
                        decoration: const InputDecoration(
                          hintText: 'عنوان کار (خالی = بدون عنوان)...',
                          border: OutlineInputBorder(),
                          isDense: true,
                          contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                        ),
                      ),
                      const SizedBox(height: 8),

                      // ردیف آلارم، تصویر و ضبط صوتی با نگه‌داشتن دست
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          // دکمه نگه‌داشتن برای ضبط صدا (Push to Talk)
                          GestureDetector(
                            onTapDown: (_) => _startHoldRecording(),
                            onTapUp: (_) => _stopHoldRecording(),
                            onTapCancel: () => _stopHoldRecording(),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                color: _isRecording ? Colors.red.shade100 : (_currentAudioFile != null ? Colors.green.shade50 : Colors.grey.shade100),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: _isRecording ? Colors.red : (_currentAudioFile != null ? Colors.green : Colors.grey.shade300)),
                              ),
                              child: Row(
                                children: [
                                  Icon(_isRecording ? Icons.mic : (_currentAudioFile != null ? Icons.mic_external_on : Icons.mic_none),
                                      size: 16, color: _isRecording ? Colors.red : (_currentAudioFile != null ? Colors.green : Colors.black87)),
                                  const SizedBox(width: 4),
                                  Text(
                                    _isRecording ? 'در حال ضبط (${_recordedSeconds}s)' : (_currentAudioFile != null ? 'صوت ذخیره شد' : 'نگه‌دارید برای ضبط'),
                                    style: TextStyle(fontSize: 10 + widget.fontDelta, color: _isRecording ? Colors.red : Colors.black87),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          // دکمه تنظیم آلارم
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4)),
                            icon: Icon(Icons.alarm, size: 15, color: _assignedAlarm != null ? Colors.orange : Colors.grey),
                            label: Text(_assignedAlarm ?? 'آلارم', style: TextStyle(fontSize: 10 + widget.fontDelta)),
                            onPressed: _pickTimeAlarm,
                          ),
                          // افزودن تصویر
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4)),
                            icon: Icon(Icons.photo, size: 15, color: _currentImageFile != null ? Colors.purple : Colors.grey),
                            label: Text(_currentImageFile != null ? 'عکس دارد' : 'عکس', style: TextStyle(fontSize: 10 + widget.fontDelta)),
                            onPressed: () {
                              setState(() {
                                _currentImageFile = _currentImageFile == null ? 'photo_${DateTime.now().millisecondsSinceEpoch}.jpg' : null;
                              });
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
                            style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8)),
                            onPressed: _saveSelectedCells,
                            child: const Text('تخصیص تسک', style: TextStyle(fontSize: 12)),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ])),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            children: [
              // نوار ورق زدن تاریخ و تقویم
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
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.calendar_month, size: 16, color: Colors.blueAccent),
                                const SizedBox(width: 6),
                                Text(
                                  '$weekDayName، ${jalali.formatted}',
                                  style: TextStyle(
                                    fontSize: 13 + widget.fontDelta,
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

              // نوار تنظیم اندازه ساعت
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
                    Text('اندازه ساعت', style: TextStyle(fontSize: 10 + widget.fontDelta, color: Colors.grey)),
                  ],
                ),
              ),

              // صبح (AM 00:00-12:00) و عصر (PM 12:00-24:00) هم‌زمان: کنار هم در پهن، بالا/پایین در باریک
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6.0),
                child: LayoutBuilder(
                  builder: (ctx, constraints) {
                    final amCard = _buildClockCard(title: 'صبح (AM) 00:00 - 12:00', isPm: false);
                    final pmCard = _buildClockCard(title: 'عصر (PM) 12:00 - 24:00', isPm: true);
                    if (constraints.maxWidth >= 600) {
                      return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: amCard), const SizedBox(width: 6), Expanded(child: pmCard)]);
                    }
                    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [amCard, const SizedBox(height: 6), pmCard]);
                  },
                ),
              ),

              const SizedBox(height: 8),

              const SizedBox(height: 8),

              // چک‌لیست درختی کارهای روز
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
                        Text('تعداد دسته‌ها: ${groupedTasks.length}', style: TextStyle(fontSize: 11 + widget.fontDelta, color: Colors.grey)),
                        Text('کارهای ${jalali.day} ${JalaliDate.monthNames[jalali.month - 1]}',
                            textDirection: TextDirection.rtl,
                            style: TextStyle(fontSize: 13 + widget.fontDelta, fontWeight: FontWeight.bold)),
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
                        bool hasAudio = taskList.any((e) => e.value.audioNote != null);
                        bool hasImg = taskList.any((e) => e.value.imageNote != null);
                        String? alarm = taskList.firstWhere((e) => e.value.alarmTime != null, orElse: () => taskList.first).value.alarmTime;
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
                                        fontSize: 13 + widget.fontDelta,
                                        color: allDone ? Colors.grey : groupColor,
                                        decoration: allDone ? TextDecoration.lineThrough : null,
                                      ),
                                    ),
                                  ),
                                  if (alarm != null)
                                    Padding(
                                      padding: const EdgeInsets.symmetric(horizontal: 2),
                                      child: Row(
                                        children: [
                                          const Icon(Icons.alarm, size: 13, color: Colors.orange),
                                          Text(alarm, style: const TextStyle(fontSize: 9, color: Colors.orange, fontWeight: FontWeight.bold)),
                                        ],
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
                                style: TextStyle(fontSize: 10 + widget.fontDelta, color: Colors.black54),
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
                                      ...mergedRanges.map((r) => Text('• $r', textDirection: TextDirection.rtl, style: TextStyle(fontSize: 11 + widget.fontDelta, fontWeight: FontWeight.w600))),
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
              fontSize: 12 + widget.fontDelta,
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
                    painter: StrictPolygonDodecagonPainter(
                      cells: _currentDayCells,
                      baseKey: baseKey,
                      currentTime: _now,
                      selectedKeys: _selectedCellKeys,
                      currentCellIndex: _currentCellIndex,
                      isToday: _isToday,
                      isPastDay: _isPastDay,
                      scaleFactor: _scaleFactor,
                      isDarkMode: Theme.of(context).brightness == Brightness.dark,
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

/// رسم کاملاً دقیق هندسی دوازده‌ضلعی با رأس‌ها و یال‌های راست (تطابق کامل رنگ و قاب)
class StrictPolygonDodecagonPainter extends CustomPainter {
  final Map<int, CellData> cells;
  final int baseKey;
  final DateTime currentTime;
  final Set<int> selectedKeys;
  final int currentCellIndex;
  final bool isToday;
  final bool isPastDay;
  final double scaleFactor;
  final bool isDarkMode;

  StrictPolygonDodecagonPainter({
    required this.cells,
    required this.baseKey,
    required this.currentTime,
    required this.selectedKeys,
    required this.currentCellIndex,
    required this.isToday,
    required this.isPastDay,
    required this.scaleFactor,
    this.isDarkMode = false,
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

  Offset _getVertex(Offset center, double r, int index) {
    double angle = -math.pi / 2 + index * (2 * math.pi / 12);
    return Offset(center.dx + r * math.cos(angle), center.dy + r * math.sin(angle));
  }

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxR = (math.min(size.width, size.height) / 2) * scaleFactor;
    final ringStep = maxR / 4;

    final Color fgColor = isDarkMode ? const Color(0xFFE2E8F0) : const Color(0xFF1E293B);
    final Color fgDark = isDarkMode ? const Color(0xFFF1F5F9) : const Color(0xFF0F172A);
    {
      Path bg = Path();
      for (int i = 0; i < 12; i++) {
        Offset pt = _getVertex(center, maxR, i);
        if (i == 0) { bg.moveTo(pt.dx, pt.dy); } else { bg.lineTo(pt.dx, pt.dy); }
      }
      bg.close();
      canvas.drawPath(bg, Paint()..color = (isDarkMode ? const Color(0xFF1E293B) : const Color(0xFFFFFFFF))..style = PaintingStyle.fill);
      canvas.drawPath(bg, Paint()..color = fgDark..strokeWidth = 2.4..style = PaintingStyle.stroke);
    }
    final linePaint = Paint()
      ..color = fgColor
      ..strokeWidth = 1.6
      ..style = PaintingStyle.stroke;

    final hatchPaint = Paint()
      ..color = (isDarkMode ? Colors.white : const Color(0xFF0F172A)).withOpacity(isDarkMode ? 0.25 : 0.22)
      ..strokeWidth = 1.2;

    bool isCurrentAm = currentTime.hour < 12;
    bool isClockAm = (baseKey == 0);
    double partitionProgress = 0.0;
    if (isToday && (isCurrentAm == isClockAm)) {
      int secondInQuarter = (currentTime.minute % 15) * 60 + currentTime.second;
      partitionProgress = secondInQuarter / 900.0;
    }

    // ۱. رنگ‌آمیزی هندسی سلول‌ها با اضلاع تخت و منطبق (بدون کمان دایره‌ای)
    for (int hour = 0; hour < 12; hour++) {
      int nextHour = (hour + 1) % 12;

      for (int ring = 0; ring < 4; ring++) {
        int key = baseKey + (hour * 4 + ring);
        double rInner = ring * ringStep;
        double rOuter = (ring + 1) * ringStep;

        Offset pInner1 = _getVertex(center, rInner, hour);
        Offset pInner2 = _getVertex(center, rInner, nextHour);
        Offset pOuter1 = _getVertex(center, rOuter, hour);
        Offset pOuter2 = _getVertex(center, rOuter, nextHour);

        Path cellPath = Path();
        if (ring == 0) {
          cellPath.moveTo(center.dx, center.dy);
          cellPath.lineTo(pOuter1.dx, pOuter1.dy);
          cellPath.lineTo(pOuter2.dx, pOuter2.dy);
          cellPath.close();
        } else {
          cellPath.moveTo(pInner1.dx, pInner1.dy);
          cellPath.lineTo(pOuter1.dx, pOuter1.dy);
          cellPath.lineTo(pOuter2.dx, pOuter2.dy);
          cellPath.lineTo(pInner2.dx, pInner2.dy);
          cellPath.close();
        }

        // رنگ اصلی سلول
        if (cells.containsKey(key)) {
          canvas.drawPath(
            cellPath,
            Paint()
              ..color = cells[key]!.color
              ..style = PaintingStyle.fill,
          );
        }

        // های‌لایت پیشرفت زمان جاری منطبق با چندضلعی (تخت و بدون بیرون‌زدگی دایره‌ای)
        if (isToday && key == currentCellIndex && (isCurrentAm == isClockAm)) {
          Offset pOuterProgress = Offset.lerp(pOuter1, pOuter2, partitionProgress)!;
          Offset pInnerProgress = (ring == 0) ? center : Offset.lerp(pInner1, pInner2, partitionProgress)!;

          Path progressPath = Path();
          if (ring == 0) {
            progressPath.moveTo(center.dx, center.dy);
            progressPath.lineTo(pOuter1.dx, pOuter1.dy);
            progressPath.lineTo(pOuterProgress.dx, pOuterProgress.dy);
            progressPath.close();
          } else {
            progressPath.moveTo(pInner1.dx, pInner1.dy);
            progressPath.lineTo(pOuter1.dx, pOuter1.dy);
            progressPath.lineTo(pOuterProgress.dx, pOuterProgress.dy);
            progressPath.lineTo(pInnerProgress.dx, pInnerProgress.dy);
            progressPath.close();
          }

          canvas.drawPath(
            progressPath,
            Paint()
              ..color = Colors.redAccent.withOpacity(0.55)
              ..style = PaintingStyle.fill,
          );

          // کادر پررنگ لبه پیشروی
          canvas.drawPath(
            cellPath,
            Paint()
              ..color = Colors.redAccent
              ..strokeWidth = 1.5
              ..style = PaintingStyle.stroke,
          );
        }

        // هاشور زمان گذشته
        bool isPastTime = isPastDay || (isToday && key < currentCellIndex);
        if (isPastTime) {
          canvas.save();
          canvas.clipPath(cellPath);
          Rect bounds = cellPath.getBounds();
          for (double x = bounds.left - bounds.height; x < bounds.right + bounds.height; x += 5) {
            canvas.drawLine(Offset(x, bounds.top), Offset(x + bounds.height, bounds.bottom), hatchPaint);
          }
          canvas.restore();
        }

        // سلول انتخابی
        if (selectedKeys.contains(key)) {
          canvas.drawPath(
            cellPath,
            Paint()
              ..color = Colors.amber.withOpacity(0.65)
              ..style = PaintingStyle.fill,
          );
          canvas.drawPath(
            cellPath,
            Paint()
              ..color = Colors.black87
              ..strokeWidth = 1.8
              ..style = PaintingStyle.stroke,
          );
        }
      }
    }

    // ۲. رسم اضلاع دوازده‌ضلعی حلقه‌ها
    for (int ring = 1; ring <= 4; ring++) {
      double r = ring * ringStep;
      Path poly = Path();
      for (int i = 0; i < 12; i++) {
        Offset pt = _getVertex(center, r, i);
        if (i == 0) {
          poly.moveTo(pt.dx, pt.dy);
        } else {
          poly.lineTo(pt.dx, pt.dy);
        }
      }
      poly.close();
      canvas.drawPath(poly, linePaint);
    }

    // ۳. خطوط شعاعی
    for (int i = 0; i < 12; i++) {
      Offset outerPt = _getVertex(center, maxR, i);
      canvas.drawLine(center, outerPt, linePaint);
    }

    // ۴. عقربه زنده، sweep و هاب مرکزی روی نیمه جاری AM/PM
    if (isToday && (isCurrentAm == isClockAm)) {
      final double hour12 = (currentTime.hour % 12) + currentTime.minute / 60.0 + currentTime.second / 3600.0;
      final double handAngle = -math.pi / 2 + hour12 * (2 * math.pi / 12);
      final Offset handTip = Offset(center.dx + maxR * math.cos(handAngle), center.dy + maxR * math.sin(handAngle));
      canvas.drawLine(center, handTip, Paint()..color = const Color(0xFFDC2626)..strokeWidth = 3.2..style = PaintingStyle.stroke..strokeCap = StrokeCap.round);
      canvas.drawCircle(center, 7.0, Paint()..color = fgDark..style = PaintingStyle.fill);
      canvas.drawCircle(center, 7.0, Paint()..color = (isDarkMode ? const Color(0xFF0F172A) : Colors.white)..strokeWidth = 1.8..style = PaintingStyle.stroke);
      canvas.drawCircle(center, 3.0, Paint()..color = const Color(0xFFDC2626)..style = PaintingStyle.fill);
      canvas.drawCircle(handTip, 4.0, Paint()..color = const Color(0xFFDC2626)..style = PaintingStyle.fill);
    } else {
      canvas.drawCircle(center, 6.0, Paint()..color = fgDark..style = PaintingStyle.fill);
      canvas.drawCircle(center, 6.0, Paint()..color = (isDarkMode ? const Color(0xFF0F172A) : Colors.white)..strokeWidth = 1.5..style = PaintingStyle.stroke);
    }

    // ۴. رسم اعداد رومی بر روی رئوس بیرونی
    final textPainter = TextPainter(textDirection: TextDirection.ltr);
    final double vertexTextRadius = maxR + 10.0;

    for (int i = 0; i < 12; i++) {
      Offset vText = _getVertex(center, vertexTextRadius, i);
      textPainter.text = TextSpan(
        text: romanNumerals[i],
        style: TextStyle(
          color: isDarkMode ? romanColors[i] : Color.lerp(romanColors[i], const Color(0xFF0F172A), 0.72)!,
          fontSize: 10.5,
          fontWeight: FontWeight.w900,
          shadows: isDarkMode ? const [] : const [Shadow(color: Colors.white, blurRadius: 2), Shadow(color: Colors.white, blurRadius: 4)],
        ),
      );
      textPainter.layout();
      textPainter.paint(
        canvas,
        Offset(vText.dx - textPainter.width / 2, vText.dy - textPainter.height / 2),
      );
    }
  }

  @override
  bool shouldRepaint(covariant StrictPolygonDodecagonPainter oldDelegate) => true;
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
    DateTime firstDayG = JalaliDate(_jYear, _jMonth, 1).toDateTime();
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
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 7,
                mainAxisSpacing: 4,
                crossAxisSpacing: 4,
              ),
              itemCount: 42,
              itemBuilder: (ctx, index) {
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

/// صفحه آنالیز و آمار عملکرد پیشرفته با انتخاب بازه زمانی و اشکال متفاوت نمودار
class AnalyticsScreen extends StatefulWidget {
  final Map<String, Map<int, CellData>> dailyStorage;
  const AnalyticsScreen({super.key, required this.dailyStorage});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  // 0: امروز، 1: ۳ روز اخیر، 2: ۷ روز اخیر (هفته)، 3: کل داده‌ها
  int _rangeFilter = 0;
  // 0: Donut/Pie, 1: Bar Chart, 2: Stat Cards
  int _chartStyle = 0;

  @override
  Widget build(BuildContext context) {
    DateTime now = DateTime.now();
    DateTime todayStart = DateTime(now.year, now.month, now.day);

    Map<String, int> taskMinutes = {};
    Map<String, Color> taskColors = {};
    int totalMinutes = 0;

    for (var dateKey in widget.dailyStorage.keys) {
      List<String> parts = dateKey.split('-');
      if (parts.length != 3) continue;
      JalaliDate jDate = JalaliDate(int.parse(parts[0]), int.parse(parts[1]), int.parse(parts[2]));
      DateTime dt = jDate.toDateTime();

      bool include = false;
      if (_rangeFilter == 0) {
        // فقط امروز
        include = (dt.year == todayStart.year && dt.month == todayStart.month && dt.day == todayStart.day);
      } else if (_rangeFilter == 1) {
        // ۳ روز اخیر
        include = dt.isAfter(todayStart.subtract(const Duration(days: 3)));
      } else if (_rangeFilter == 2) {
        // ۷ روز اخیر
        include = dt.isAfter(todayStart.subtract(const Duration(days: 7)));
      } else {
        // کل بازه
        include = true;
      }

      if (include) {
        var dayMap = widget.dailyStorage[dateKey]!;
        for (var cell in dayMap.values) {
          taskMinutes[cell.note] = (taskMinutes[cell.note] ?? 0) + 15;
          taskColors[cell.note] = cell.color;
          totalMinutes += 15;
        }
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
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // انتخاب بازه زمانی
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('محدوده زمانی:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 6),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _buildFilterChip('امروز', 0),
                          const SizedBox(width: 6),
                          _buildFilterChip('۳ روز اخیر', 1),
                          const SizedBox(width: 6),
                          _buildFilterChip('۷ روز اخیر', 2),
                          const SizedBox(width: 6),
                          _buildFilterChip('کل روزها', 3),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),

              // انتخاب حالت نمایش نمودار
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10)),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('نوع نمایش آمار:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                    Row(
                      children: [
                        IconButton(
                          icon: Icon(Icons.pie_chart, color: _chartStyle == 0 ? Colors.blueAccent : Colors.grey),
                          tooltip: 'نمودار دایره‌ای',
                          onPressed: () => setState(() => _chartStyle = 0),
                        ),
                        IconButton(
                          icon: Icon(Icons.bar_chart, color: _chartStyle == 1 ? Colors.blueAccent : Colors.grey),
                          tooltip: 'نمودار میله‌ای',
                          onPressed: () => setState(() => _chartStyle = 1),
                        ),
                        IconButton(
                          icon: Icon(Icons.view_agenda_outlined, color: _chartStyle == 2 ? Colors.blueAccent : Colors.grey),
                          tooltip: 'کارت‌های عملکردی',
                          onPressed: () => setState(() => _chartStyle = 2),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),

              // نمایش نمودار انتخابی
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, 2))],
                ),
                child: Column(
                  children: [
                    if (totalMinutes == 0)
                      const Padding(
                        padding: EdgeInsets.all(24.0),
                        child: Text('در این بازه زمانی فعالیتی ثبت نشده است.', style: TextStyle(color: Colors.grey)),
                      )
                    else ...[
                      if (_chartStyle == 0) ...[
                        SizedBox(
                          width: 170,
                          height: 170,
                          child: CustomPaint(
                            painter: PieChartPainter(taskMinutes: taskMinutes, taskColors: taskColors, total: totalMinutes),
                          ),
                        ),
                      ] else if (_chartStyle == 1) ...[
                        // نمودار میله‌ای
                        ...taskMinutes.entries.map((e) {
                          double ratio = e.value / totalMinutes;
                          Color c = taskColors[e.key] ?? Colors.blue;
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text('${(ratio * 100).toStringAsFixed(1)}٪ (${e.value} دقیقه)', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                                    Text(e.key, style: const TextStyle(fontSize: 12)),
                                  ],
                                ),
                                const SizedBox(height: 3),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(4),
                                  child: LinearProgressIndicator(
                                    value: ratio,
                                    minHeight: 12,
                                    backgroundColor: Colors.grey.shade200,
                                    color: c,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                      ] else ...[
                        // کارت‌های آماری
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: taskMinutes.entries.map((e) {
                            Color c = taskColors[e.key] ?? Colors.blue;
                            return Container(
                              width: 140,
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: c.withOpacity(0.08),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: c.withOpacity(0.4)),
                              ),
                              child: Column(
                                children: [
                                  Text(e.key, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: c)),
                                  const SizedBox(height: 4),
                                  Text('${e.value} دقیقه', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                                  Text('${((e.value / totalMinutes) * 100).toStringAsFixed(1)}٪ از کل', style: const TextStyle(fontSize: 10, color: Colors.black54)),
                                ],
                              ),
                            );
                          }).toList(),
                        ),
                      ],
                      const SizedBox(height: 14),
                      Text('مجموع ساعات ثبت‌شده: ${(totalMinutes / 60).toStringAsFixed(1)} ساعت', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                    ]
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // جدول سهم‌بندی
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
                      const Text('تفکیک جزئی فعالیت‌ها:', textDirection: TextDirection.rtl, style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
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

  Widget _buildFilterChip(String label, int index) {
    bool isSelected = _rangeFilter == index;
    return ChoiceChip(
      label: Text(label, style: TextStyle(fontSize: 11, color: isSelected ? Colors.white : Colors.black87)),
      selected: isSelected,
      selectedColor: Colors.blueAccent,
      onSelected: (val) {
        if (val) setState(() => _rangeFilter = index);
      },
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

/// صفحه تنظیمات، چاپ گزارش، و پشتیبان‌گیری / بازیابی اطلاعات
class SettingsScreen extends StatefulWidget {
  final Map<String, Map<int, CellData>> dailyStorage;
  final Function(Color, double) onUpdateTheme;

  const SettingsScreen({
    super.key,
    required this.dailyStorage,
    required this.onUpdateTheme,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  Color _themeColor = const Color(0xFF1E88E5);
  double _fontDelta = 0.0;
  final TextEditingController _backupController = TextEditingController();

  void _exportPrintHtml() {
    // تهیه فرمت گزارش متنی و چاپی از تمامی روزها
    StringBuffer html = StringBuffer();
    html.writeln('=== گزارش برنامه‌ریزی روزانه دوازده‌ضلعی ===\n');

    widget.dailyStorage.forEach((dayKey, cellMap) {
      if (cellMap.isNotEmpty) {
        html.writeln('تاریخ: $dayKey');
        cellMap.forEach((key, cell) {
          int hour = (key % 48) ~/ 4;
          int min = (key % 4) * 15;
          String timeStr = '${hour.toString().padLeft(2, '0')}:${min.toString().padLeft(2, '0')}';
          html.writeln('  [$timeStr] ${cell.note} (انجام شده: ${cell.isDone ? "بله" : "خیر"})');
        });
        html.writeln('----------------------------------------');
      }
    });

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('پیش‌نمایش خروجی چاپ و PDF', style: TextStyle(fontSize: 14)),
        content: SingleChildScrollView(
          child: SelectableText(
            html.toString(),
            textDirection: TextDirection.rtl,
            style: const TextStyle(fontSize: 11, fontFamily: 'monospace'),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('متن گزارش آماده کپی و پرینت است.')),
              );
            },
            child: const Text('بستن'),
          ),
        ],
      ),
    );
  }

  void _generateBackupJson() {
    Map<String, dynamic> exportData = {};
    widget.dailyStorage.forEach((day, map) {
      exportData[day] = map.map((k, v) => MapEntry(k.toString(), v.toJson()));
    });
    String jsonString = jsonEncode(exportData);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('کد پشتیبان‌گیری (بک‌آپ)', style: TextStyle(fontSize: 14)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('این متن را کپی و در جایی امن ذخیره کنید تا در آینده اطلاعات بازگردد:', style: TextStyle(fontSize: 11)),
            const SizedBox(height: 8),
            Container(
              height: 120,
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(8)),
              child: SelectableText(jsonString, style: const TextStyle(fontSize: 10, fontFamily: 'monospace')),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('تأیید')),
        ],
      ),
    );
  }

  void _restoreBackupDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('بازیابی اطلاعات از بک‌آپ', style: TextStyle(fontSize: 14)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('متن بک‌آپ قبلی را در کادر زیر الصاق (Paste) کنید:', style: TextStyle(fontSize: 11)),
            const SizedBox(height: 8),
            TextField(
              controller: _backupController,
              maxLines: 4,
              decoration: const InputDecoration(border: OutlineInputBorder(), hintText: '{"1403-01-01": ...}'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('انصراف')),
          ElevatedButton(
            onPressed: () {
              try {
                String raw = _backupController.text.trim();
                Map<String, dynamic> decoded = jsonDecode(raw);
                widget.dailyStorage.clear();
                decoded.forEach((day, val) {
                  Map<int, CellData> dayMap = {};
                  (val as Map<String, dynamic>).forEach((k, v) {
                    dayMap[int.parse(k)] = CellData.fromJson(v);
                  });
                  widget.dailyStorage[day] = dayMap;
                });
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('اطلاعات با موفقیت بازیابی شد.')),
                );
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('خطا در قالب داده بک‌آپ!')),
                );
              }
            },
            child: const Text('بازیابی'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('تنظیمات و پشتیبان‌گیری', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        centerTitle: true,
        backgroundColor: Colors.white,
        elevation: 0.5,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(14),
          children: [
            // تنظیمات تم و ظاهر
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('رنگ تم برنامه:', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      Colors.blue, Colors.teal, Colors.deepPurple, Colors.orange, Colors.redAccent
                    ].map((c) {
                      return GestureDetector(
                        onTap: () {
                          setState(() => _themeColor = c);
                          widget.onUpdateTheme(_themeColor, _fontDelta);
                        },
                        child: Container(
                          width: 30,
                          height: 30,
                          decoration: BoxDecoration(
                            color: c,
                            shape: BoxShape.circle,
                            border: Border.all(color: _themeColor == c ? Colors.black : Colors.transparent, width: 2),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 12),
                  const Text('اندازه قلم (فونت):', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                  Slider(
                    value: _fontDelta,
                    min: -2.0,
                    max: 4.0,
                    divisions: 6,
                    label: '${_fontDelta.toInt()}',
                    onChanged: (val) {
                      setState(() => _fontDelta = val);
                      widget.onUpdateTheme(_themeColor, _fontDelta);
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // خروجی چاپی و PDF
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('خروجی PDF و پرینت:', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  const Text('دریافت گزارش تفصیلی از برنامه‌ها و سوابق ثبت‌شده با امکان چاپ و تبدیل به PDF.', style: TextStyle(fontSize: 11, color: Colors.grey)),
                  const SizedBox(height: 8),
                  ElevatedButton.icon(
                    onPressed: _exportPrintHtml,
                    icon: const Icon(Icons.print, size: 18),
                    label: const Text('ایجاد گزارش چاپی و PDF'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // بک‌آپ و بازیابی
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('پشتیبان‌گیری و بازیابی اطلاعات:', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  const Text('شما می‌توانید از سوابق و برنامه‌های خود نسخه پشتیبان تهیه کنید تا حتی در صورت نصب مجدد برنامه، تمامی اطلاعات به راحتی بازیابی شوند.', style: TextStyle(fontSize: 11, color: Colors.grey)),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _generateBackupJson,
                          icon: const Icon(Icons.backup, size: 16),
                          label: const Text('گرفتن بک‌آپ', style: TextStyle(fontSize: 12)),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: _restoreBackupDialog,
                          icon: const Icon(Icons.restore, size: 16),
                          label: const Text('بازیابی اطلاعات', style: TextStyle(fontSize: 12)),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
