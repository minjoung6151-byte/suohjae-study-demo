import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../domain/models.dart';
import '../domain/views.dart';
import 'theme.dart';

const roomPhoto = 'assets/scenes/study-room.jpg';
const classroomPhoto = 'assets/scenes/classroom.jpg';
const studyCafePhoto = 'assets/scenes/suohjae-study-hall.jpg';
const studyDeskPhoto = 'assets/scenes/suohjae-study-desk.jpg';

/// Puts earned books on the shelves in the study-room photograph.
class PhotoBooksPainter extends CustomPainter {
  const PhotoBooksPainter(this.books);

  final int books;

  @override
  void paint(Canvas canvas, Size size) {
    const shelfEdges = [0.167, 0.291, 0.413, 0.532, 0.644, 0.748];
    const colors = [
      Color(0xFF243E35), Color(0xFF435869), Color(0xFF813F2E),
      Color(0xFF68506D), Color(0xFF9D783F),
    ];
    const booksPerShelf = 10;
    for (var i = 0; i < math.min(books, shelfEdges.length * booksPerShelf); i++) {
      final x = size.width * (0.677 + (i % booksPerShelf) * 0.025);
      final bottom = size.height * shelfEdges[i ~/ booksPerShelf];
      final height = size.height * (0.067 + (i % 3) * 0.008);
      final spine = Rect.fromLTWH(x, bottom - height, size.width * 0.022, height);
      final color = colors[i % colors.length];
      canvas.drawRRect(
        RRect.fromRectAndRadius(spine, Radius.circular(size.width * 0.002)),
        Paint()..shader = LinearGradient(colors: [
          Colors.black38, color, color, Colors.black54,
        ], stops: const [0, 0.16, 0.84, 1]).createShader(spine),
      );
      canvas.drawLine(
        Offset(spine.left + spine.width * 0.2, spine.top + height * 0.19),
        Offset(spine.right - spine.width * 0.2, spine.top + height * 0.19),
        Paint()..color = const Color(0x99E8D5AB)..strokeWidth = height * 0.022,
      );
    }
  }

  @override
  bool shouldRepaint(PhotoBooksPainter oldDelegate) => books != oldDelegate.books;
}

/// 집 지도에 쓰는 방 종류.
enum PlaceKind { myRoom, studyCafe, classroom, entrance }

void _planks(Canvas canvas, Size size, Color base, {double top = 0}) {
  canvas.drawRect(Rect.fromLTWH(0, top, size.width, size.height - top), Paint()..color = base);
  final line = Paint()
    ..color = Colors.black.withValues(alpha: 0.05)
    ..strokeWidth = 1;
  for (var y = top + 14.0; y < size.height; y += 14) {
    canvas.drawLine(Offset(0, y), Offset(size.width, y), line);
  }
}

/// 집 지붕.
class RoofPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final roof = Path()
      ..moveTo(w * 0.02, h)
      ..lineTo(w * 0.5, 0)
      ..lineTo(w * 0.98, h)
      ..close();
    canvas.drawPath(roof, Paint()..color = const Color(0xFF7A5238));
    final inner = Path()
      ..moveTo(w * 0.08, h)
      ..lineTo(w * 0.5, h * 0.16)
      ..lineTo(w * 0.92, h)
      ..close();
    canvas.drawPath(inner, Paint()..color = const Color(0xFF946649));
    // 굴뚝
    canvas.drawRect(Rect.fromLTWH(w * 0.74, h * 0.18, w * 0.05, h * 0.42), Paint()..color = const Color(0xFF6A4630));
    // 현판
    final plate = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(w * 0.5, h * 0.66), width: math.min(220, w * 0.5), height: h * 0.36),
      const Radius.circular(8),
    );
    canvas.drawRRect(plate, Paint()..color = SColors.cream);
    final tp = TextPainter(
      text: const TextSpan(
        text: '守吾齋 · 수오재',
        style: TextStyle(color: Color(0xFF5A3A26), fontWeight: FontWeight.w700, fontSize: 15, letterSpacing: 1),
      ),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: plate.width);
    tp.paint(canvas, Offset(plate.center.dx - tp.width / 2, plate.center.dy - tp.height / 2));
  }

  @override
  bool shouldRepaint(RoofPainter oldDelegate) => false;
}

/// 집 지도 안의 작은 방 그림.
class RoomMiniPainter extends CustomPainter {
  RoomMiniPainter(this.kind, this.floor, this.accent);

