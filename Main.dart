import 'dart:math';
import 'package:flutter/material.dart';

void main() {
  runApp(const DodecagonPlannerApp());
}

class DodecagonPlannerApp extends StatelessWidget {
  const DodecagonPlannerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Daily Planner',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        fontFamily: 'Roboto',
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
      ),
      home: const PlannerScreen(),
    );
  }
}

// مدل داده برای هر خانه ۱۵ دقیقه‌ای
class CellData {
  Color? color;
  String note;

  CellData({this.color, this.note = ''});
}

class PlannerScreen extends StatefulWidget {
  const PlannerScreen({super.key});

  @override
  State<PlannerScreen> createState() => _PlannerScreenState();
}

class _PlannerScreenState extends State<PlannerScreen> {
  // ماتریس ۱۲ در ۴: [ساعت (۰ تا ۱۱)][لایه شعاعی (۰ تا ۳)]
  late List<List<CellData>> grid;

  // پالت رنگ‌های پیش‌فرض
  final List<Color> palette = [
    Colors.redAccent,
    Colors.orange,
    Colors.amber,
    Colors.green,
    Colors.teal,
    Colors.lightBlue,
    Colors.indigo,
    Colors.purpleAccent,
    Colors.pinkAccent,
    Colors.blueGrey,
  ];

  @override
  void initState() {
    super.initState();
    _resetGrid();
  }

  void _resetGrid() {
    grid = List.generate(
      12,
      (_) => List.generate(4, (_) => CellData()),
    );
  }

  // محاسبه لمس و تبدیل نقطه (x, y) به [ساعت][بازه ۱۵ دقیقه]
  void _handleTap(TapUpDetails details, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final dx = details.localPosition.dx - center.dx;
    final dy = details.localPosition.dy - center.dy;

    final distance = sqrt(dx * dx + dy * dy);
    final maxRadius = min(size.width, size.height) * 0.32;

    if (distance > maxRadius || distance <= 0) return;

    // پیدا کردن لایه (۰ تا ۳)
    final ringIndex = (distance / (maxRadius / 4)).floor().clamp(0, 3);

    // محاسبه زاویه با مبدأ ساعت ۱۲ (بالا)
    var angle = atan2(dy, dx) + (pi / 2);
    if (angle < 0) angle += 2 * pi;

    final sectorIndex = (angle / (2 * pi / 12)).floor() % 12;

    _showEditDialog(sectorIndex, ringIndex);
  }

