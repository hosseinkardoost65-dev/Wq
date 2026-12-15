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
      title: 'برنامه‌ریزی روزانه',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        scaffoldBackgroundColor: const Color(0xFFF4F6F9),
        useMaterial3: true,
      ),
      home: const PlannerScreen(),
    );
  }
}

class CellData {
  Color color;
  String note;
  bool isDone;
  CellData({required this.color, required this.note, this.isDone = false});
}

class PlannerScreen extends StatefulWidget {
  const PlannerScreen({super.key});

  @override
  State<PlannerScreen> createState() => _PlannerScreenState();
}

class _PlannerScreenState extends State<PlannerScreen> {
  final Map<int, CellData> _cells = {};

  final List<Color> _palette = const [
    Color(0xFFE53935), Color(0xFFFB8C00), Color(0xFFFDD835),
    Color(0xFF43A047), Color(0xFF00ACC1), Color(0xFF1E88E5),
    Color(0xFF8E24AA), Color(0xFFD81B60), Color(0xFF6D4C41),
    Color(0xFF546E7A),
  ];

  final Set<int> _selectedCellKeys = {};
  final TextEditingController _noteController = TextEditingController();
  Color _selectedColor = const Color(0xFF1E88E5);

  late Timer _clockTimer;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) {
        setState(() {
          _now = DateTime.now();
        });
      }
    });
  }

  @override
  void dispose() {
    _clockTimer.cancel();
    _noteController.dispose();
    super.dispose();
  }

  int get _currentCellIndex {
    int hour24 = _now.hour;
    int base = hour24 >= 12 ? 48 : 0;
    int hour12 = hour24 % 12;
    int ring = _now.minute ~/ 15;
    return base + (hour12 * 4 + ring);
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
        if (_cells.containsKey(firstKey)) {
          _noteController.text = _cells[firstKey]!.note;
          _selectedColor = _cells[firstKey]!.color;
        } else {
          _noteController.text = '';
          _selectedColor = _palette[5];
        }
      }
    });
  }

  void _saveSelectedCells() {
    if (_selectedCellKeys.isEmpty) return;
    String text = _noteController.text.trim();
    if (text.isEmpty) {
      text = 'بدون عنوان';
    }

    setState(() {
      for (int key in _selectedCellKeys) {
        _cells[key] = CellData(
          color: _selectedColor,
          note: text,
          isDone: _cells[key]?.isDone ?? false,
        );
      }
      _selectedCellKeys.clear();
      _noteController.clear();
    });
    FocusScope.of(context).unfocus();
  }

  void _deleteSelectedCells() {
    setState(() {
      for (int key in _selectedCellKeys) {
        _cells.remove(key);
      }
      _selectedCellKeys.clear();
      _noteController.clear();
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
    Map<String, List<MapEntry<int, CellData>>> groupedTasks = {};
    for (var entry in _cells.entries) {
      String groupKey = '${entry.value.note}_${entry.value.color.value}';
      groupedTasks.putIfAbsent(groupKey, () => []).add(entry);
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'ساعت: ${_now.hour.toString().padLeft(2, '0')}:${_now.minute.toString().padLeft(2, '0')}:${_now.second.toString().padLeft(2, '0')}',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        backgroundColor: Colors.white,
        elevation: 0.5,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            children: [
              const SizedBox(height: 6),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6.0),
                child: Row(
                  children: [
                    Expanded(
                      child: _buildClockCard(
                        title: 'صبح (AM)',
                        isPm: false,
                        currentTime: _now,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: _buildClockCard(
                        title: 'عصر (PM)',
                        isPm: true,
                        currentTime: _now,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 8),

              if (_selectedCellKeys.isNotEmpty) ...[
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 10),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.blueAccent.withOpacity(0.5)),
                    boxShadow: const [
                      BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, 2))
                    ],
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

              const SizedBox(height: 10),

              // چک‌لیست درختی کارهای روزانه
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 10),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: const [
                    BoxShadow(color: Colors.black12, blurRadius: 3, offset: Offset(0, 1))
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('تعداد دسته‌ها: ${groupedTasks.length}', style: const TextStyle(fontSize: 11, color: Colors.grey)),
                        const Text('چک‌لیست درختی کارهای روزانه', textDirection: TextDirection.rtl, style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                      ],
                    ),
                    const Divider(height: 14),
                    if (groupedTasks.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(14.0),
                        child: Text(
                          'خانه‌های مورد نظر از ساعت را لمس کنید تا تسک مشترک ایجاد شود.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.grey, fontSize: 12),
                        ),
                      )
                    else
                      ...groupedTasks.entries.map((group) {
                        var taskList = group.value;
                        String note = taskList.first.value.note;
                        Color groupColor = taskList.first.value.color;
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
                              title: Text(
                                note,
                                textDirection: TextDirection.rtl,
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                  color: allDone ? Colors.grey : groupColor,
                                  decoration: allDone ? TextDecoration.lineThrough : null,
                                ),
                              ),
                              subtitle: Text(
                                'مجموع پارت‌ها: ${keys.length * 15} دقیقه (${mergedRanges.join(' ، ')})',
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
                                      const Text('بازه(های) زمانی این تسک:', textDirection: TextDirection.rtl, style: TextStyle(fontSize: 10, color: Colors.grey)),
                                      const SizedBox(height: 2),
                                      ...mergedRanges.map((r) => Text('• $r', textDirection: TextDirection.rtl, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600))),
                                      const SizedBox(height: 6),
                                      Align(
                                        alignment: Alignment.centerLeft,
                                        child: TextButton.icon(
                                          onPressed: () {
                                            setState(() {
                                              for (var k in keys) {
                                                _cells.remove(k);
                                              }
                                            });
                                          },
                                          icon: const Icon(Icons.delete, size: 14, color: Colors.red),
                                          label: const Text('حذف کل این گروه', style: TextStyle(color: Colors.red, fontSize: 10)),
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
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildClockCard({required String title, required bool isPm, required DateTime currentTime}) {
    int baseKey = isPm ? 48 : 0;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        boxShadow: const [
          BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, 1))
        ],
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
                  double maxR = (size / 2) * 0.58; // شعاع کوچک‌تر شده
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
                      cells: _cells,
                      baseKey: baseKey,
                      currentTime: currentTime,
                      selectedKeys: _selectedCellKeys,
                      currentCellIndex: _currentCellIndex,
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

class MiniDodecagonPainter extends CustomPainter {
  final Map<int, CellData> cells;
  final int baseKey;
  final DateTime currentTime;
  final Set<int> selectedKeys;
  final int currentCellIndex;

  MiniDodecagonPainter({
    required this.cells,
    required this.baseKey,
    required this.currentTime,
    required this.selectedKeys,
    required this.currentCellIndex,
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
    // اندازه کوچک‌تر (0.58) برای نمایش بازتر و شکیل‌تر اعداد
    final maxR = (math.min(size.width, size.height) / 2) * 0.58;
    final ringStep = maxR / 4;

    final linePaint = Paint()
      ..color = Colors.black45
      ..strokeWidth = 0.8
      ..style = PaintingStyle.stroke;

    final hatchPaint = Paint()
      ..color = Colors.black.withOpacity(0.08)
      ..strokeWidth = 1.0;

    // محاسبه پیشرفت تدریجی در پارتیشن ۱۵ دقیقه‌ایِ جاری بر حسب ثانیه
    bool isCurrentAm = currentTime.hour < 12;
    bool isClockAm = (baseKey == 0);
    double partitionProgress = 0.0;
    if (isCurrentAm == isClockAm) {
      int secondInQuarter = (currentTime.minute % 15) * 60 + currentTime.second;
      partitionProgress = secondInQuarter / 900.0; // نسبت ۰ تا ۱ از ۱۵ دقیقه
    }

    // 1. رسم و های‌لایت سلول‌ها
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
          path.lineTo(center.dx + rOuter * math.cos(aEnd), center.dy + rOuter * math.sin(aEnd));
          path.close();
        } else {
          path.moveTo(center.dx + rInner * math.cos(aStart), center.dy + rInner * math.sin(aStart));
          path.lineTo(center.dx + rOuter * math.cos(aStart), center.dy + rOuter * math.sin(aStart));
          path.lineTo(center.dx + rOuter * math.cos(aEnd), center.dy + rOuter * math.sin(aEnd));
          path.lineTo(center.dx + rInner * math.cos(aEnd), center.dy + rInner * math.sin(aEnd));
          path.close();
        }

        // رنگ تسک کاربر
        if (cells.containsKey(key)) {
          canvas.drawPath(
            path,
            Paint()
              ..color = cells[key]!.color
              ..style = PaintingStyle.fill,
          );
        }

        // های‌لایت تدریجی پارتیشن حاضر با گذشت هر ثانیه
        if (key == currentCellIndex && (isCurrentAm == isClockAm)) {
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
              ..color = Colors.redAccent.withOpacity(0.50)
              ..style = PaintingStyle.fill,
          );

          // کادر قرمز دور کل پارتیشن فعلی
          canvas.drawPath(
            path,
            Paint()
              ..color = Colors.redAccent
              ..strokeWidth = 1.6
              ..style = PaintingStyle.stroke,
          );
        }

        // هاشور کم‌رنگ برای زمان‌های گذشته
        if (key < currentCellIndex) {
          canvas.save();
          canvas.clipPath(path);
          Rect bounds = path.getBounds();
          for (double x = bounds.left - bounds.height; x < bounds.right + bounds.height; x += 5) {
            canvas.drawLine(Offset(x, bounds.top), Offset(x + bounds.height, bounds.bottom), hatchPaint);
          }
          canvas.restore();
        }

        // های‌لایت زرد برای حالت انتخاب چندتایی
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

    // 2. حلقه‌های متحدالمرکز دوازده‌ضلعی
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

    // 4. رسم اعداد روی رأس‌های دوازده‌ضلعی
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