  final PlaceKind kind;
  final Color floor;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    _planks(canvas, size, floor);
    // 위쪽 벽 띠
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h * 0.16), Paint()..color = Colors.white.withValues(alpha: 0.55));
    final desk = Paint()..color = SColors.woodDark.withValues(alpha: 0.85);
    final chair = Paint()..color = accent.withValues(alpha: 0.55);
    switch (kind) {
      case PlaceKind.myRoom:
        // 침대, 책상, 화분
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.08, h * 0.5, w * 0.34, h * 0.36), const Radius.circular(6)), Paint()..color = const Color(0xFFF7F2EA));
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.08, h * 0.5, w * 0.34, h * 0.1), const Radius.circular(6)), Paint()..color = SColors.sage);
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.55, h * 0.3, w * 0.34, h * 0.14), const Radius.circular(4)), desk);
        canvas.drawCircle(Offset(w * 0.72, h * 0.55), w * 0.05, chair);
        canvas.drawCircle(Offset(w * 0.9, h * 0.82), w * 0.06, Paint()..color = const Color(0xFF5E8F5E));
      case PlaceKind.studyCafe:
        for (var r = 0; r < 2; r++) {
          canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.1, h * (0.32 + r * 0.3), w * 0.8, h * 0.1), const Radius.circular(4)), desk);
          for (var c = 0; c < 5; c++) {
            canvas.drawCircle(Offset(w * (0.18 + c * 0.16), h * (0.5 + r * 0.3)), w * 0.035, chair);
          }
        }
      case PlaceKind.classroom:
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.3, h * 0.04, w * 0.4, h * 0.09), const Radius.circular(3)), Paint()..color = const Color(0xFF35523C));
        for (var r = 0; r < 2; r++) {
          for (var c = 0; c < 3; c++) {
            canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(w * (0.14 + c * 0.27), h * (0.3 + r * 0.3), w * 0.18, h * 0.09), const Radius.circular(3)), desk);
            canvas.drawCircle(Offset(w * (0.23 + c * 0.27), h * (0.47 + r * 0.3)), w * 0.03, chair);
          }
        }
      case PlaceKind.entrance:
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.32, h * 0.62, w * 0.36, h * 0.2), const Radius.circular(6)), Paint()..color = const Color(0xFFB98D5E).withValues(alpha: 0.5));
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.4, h * 0.16, w * 0.2, h * 0.4), const Radius.circular(4)), Paint()..color = const Color(0xFF8A5E3C));
        canvas.drawCircle(Offset(w * 0.56, h * 0.37), w * 0.015, Paint()..color = const Color(0xFFE8C46A));
    }
  }

  @override
  bool shouldRepaint(RoomMiniPainter old) =>
      old.kind != kind || old.floor != floor || old.accent != accent;
}

/// 교실 배경: 벽, 창문, 바닥, 문.
class ClassroomBackgroundPainter extends CustomPainter {
  ClassroomBackgroundPainter(this.space);

  final Space space;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final wallH = h * 0.24;
    canvas.drawRect(Rect.fromLTWH(0, 0, w, wallH), Paint()..color = spaceColor(space));
    _planks(canvas, size, SColors.wood, top: wallH);
    canvas.drawRect(Rect.fromLTWH(0, wallH - 4, w, 6), Paint()..color = SColors.woodDark.withValues(alpha: 0.6));

    // 창문(오른쪽 위)
    final win = Rect.fromLTWH(w * 0.8, wallH * 0.16, w * 0.14, wallH * 0.62);
    canvas.drawRRect(RRect.fromRectAndRadius(win, const Radius.circular(4)), Paint()..color = const Color(0xFFCFE6F2));
    final frame = Paint()
      ..color = Colors.white
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke;
    canvas.drawRRect(RRect.fromRectAndRadius(win, const Radius.circular(4)), frame);
    canvas.drawLine(win.topCenter, win.bottomCenter, frame);
    // 화분(왼쪽 위)
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.06, wallH * 0.55, w * 0.04, wallH * 0.35), const Radius.circular(3)), Paint()..color = const Color(0xFFB98D5E));
    canvas.drawCircle(Offset(w * 0.08, wallH * 0.45), w * 0.035, Paint()..color = const Color(0xFF5E8F5E));

    // 문(왼쪽 아래)
    final door = Rect.fromLTWH(0, h * 0.86, w * 0.09, h * 0.14);
    canvas.drawRect(door, Paint()..color = const Color(0xFF8A5E3C).withValues(alpha: 0.35));
  }

  @override
  bool shouldRepaint(ClassroomBackgroundPainter old) => old.space != space;
}