  // دیالوگ ویرایش رنگ و یادداشت
  void _showEditDialog(int sector, int ring) {
    final cell = grid[sector][ring];
    final textController = TextEditingController(text: cell.note);
    Color selectedColor = cell.color ?? palette[0];

    final hourLabel = sector == 0 ? 12 : sector;
    final minuteLabel = '${ring * 15} تا ${(ring + 1) * 15} دقیقه';

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text('ساعت $hourLabel:00 ($minuteLabel)', textAlign: TextAlign.right),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text('انتخاب رنگ:', textAlign: TextAlign.right),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      alignment: WrapAlignment.center,
                      children: palette.map((color) {
                        return GestureDetector(
                          onTap: () => setDialogState(() => selectedColor = color),
                          child: CircleAvatar(
                            backgroundColor: color,
                            radius: 16,
                            child: selectedColor == color
                                ? const Icon(Icons.check, color: Colors.white, size: 18)
                                : null,
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: textController,
                      textAlign: TextAlign.right,
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                        labelText: 'توضیحات و عنوان کار',
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    setState(() {
                      cell.color = null;
                      cell.note = '';
                    });
                    Navigator.pop(ctx);
                  },
                  child: const Text('حذف رنگ', style: TextStyle(color: Colors.red)),
                ),
                ElevatedButton(
                  onPressed: () {
                    setState(() {
                      cell.color = selectedColor;
                      cell.note = textController.text.trim();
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
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('برنامه‌ریزی روزانه ۱۲ ضلعی'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => setState(_resetGrid),
            tooltip: 'پاک‌سازی همه',
          )
        ],
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final size = Size(constraints.maxWidth, constraints.maxHeight);
          return GestureDetector(
            onTapUp: (details) => _handleTap(details, size),
            child: CustomPaint(
              size: size,
              painter: DodecagonPainter(grid: grid),
            ),
          );
        },
      ),
    );
  }
}

// کلاس رندرر گرافیکی
class DodecagonPainter extends CustomPainter {
  final List<List<CellData>> grid;

  DodecagonPainter({required this.grid});

  static const List<String> romanNumerals = [
    'XII', 'I', 'II', 'III', 'IV', 'V', 'VI', 'VII', 'VIII', 'IX', 'X', 'XI'
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxRadius = min(size.width, size.height) * 0.32;
    final rStep = maxRadius / 4;
    const double stepAngle = (2 * pi) / 12;

    // ۱. رنگ‌آمیزی خانه‌های فعال
    for (int h = 0; h < 12; h++) {
      for (int r = 0; r < 4; r++) {
        final cell = grid[h][r];
        if (cell.color != null) {
          final fillPaint = Paint()
            ..color = cell.color!.withOpacity(0.85)
            ..style = PaintingStyle.fill;

          final rInner = r * rStep;
          final rOuter = (r + 1) * rStep;

          final a1 = -pi / 2 + (h * stepAngle);
          final a2 = -pi / 2 + ((h + 1) * stepAngle);

          final path = Path()
            ..moveTo(center.dx + rInner * cos(a1), center.dy + rInner * sin(a1))
            ..lineTo(center.dx + rOuter * cos(a1), center.dy + rOuter * sin(a1))
            ..lineTo(center.dx + rOuter * cos(a2), center.dy + rOuter * sin(a2))
            ..lineTo(center.dx + rInner * cos(a2), center.dy + rInner * sin(a2))
            ..close();

          canvas.drawPath(path, fillPaint);
        }
      }
    }

    // ۲. رسم خطوط دوازده‌ضلعی و شبکه‌بندی مشکی
    final linePaint = Paint()
      ..color = Colors.black
      ..strokeWidth = 1.3
      ..style = PaintingStyle.stroke;

    // رسم ۴ حلقه دوازده‌ضلعی
    for (int ring = 1; ring <= 4; ring++) {
      final r = ring * rStep;
      final path = Path();
      for (int i = 0; i < 12; i++) {
        final a = -pi / 2 + (i * stepAngle);
        final x = center.dx + r * cos(a);
        final y = center.dy + r * sin(a);
        if (i == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      path.close();
      canvas.drawPath(path, linePaint);
    }

    // خطوط شعاعی از مرکز به رأس‌ها
    for (int i = 0; i < 12; i++) {
      final a = -pi / 2 + (i * stepAngle);
      final x = center.dx + maxRadius * cos(a);
      final y = center.dy + maxRadius * sin(a);
      canvas.drawLine(center, Offset(x, y), linePaint);
    }

    // ۳. رسم اعداد رومی
    final numRadius = maxRadius + 24;
    for (int i = 0; i < 12; i++) {
      final a = -pi / 2 + (i * stepAngle);
      final x = center.dx + numRadius * cos(a);
      final y = center.dy + numRadius * sin(a);

      final textPainter = TextPainter(
        text: TextSpan(
          text: romanNumerals[i],
          style: const TextStyle(
            color: Colors.black87,
            fontWeight: FontWeight.bold,
            fontSize: 13,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      textPainter.paint(
        canvas,
        Offset(x - textPainter.width / 2, y - textPainter.height / 2),
      );
    }

    // ۴. رسم خطوط راهنما (Pointer) و کادرهای یادداشت بیرون شکل
    for (int h = 0; h < 12; h++) {
      for (int r = 0; r < 4; r++) {
        final cell = grid[h][r];
        if (cell.color != null && cell.note.isNotEmpty) {
          final midAngle = -pi / 2 + (h + 0.5) * stepAngle;
          final cellMidR = (r + 0.5) * rStep;

          // نقطه مرکز داخل خانه رنگ‌شده
          final pStart = Offset(
            center.dx + cellMidR * cos(midAngle),
            center.dy + cellMidR * sin(midAngle),
          );

          // نقطه انتهای خط در بیرون دوازده‌ضلعی
          final outerDistance = maxRadius + 55 + (r * 18);
          final pEnd = Offset(
            center.dx + outerDistance * cos(midAngle),
            center.dy + outerDistance * sin(midAngle),
          );

          // رسم خط راهنما با رنگ خود خانه
          final pointerPaint = Paint()
            ..color = cell.color!
            ..strokeWidth = 2.0
            ..style = PaintingStyle.stroke;

          canvas.drawLine(pStart, pEnd, pointerPaint);
          canvas.drawCircle(pStart, 3, Paint()..color = cell.color!);

          // رسم کادر یادداشت متصل به انتهای خط
          _drawNoteBadge(canvas, pEnd, cell.note, cell.color!);
        }
      }
    }
  }

  // متد کمکی برای رسم کادر برچسب یادداشت
  void _drawNoteBadge(Canvas canvas, Offset pos, String text, Color color) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 10,
          fontWeight: FontWeight.w600,
        ),
      ),
      textDirection: TextDirection.rtl,
      maxLines: 1,
      ellipsis: '...',
    )..layout(maxWidth: 100);

    const padH = 6.0;
    const padV = 3.0;
    final rect = Rect.fromCenter(
      center: pos,
      width: tp.width + (padH * 2),
      height: tp.height + (padV * 2),
    );

    final bgPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    canvas.drawRRect(RRect.fromRectAndRadius(rect, const Radius.circular(5)), bgPaint);
    tp.paint(canvas, Offset(rect.left + padH, rect.top + padV));
  }

  @override
  bool shouldRepaint(covariant DodecagonPainter oldDelegate) => true;
}
