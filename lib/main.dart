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
        scaffoldBackgroundColor: const Color(0xFFF7F9FC),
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
  // کلیدها: 0 تا 47 برای AM و 48 تا 95 برای PM
  final Map<int, CellData> _cells = {};

  final List<Color> _palette = const [
    Color(0xFFE53935), Color(0xFFFB8C00), Color(0xFFFDD835),
    Color(0xFF43A047), Color(0xFF00ACC1), Color(0xFF1E88E5),
    Color(0xFF8E24AA), Color(0xFFD81B60), Color(0xFF6D4C41),
    Color(0xFF546E7A),
  ];

  int? _selectedCellKey;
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

  // محاسبه کلید سلول زمان جاری برای های‌لایت زنده
  int get _currentActiveKey {
    int hour24 = _now.hour;
    bool isPm = hour24 >= 12;
    int hour12 = hour24 % 12; // 0 تا 11
    int ring = _now.minute ~/ 15; // 0 تا 3
    int base = isPm ? 48 : 0;
    return base + (hour12 * 4 + ring);
  }

  void _selectCell(int key) {
    setState(() {
      _selectedCellKey = key;
      if (_cells.containsKey(key)) {
        _noteController.text = _cells[key]!.note;
        _selectedColor = _cells[key]!.color;
      } else {
        _noteController.text = '';
        _selectedColor = _palette[5];
      }
    });
  }

  void _saveCurrentCell() {
    if (_selectedCellKey == null) return;
    setState(() {
      if (_noteController.text.trim().isEmpty) {
        _cells.remove(_selectedCellKey);
      } else {
        _cells[_selectedCellKey!] = CellData(
          color: _selectedColor,
          note: _noteController.text.trim(),
          isDone: _cells[_selectedCellKey]?.isDone ?? false,
        );
      }
    });
    FocusScope.of(context).unfocus();
  }

  String _getKeyTitle(int key) {
    bool isPm = key >= 48;
    int subKey = isPm ? key - 48 : key;
    int hour = subKey ~/ 4;
    int ring = subKey % 4;
    int displayHour = (hour == 0) ? 12 : hour;
    String period = isPm ? 'عصر (PM)' : 'صبح (AM)';
    return 'ساعت $displayHour $period (دقیقه ${ring * 15} تا ${(ring + 1) * 15})';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'ساعت جاری: ${_now.hour.toString().padLeft(2, '0')}:${_now.minute.toString().padLeft(2, '0')}:${_now.second.toString().padLeft(2, '0')}',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        backgroundColor: Colors.white,
        elevation: 1,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            children: [
              const SizedBox(height: 10),
              // دو دوازده‌ضلعی کنار هم
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8.0),
                child: Row(
                  children: [
                    Expanded(
                      child: _buildClockCard(
                        title: 'صبح (AM)',
                        isPm: false,
                        activeKey: _currentActiveKey,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _buildClockCard(
                        title: 'عصر (PM)',
                        isPm: true,
                        activeKey: _currentActiveKey,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 10),

              // پنل ویرایش سریع در همان صفحه
              if (_selectedCellKey != null) ...[
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 12),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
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
                            onPressed: () => setState(() => _selectedCellKey = null),
                          ),
                          Expanded(
                            child: Text(
                              _getKeyTitle(_selectedCellKey!),
                              textAlign: TextAlign.right,
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      // پالت رنگ
                      Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 8,
                        children: _palette.map((c) {
                          return GestureDetector(
                            onTap: () => setState(() => _selectedColor = c),
                            child: Container(
                              width: 26,
                              height: 26,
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
                      const SizedBox(height: 10),
                      TextField(
                        controller: _noteController,
                        textDirection: TextDirection.rtl,
                        decoration: const InputDecoration(
                          hintText: 'توضیحات کار این بازه...',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          if (_cells.containsKey(_selectedCellKey))
                            TextButton.icon(
                              onPressed: () {
                                setState(() {
                                  _cells.remove(_selectedCellKey);
                                  _selectedCellKey = null;
                                });
                              },
                              icon: const Icon(Icons.delete, color: Colors.red, size: 18),
                              label: const Text('حذف', style: TextStyle(color: Colors.red)),
                            ),
                          const Spacer(),
                          ElevatedButton(
                            onPressed: _saveCurrentCell,
                            child: const Text('ثبت و ذخیره'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 12),

              // بخش چک‌لیست برنامه‌ها
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 12),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: const [
                    BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, 1))
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'چک‌لیست کارهای روزانه',
                      textDirection: TextDirection.rtl,
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                    ),
                    const Divider(),
                    if (_cells.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(16.0),
                        child: Text(
                          'روی هر خانه از ساعت لمس کنید تا برنامه بنویسید.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.grey, fontSize: 13),
                        ),
                      )
                    else
                      ..._cells.entries.map((entry) {
                        int key = entry.key;
                        CellData cell = entry.value;
                        bool isSelected = _selectedCellKey == key;

                        return Container(
                          margin: const EdgeInsets.symmetric(vertical: 4),
                          decoration: BoxDecoration(
                            color: isSelected ? Colors.amber.shade50 : Colors.grey.shade50,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: isSelected ? Colors.orange : Colors.grey.shade300,
                              width: isSelected ? 1.5 : 0.8,
                            ),
                          ),
                          child: ListTile(
                            dense: true,
                            onTap: () => _selectCell(key),
                            leading: Checkbox(
                              value: cell.isDone,
                              onChanged: (val) {
                                setState(() {
                                  cell.isDone = val ?? false;
                                });
                              },
                            ),
                            title: Text(
                              cell.note,
                              textDirection: TextDirection.rtl,
                              style: TextStyle(
                                fontSize: 13,
                                decoration: cell.isDone ? TextDecoration.lineThrough : null,
                                color: cell.isDone ? Colors.grey : Colors.black87,
                                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                              ),
                            ),
                            subtitle: Text(
                              _getKeyTitle(key),
                              textDirection: TextDirection.rtl,
                              style: const TextStyle(fontSize: 10, color: Colors.black54),
                            ),
                            trailing: Container(
                              width: 14,
                              height: 14,
                              decoration: BoxDecoration(
                                color: cell.color,
                                shape: BoxShape.circle,
                              ),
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

  Widget _buildClockCard({required String title, required bool isPm, required int activeKey}) {
    int baseKey = isPm ? 48 : 0;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [
          BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, 2))
        ],
      ),
      child: Column(
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: isPm ? Colors.deepPurple : Colors.blueGrey,
            ),
          ),
          const SizedBox(height: 6),
          LayoutBuilder(
            builder: (ctx, constraints) {
              double size = constraints.maxWidth;
              return GestureDetector(
                onTapUp: (details) {
                  Offset local = details.localPosition;
                  Offset center = Offset(size / 2, size / 2);
                  Offset d = local - center;
                  double r = d.distance;
                  double maxR = (size / 2) * 0.80;
                  if (r > maxR) return;

                  double angle = math.atan2(d.dy, d.dx);
                  double normAngle = (angle + math.pi / 2) % (2 * math.pi);
                  if (normAngle < 0) normAngle += 2 * math.pi;

                  int hour = (normAngle / (2 * math.pi / 12)).floor();
                  int ring = (r / (maxR / 4)).floor();
                  if (ring > 3) ring = 3;

                  int cellKey = baseKey + (hour * 4 + ring);
                  _selectCell(cellKey);
                },
                child: SizedBox(
                  width: size,
                  height: size,
                  child: CustomPaint(
                    painter: MiniDodecagonPainter(
                      cells: _cells,
                      baseKey: baseKey,
                      activeKey: activeKey,
                      selectedKey: _selectedCellKey,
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
  final int activeKey;
  final int? selectedKey;

  MiniDodecagonPainter({
    required this.cells,
    required this.baseKey,
    required this.activeKey,
    required this.selectedKey,
  });

  final List<String> romanNumerals = const [
    'XII', 'I', 'II', 'III', 'IV', 'V',
    'VI', 'VII', 'VIII', 'IX', 'X', 'XI'
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxR = (math.min(size.width, size.height) / 2) * 0.80;
    final ringStep = maxR / 4;

    final linePaint = Paint()
      ..color = Colors.black45
      ..strokeWidth = 0.9
      ..style = PaintingStyle.stroke;

    // 1. رنگ‌آمیزی سلول‌ها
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

        // پر کردن با رنگ تسک در صورت وجود
        if (cells.containsKey(key)) {
          canvas.drawPath(
            path,
            Paint()
              ..color = cells[key]!.color
              ..style = PaintingStyle.fill,
          );
        }

        // های‌لایت سلول انتخاب‌شده
        if (selectedKey == key) {
          canvas.drawPath(
            path,
            Paint()
              ..color = Colors.amber.withOpacity(0.65)
              ..style = PaintingStyle.fill,
          );
          canvas.drawPath(
            path,
            Paint()
              ..color = Colors.black
              ..strokeWidth = 2
              ..style = PaintingStyle.stroke,
          );
        }

        // های‌لایت زنده ساعت جاری سیستم
        if (activeKey == key) {
          canvas.drawPath(
            path,
            Paint()
              ..color = Colors.redAccent.withOpacity(0.55)
              ..style = PaintingStyle.fill,
          );
          canvas.drawPath(
            path,
            Paint()
              ..color = Colors.red
              ..strokeWidth = 2.5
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

    // 4. اعداد رومی ساعت
    final textPainter = TextPainter(textDirection: TextDirection.ltr);
    for (int i = 0; i < 12; i++) {
      double a = -math.pi / 2 + i * (2 * math.pi / 12) + (math.pi / 12);
      double numR = maxR + 10;
      double x = center.dx + numR * math.cos(a);
      double y = center.dy + numR * math.sin(a);

      textPainter.text = TextSpan(
        text: romanNumerals[i],
        style: const TextStyle(
          color: Colors.black87,
          fontSize: 9,
          fontWeight: FontWeight.bold,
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