/// 나의 방. 확인된 성장 이벤트만 방을 바꾼다(D-012).
class MyRoomPainter extends CustomPainter {
  MyRoomPainter(this.room, this.wallpaper);

  final RoomView room;
  final Color wallpaper;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final wallH = h * 0.62;
    canvas.drawRect(Rect.fromLTWH(0, 0, w, wallH), Paint()..color = wallpaper);
    _planks(canvas, size, SColors.wood, top: wallH);
    canvas.drawRect(Rect.fromLTWH(0, wallH - 5, w, 7), Paint()..color = Colors.white.withValues(alpha: 0.8));

    // 창문과 햇살
    final win = Rect.fromLTWH(w * 0.05, h * 0.1, w * 0.2, h * 0.36);
    canvas.drawRRect(RRect.fromRectAndRadius(win, const Radius.circular(6)), Paint()..color = const Color(0xFFD5EAF3));
    final frame = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4;
    canvas.drawRRect(RRect.fromRectAndRadius(win, const Radius.circular(6)), frame);
    canvas.drawLine(win.topCenter, win.bottomCenter, frame);
    canvas.drawLine(win.centerLeft, win.centerRight, frame);
    final sun = Path()
      ..moveTo(win.left, win.bottom)
      ..lineTo(win.right, win.bottom)
      ..lineTo(win.right + w * 0.16, h * 0.98)
      ..lineTo(win.left + w * 0.06, h * 0.98)
      ..close();
    canvas.drawPath(sun, Paint()..color = const Color(0x22FFF4C2));

    // 러그
    canvas.drawOval(Rect.fromCenter(center: Offset(w * 0.5, h * 0.86), width: w * 0.46, height: h * 0.12), Paint()..color = const Color(0xFFE3D6EA).withValues(alpha: 0.8));

    // 과목 액자: 확인된 결과물이 있는 과목
    final frames = room.subjectFrames.toList()..sort((a, b) => a.index.compareTo(b.index));
    for (var i = 0; i < frames.length; i++) {
      final f = Rect.fromLTWH(w * (0.32 + i * 0.075), h * 0.1, w * 0.06, h * 0.12);
      canvas.drawRect(f, Paint()..color = Colors.white);
      canvas.drawRect(f.deflate(3), Paint()..color = spaceColor(frames[i]));
      final tp = TextPainter(
        text: TextSpan(text: frames[i].short.substring(0, 1), style: TextStyle(fontSize: f.height * 0.4, color: spaceAccent(frames[i]), fontWeight: FontWeight.w700)),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(f.center.dx - tp.width / 2, f.center.dy - tp.height / 2));
    }

    // 책장(오른쪽): 확인된 결과물 수만큼 책
    final shelf = Rect.fromLTWH(w * 0.76, h * 0.14, w * 0.2, h * 0.6);
    canvas.drawRect(shelf, Paint()..color = const Color(0xFFC9A57A));
    final board = Paint()..color = const Color(0xFFA8845A);
    for (var i = 1; i < 4; i++) {
      canvas.drawRect(Rect.fromLTWH(shelf.left, shelf.top + shelf.height * i / 4 - 2, shelf.width, 4), board);
    }
    const bookColors = [Color(0xFF2F5D3A), Color(0xFF3F6E99), Color(0xFFB2643A), Color(0xFF6E5A9E), Color(0xFFD9A441)];
    final bw = shelf.width / 6;
    for (var i = 0; i < room.books; i++) {
      final row = i ~/ 5;
      final col = i % 5;
      if (row > 2) break;
      final top = shelf.top + shelf.height * row / 4 + shelf.height * 0.06;
      canvas.drawRect(
        Rect.fromLTWH(shelf.left + bw * 0.5 + col * bw, top, bw * 0.8, shelf.height / 4 - shelf.height * 0.08),
        Paint()..color = bookColors[i % bookColors.length],
      );
    }

