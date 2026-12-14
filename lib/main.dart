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
      title: 'Dodecagon Daily Planner',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        scaffoldBackgroundColor: Colors.white,
        useMaterial3: true,
      ),
      home: const PlannerScreen(),
    );
  }
}

class CellData {
  Color color;
  String note;
  CellData({required this.color, required this.note});
}

class PlannerScreen extends StatefulWidget {
  const PlannerScreen({super.key});

  @override
  State<PlannerScreen> createState() => _PlannerScreenState();
}

class _PlannerScreenState extends State<PlannerScreen> {
  // 48 cells: 12 hours x 4 quarters (15 mins each)
  final Map<int, CellData> _cells = {};

  final List<Color> _palette = const [
    Color(0xFFE53935), // Red
    Color(0xFFFB8C00), // Orange
    Color(0xFFFDD835), // Yellow
    Color(0xFF43A047), // Green
    Color(0xFF00ACC1), // Cyan
    Color(0xFF1E88E5), // Blue
    Color(0xFF8E24AA), // Purple
    Color(0xFFD81B60), // Pink
    Color(0xFF6D4C41), // Brown
    Color(0xFF546E7A), // Blue Grey
  ];

  void _onCellTapped(int hourIndex, int ringIndex) {
    int cellKey = hourIndex * 4 + ringIndex;
    CellData current = _cells[cellKey] ?? CellData(color: _palette[0], note: '');

    Color selectedColor = current.color;
    final textController = TextEditingController(text: current.note);

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: Colors.white,
              title: Text(
                'تنظیم بخش ${(hourIndex == 0 ? 12 : hourIndex)} - بازه ${ringIndex * 15} تا ${(ringIndex + 1) * 15} دقیقه',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                textDirection: TextDirection.rtl,
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('انتخاب رنگ:', style: TextStyle(fontSize: 14)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _palette.map((color) {
                        return GestureDetector(
                          onTap: () {
                            setDialogState(() => selectedColor = color);
                          },
                          child: Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: color,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: selectedColor == color ? Colors.black : Colors.transparent,
                                width: 3,
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: textController,
                      decoration: const InputDecoration(
                        labelText: 'یادداشت / برنامه‌ریزی',
                        border: OutlineInputBorder(),
                      ),
                      textDirection: TextDirection.rtl,
                      maxLines: 2,
                    ),
                  ],
                ),
              ),
              actions: [
                if (_cells.containsKey(cellKey))
                  TextButton(
                    onPressed: () {
                      setState(() => _cells.remove(cellKey));
                      Navigator.pop(ctx);
                    },
                    child: const Text('پاک کردن', style: TextStyle(color: Colors.red)),
                  ),
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('انصراف'),
                ),
                ElevatedButton(
                  onPressed: () {
                    setState(() {
                      _cells[cellKey] = CellData(
                        color: selectedColor,
                        note: textController.text.trim(),
                      );
                    });
                    Navigator.pop(ctx);
                  },
                  child: const Text('ثبت'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('برنامه‌ریزی روزانه دوازده‌ضلعی', style: TextStyle(fontSize: 18)),
        centerTitle: true,
        backgroundColor: Colors.white,
        elevation: 1,
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            double size = math.min(constraints.maxWidth, constraints.maxHeight);
            return Center(
              child: GestureDetector(
                onTapUp: (details) {
                  Offset local = details.localPosition;
                  Offset center = Offset(size / 2, size / 2);
                  Offset d = local - center;
                  double r = d.distance;
                  double maxR = (size / 2) * 0.78;
                  if (r > maxR) return;

                  double angle = math.atan2(d.dy, d.dx);
                  // Top is -PI/2
                  double normAngle = (angle + math.pi / 2) % (2 * math.pi);
                  if (normAngle < 0) normAngle += 2 * math.pi;

                  int hour = (normAngle / (2 * math.pi / 12)).floor();
                  int ring = (r / (maxR / 4)).floor();
                  if (ring > 3) ring = 3;

                  _onCellTapped(hour, ring);
                },
                child: SizedBox(
                  width: size,
                  height: size,
                  child: CustomPaint(
                    painter: DodecagonPainter(cells: _cells),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class DodecagonPainter extends CustomPainter {
  final Map<int, CellData> cells;
  DodecagonPainter({required this.cells});

  final List<String> romanNumerals = const [
    'XII', 'I', 'II', 'III', 'IV', 'V',
    'VI', 'VII', 'VIII', 'IX', 'X', 'XI'
  ];

  final List<Color> romanColors = const [
    Color(0xFFD32F2F), Color(0xFFF57C00), Color(0xFFFBC02D),
    Color(0xFF388E3C), Color(0xFF0097A7), Color(0xFF1976D2),
    Color(0xFF7B1FA2), Color(0xFFC2185B), Color(0xFF5D4037),
    Color(0xFF455A64), Color(0xFF00796B), Color(0xFFE64A19)
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxR = (math.min(size.width, size.height) / 2) * 0.78;
    final ringStep = maxR / 4;

    final linePaint = Paint()
      ..color = Colors.black
      ..strokeWidth = 1.3
      ..style = PaintingStyle.stroke;

    // 1. Draw colored cells
    cells.forEach((key, cellData) {
      int hour = key ~/ 4;
      int ring = key % 4;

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

      final fillPaint = Paint()
        ..color = cellData.color
        ..style = PaintingStyle.fill;
      canvas.drawPath(path, fillPaint);
    });

    // 2. Draw 4 Concentric Dodecagons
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

    // 3. Draw Radial Lines
    for (int i = 0; i < 12; i++) {
      double a = -math.pi / 2 + i * (2 * math.pi / 12);
      double x = center.dx + maxR * math.cos(a);
      double y = center.dy + maxR * math.sin(a);
      canvas.drawLine(center, Offset(x, y), linePaint);
    }

    // 4. Draw Roman Numerals outside
    final textPainter = TextPainter(textDirection: TextDirection.ltr);
    for (int i = 0; i < 12; i++) {
      double a = -math.pi / 2 + i * (2 * math.pi / 12) + (math.pi / 12);
      double numR = maxR + 24;
      double x = center.dx + numR * math.cos(a);
      double y = center.dy + numR * math.sin(a);

      textPainter.text = TextSpan(
        text: romanNumerals[i],
        style: TextStyle(
          color: romanColors[i],
          fontSize: 13,
          fontWeight: FontWeight.bold,
        ),
      );
      textPainter.layout();
      textPainter.paint(
        canvas,
        Offset(x - textPainter.width / 2, y - textPainter.height / 2),
      );
    }

    // 5. Draw Pointer Lines and Callout Notes
    cells.forEach((key, cellData) {
      if (cellData.note.isEmpty) return;

      int hour = key ~/ 4;
      int ring = key % 4;
      double rMid = (ring + 0.5) * ringStep;
      double aMid = -math.pi / 2 + hour * (2 * math.pi / 12) + (math.pi / 12);

      Offset cellPoint = Offset(
        center.dx + rMid * math.cos(aMid),
        center.dy + rMid * math.sin(aMid),
      );

      double outerR = maxR + 50 + (ring * 12);
      Offset outerPoint = Offset(
        center.dx + outerR * math.cos(aMid),
        center.dy + outerR * math.sin(aMid),
      );

      final pointerPaint = Paint()
        ..color = cellData.color
        ..strokeWidth = 1.5
        ..style = PaintingStyle.stroke;

      canvas.drawLine(cellPoint, outerPoint, pointerPaint);
      canvas.drawCircle(cellPoint, 2.5, Paint()..color = cellData.color);

      // Note text badge
      final notePainter = TextPainter(
        text: TextSpan(
          text: cellData.note,
          style: const TextStyle(
            color: Colors.black87,
            fontSize: 10,
            fontWeight: FontWeight.w600,
          ),
        ),
        textDirection: TextDirection.rtl,
      );
      notePainter.layout(maxWidth: 90);

      double tx = outerPoint.dx > center.dx ? outerPoint.dx + 4 : outerPoint.dx - notePainter.width - 4;
      double ty = outerPoint.dy - notePainter.height / 2;

      RRect rrect = RRect.fromRectAndRadius(
        Rect.fromLTWH(tx - 3, ty - 2, notePainter.width + 6, notePainter.height + 4),
        const Radius.circular(4),
      );
      canvas.drawRRect(rrect, Paint()..color = cellData.color.withOpacity(0.15));
      canvas.drawRRect(rrect, Paint()..color = cellData.color..style = PaintingStyle.stroke..strokeWidth = 0.8);
      notePainter.paint(canvas, Offset(tx, ty));
    });
  }

  @override
  bool shouldRepaint(covariant DodecagonPainter oldDelegate) => true;
}