    // 책상과 스탠드
    final desk = Rect.fromLTWH(w * 0.34, h * 0.5, w * 0.34, h * 0.06);
    canvas.drawRRect(RRect.fromRectAndRadius(desk, const Radius.circular(4)), Paint()..color = const Color(0xFFD8B98F));
    canvas.drawRect(Rect.fromLTWH(desk.left + 6, desk.bottom, 6, h * 0.2), Paint()..color = const Color(0xFFB99467));
    canvas.drawRect(Rect.fromLTWH(desk.right - 12, desk.bottom, 6, h * 0.2), Paint()..color = const Color(0xFFB99467));
    final lampBase = Offset(desk.right - w * 0.05, desk.top);
    if (room.lampOn) {
      canvas.drawCircle(lampBase.translate(-w * 0.02, -h * 0.1), w * 0.09, Paint()..color = const Color(0x55FFE9A8));
    }
    final lamp = Paint()
      ..color = const Color(0xFF4A4A4A)
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke;
    canvas.drawLine(lampBase, lampBase.translate(0, -h * 0.12), lamp);
    canvas.drawLine(lampBase.translate(0, -h * 0.12), lampBase.translate(-w * 0.03, -h * 0.15), lamp);
    canvas.drawArc(
      Rect.fromCenter(center: lampBase.translate(-w * 0.035, -h * 0.14), width: w * 0.05, height: h * 0.06),
      math.pi * 0.1,
      math.pi * 0.9,
      true,
      Paint()..color = room.lampOn ? const Color(0xFFF2C14E) : const Color(0xFF8A8A8A),
    );
    // 피드백 편지
    for (var i = 0; i < math.min(room.feedbackCount, 5); i++) {
      canvas.drawRect(
        Rect.fromLTWH(desk.left + w * 0.03 + i * 3, desk.top - h * 0.025 - i * 3, w * 0.06, h * 0.025),
        Paint()..color = i.isEven ? Colors.white : const Color(0xFFFFF5DB),
      );
    }

    // 화분: 확인된 결과물에 따라 자란다
    final pot = Rect.fromLTWH(w * 0.08, h * 0.78, w * 0.08, h * 0.12);
    canvas.drawRRect(RRect.fromRectAndRadius(pot, const Radius.circular(4)), Paint()..color = const Color(0xFFB2643A));
    final stem = Paint()
      ..color = const Color(0xFF4C7F4C)
      ..strokeWidth = 3;
    final stage = room.plantStage;
    final stemH = h * (0.04 + stage * 0.07);
    canvas.drawLine(pot.topCenter, pot.topCenter.translate(0, -stemH), stem);
    final leaf = Paint()..color = const Color(0xFF6FA36A);
    for (var i = 0; i <= stage; i++) {
      final y = pot.top - stemH * (0.3 + i * 0.7 / (stage + 1));
      final side = i.isEven ? -1 : 1;
      canvas.drawOval(Rect.fromCenter(center: Offset(pot.center.dx + side * w * 0.025, y), width: w * 0.045, height: h * 0.035), leaf);
    }
    if (stage >= 4) {
      canvas.drawCircle(pot.topCenter.translate(0, -stemH), w * 0.02, Paint()..color = const Color(0xFFF2A6B5));
    }
  }

  @override
  bool shouldRepaint(MyRoomPainter old) =>
      old.wallpaper != wallpaper ||
      old.room.events.length != room.events.length ||
      old.room.feedbackCount != room.feedbackCount;
}

/// 수오재 로고(작은 집).
class HouseLogo extends StatelessWidget {
  const HouseLogo({super.key, this.size = 56});

  final double size;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(size: Size.square(size), painter: _LogoPainter());
  }
}

class _LogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final roof = Path()
      ..moveTo(s * 0.08, s * 0.48)
      ..lineTo(s * 0.5, s * 0.12)
      ..lineTo(s * 0.92, s * 0.48)
      ..close();
    canvas.drawPath(roof, Paint()..color = SColors.forest);
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(s * 0.18, s * 0.46, s * 0.64, s * 0.44), Radius.circular(s * 0.06)),
      Paint()..color = SColors.wood,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(s * 0.42, s * 0.6, s * 0.16, s * 0.3), Radius.circular(s * 0.04)),
      Paint()..color = SColors.forest,
    );
    canvas.drawCircle(Offset(s * 0.5, s * 0.36), s * 0.06, Paint()..color = const Color(0xFFF2C14E));
  }

  @override
  bool shouldRepaint(_LogoPainter oldDelegate) => false;
}
