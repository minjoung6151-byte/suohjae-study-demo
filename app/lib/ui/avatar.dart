import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../domain/models.dart';

const skinTones = [
  Color(0xFFFBE0CB),
  Color(0xFFF3CBA8),
  Color(0xFFE2B08A),
  Color(0xFFC98E66),
  Color(0xFF9C6A48),
];

const hairColors = [
  Color(0xFF2B211C),
  Color(0xFF5A3A26),
  Color(0xFF8C5A34),
  Color(0xFFC79A55),
  Color(0xFF6B6F7A),
  Color(0xFF7D4E8A),
];

const outfitColors = [
  Color(0xFF2F5D3A),
  Color(0xFF3F6E99),
  Color(0xFFE6E1D6),
  Color(0xFFB2643A),
  Color(0xFF6E5A9E),
  Color(0xFFD9A441),
  Color(0xFF4A4A4A),
];

const hairStyleNames = ['짧은 머리', '긴 머리', '똥머리', '곱슬', '포니테일'];
const outfitNames = ['숲색 후드', '하늘 셔츠', '크림 니트', '벽돌 맨투맨', '보라 가디건', '겨자 조끼', '먹색 재킷'];
const accessoryNames = ['없음', '안경', '헤드폰', '모자', '리본 핀', '비니'];
const expressionNames = ['웃음', '편안함', '덤덤함', '다짐'];

/// 학생 캐릭터. [avatar]가 null이면 이름 없는 기본 실루엣을 그린다.
class AvatarView extends StatelessWidget {
  const AvatarView({
    super.key,
    required this.avatar,
    this.size = 64,
    this.semanticLabel,
  });

  final Avatar? avatar;
  final double size;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semanticLabel,
      image: true,
      child: CustomPaint(
        size: Size(size, size * 1.25),
        painter: AvatarPainter(avatar),
      ),
    );
  }
}

class AvatarPainter extends CustomPainter {
  AvatarPainter(this.avatar);

  final Avatar? avatar;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final a = avatar;
    final silhouette = a == null;

    final skin = silhouette ? const Color(0xFFCFC8BC) : skinTones[a.skin % skinTones.length];
    final hair = silhouette ? const Color(0xFFB9B1A4) : hairColors[a.hairColor % hairColors.length];
    final outfit = silhouette ? const Color(0xFFBDB5A8) : outfitColors[a.outfit % outfitColors.length];
    final style = silhouette ? 0 : a.hairStyle % Avatar.hairStyleCount;

    final cx = w / 2;
    final headC = Offset(cx, h * 0.36);
    final r = w * 0.27;

    // 바닥 그림자
    canvas.drawOval(
      Rect.fromCenter(center: Offset(cx, h * 0.97), width: w * 0.7, height: h * 0.05),
      Paint()..color = const Color(0x22000000),
    );

    // 긴 머리·포니테일은 머리 뒤쪽을 먼저 그린다.
    final hairPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color.lerp(hair, const Color(0xFFD9AB93), 0.24)!, hair, Color.lerp(hair, Colors.black, 0.27)!],
      ).createShader(Rect.fromCenter(center: headC, width: r * 2.5, height: r * 2.5));
    if (style == 1) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(cx - r * 1.08, headC.dy - r * 0.2, r * 2.16, r * 1.75),
          Radius.circular(r * 0.6),
        ),
        hairPaint,
      );
    } else if (style == 4) {
      canvas.drawOval(
        Rect.fromCenter(center: Offset(cx + r * 1.05, headC.dy + r * 0.25), width: r * 0.6, height: r * 1.3),
        hairPaint,
      );
    }

    // 몸통(옷)
    final body = RRect.fromRectAndCorners(
      Rect.fromLTWH(cx - w * 0.33, h * 0.6, w * 0.66, h * 0.36),
      topLeft: Radius.circular(w * 0.22),
      topRight: Radius.circular(w * 0.22),
      bottomLeft: Radius.circular(w * 0.08),
      bottomRight: Radius.circular(w * 0.08),
    );
    canvas.drawRRect(
      body,
      Paint()..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color.lerp(outfit, Colors.white, 0.35)!, outfit, Color.lerp(outfit, Colors.black, 0.2)!],
      ).createShader(body.outerRect),
    );
    final seam = Paint()
      ..color = Color.lerp(outfit, Colors.black, 0.4)!.withValues(alpha: 0.32)
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.012;
    for (final side in [-1, 1]) {
      canvas.drawPath(
        Path()
          ..moveTo(cx + side * w * 0.24, h * 0.75)
          ..quadraticBezierTo(cx + side * w * 0.21, h * 0.84, cx + side * w * 0.22, h * 0.94),
        seam,
      );
    }
    if (!silhouette) {
      // 옷깃
      final collar = Path()
        ..moveTo(cx - w * 0.1, h * 0.61)
        ..lineTo(cx, h * 0.69)
        ..lineTo(cx + w * 0.1, h * 0.61)
        ..close();
      canvas.drawPath(collar, Paint()..color = Colors.white.withValues(alpha: 0.75));
      if (a.outfit == 0) {
        // 후드 끈
        final string = Paint()
          ..color = Colors.white.withValues(alpha: 0.8)
          ..strokeWidth = w * 0.015;
        canvas.drawLine(Offset(cx - w * 0.05, h * 0.69), Offset(cx - w * 0.05, h * 0.78), string);
        canvas.drawLine(Offset(cx + w * 0.05, h * 0.69), Offset(cx + w * 0.05, h * 0.78), string);
      }
      if (a.outfit == 5) {
        // 조끼 단추
        final dot = Paint()..color = const Color(0xFF7A5A12);
        for (var i = 0; i < 3; i++) {
          canvas.drawCircle(Offset(cx, h * (0.74 + i * 0.065)), w * 0.018, dot);
        }
      }
    }

    // 턱과 앞머리는 머리 중심을 기준으로 그려 작은 아이콘에서도 형태가 선명하다.
    canvas.save();
    canvas.translate(headC.dx, headC.dy);
    canvas.scale(r);
    final skinShade = Color.lerp(skin, const Color(0xFFB76552), 0.28)!;
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTRB(-0.28, 0.76, 0.28, 1.23), const Radius.circular(0.1)),
      Paint()..color = skinShade,
    );
    for (final side in [-1, 1]) {
      canvas.drawOval(
        Rect.fromCenter(center: Offset(side * 0.91, 0.26), width: 0.34, height: 0.43),
        Paint()..color = skinShade,
      );
    }
    final face = Path()
      ..moveTo(-0.94, -0.26)
      ..cubicTo(-0.98, -1.12, 0.99, -1.13, 0.95, -0.23)
      ..cubicTo(1.03, 0.45, 0.75, 0.73, 0.40, 0.91)
      ..quadraticBezierTo(0, 1.13, -0.40, 0.91)
      ..cubicTo(-0.75, 0.73, -1.02, 0.46, -0.94, -0.26)
      ..close();
    canvas.drawPath(
      face,
      Paint()..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color.lerp(skin, Colors.white, 0.24)!, skin, skinShade],
      ).createShader(const Rect.fromLTRB(-1, -1, 1, 1)),
    );
    canvas.restore();

    if (style == 3) {
      for (var i = 0; i < 7; i++) {
        final ang = math.pi + i * math.pi / 6;
        canvas.drawCircle(
          headC + Offset(math.cos(ang), math.sin(ang)) * r * 0.89,
          r * (i.isEven ? 0.34 : 0.28),
          hairPaint,
        );
      }
    } else {
      canvas.save();
      canvas.translate(headC.dx, headC.dy);
      canvas.scale(r);
      final fringe = Path()
        ..moveTo(-0.98, 0.24)
        ..cubicTo(-1.24, -0.46, -0.95, -1.04, -0.38, -1.15)
        ..cubicTo(0.25, -1.35, 0.97, -1.05, 1.04, -0.44)
        ..quadraticBezierTo(1.11, -0.09, 0.92, 0.28)
        ..quadraticBezierTo(0.88, -0.11, 0.67, -0.33)
        ..quadraticBezierTo(0.38, -0.21, 0.10, -0.62)
        ..quadraticBezierTo(-0.19, -0.18, -0.62, -0.24)
        ..quadraticBezierTo(-0.77, -0.08, -0.98, 0.24)
        ..close();
      canvas.drawPath(
        fringe,
        Paint()..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color.lerp(hair, const Color(0xFFD9AB93), 0.34)!, hair, Color.lerp(hair, Colors.black, 0.28)!],
        ).createShader(const Rect.fromLTRB(-1, -1.2, 1, 0.25)),
      );
      canvas.drawPath(
        Path()
          ..moveTo(-0.83, -0.51)
          ..quadraticBezierTo(-0.63, -0.98, -0.08, -0.99),
        Paint()
          ..color = Colors.white.withValues(alpha: 0.16)
          ..strokeWidth = 0.055
          ..strokeCap = StrokeCap.round
          ..style = PaintingStyle.stroke,
      );
      canvas.restore();
    }
    if (style == 2) {
      canvas.drawOval(
        Rect.fromCenter(center: headC.translate(0, -r * 1.17), width: r * 0.78, height: r * 0.57),
        hairPaint,
      );
    }

    if (silhouette) return;

    // 표정
    final eye = Paint()..color = const Color(0xFF2B2420);
    final stroke = Paint()
      ..color = const Color(0xFF2B2420)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = math.max(0.65, w * 0.014);
    final le = headC.translate(-r * 0.38, r * 0.12);
    final re = headC.translate(r * 0.38, r * 0.12);
    switch (a.expression % Avatar.expressionCount) {
      case 1: // 편안함: 감은 눈
        canvas.drawArc(Rect.fromCenter(center: le, width: r * 0.3, height: r * 0.22), 0, math.pi, false, stroke);
        canvas.drawArc(Rect.fromCenter(center: re, width: r * 0.3, height: r * 0.22), 0, math.pi, false, stroke);
      default:
        for (final center in [le, re]) {
          canvas.drawOval(Rect.fromCenter(center: center, width: r * 0.24, height: r * 0.31), eye);
          canvas.drawCircle(center.translate(-r * 0.035, -r * 0.055), r * 0.044, Paint()..color = const Color(0xFFFFF8EE));
          canvas.drawArc(
            Rect.fromCenter(center: center.translate(0, -r * 0.24), width: r * 0.29, height: r * 0.11),
            math.pi * 1.13, math.pi * 0.74, false, stroke,
          );
        }
    }
    final mouthC = headC.translate(0, r * 0.48);
    switch (a.expression % Avatar.expressionCount) {
      case 0:
      case 1:
        canvas.drawArc(Rect.fromCenter(center: mouthC.translate(0, -r * 0.08), width: r * 0.42, height: r * 0.3), 0.15, math.pi - 0.3, false, stroke);
      case 2:
        canvas.drawLine(mouthC.translate(-r * 0.14, 0), mouthC.translate(r * 0.14, 0), stroke);
      default:
        canvas.drawCircle(mouthC, r * 0.08, stroke);
    }
    // 볼
    final blush = Paint()..color = const Color(0x40E8836B);
    canvas.drawOval(Rect.fromCenter(center: headC.translate(-r * 0.62, r * 0.38), width: r * 0.32, height: r * 0.18), blush);
    canvas.drawOval(Rect.fromCenter(center: headC.translate(r * 0.62, r * 0.38), width: r * 0.32, height: r * 0.18), blush);

    // 소품
    final accent = Paint()..color = const Color(0xFF3B3B3B);
    switch (a.accessory % Avatar.accessoryCount) {
      case 1: // 안경
        final g = Paint()
          ..color = const Color(0xFF3B3B3B)
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1.2, w * 0.02);
        canvas.drawCircle(le, r * 0.24, g);
        canvas.drawCircle(re, r * 0.24, g);
        canvas.drawLine(le.translate(r * 0.24, 0), re.translate(-r * 0.24, 0), g);
      case 2: // 헤드폰
        final band = Paint()
          ..color = const Color(0xFF3B3B3B)
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(2, w * 0.045);
        canvas.drawArc(Rect.fromCircle(center: headC, radius: r * 1.12), math.pi * 1.05, math.pi * 0.9, false, band);
        final cup = Paint()..color = const Color(0xFFD9634C);
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: headC.translate(-r * 1.08, r * 0.1), width: r * 0.36, height: r * 0.62), Radius.circular(r * 0.15)), cup);
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: headC.translate(r * 1.08, r * 0.1), width: r * 0.36, height: r * 0.62), Radius.circular(r * 0.15)), cup);
      case 3: // 모자
        final hat = Paint()..color = const Color(0xFF3F6E99);
        canvas.drawArc(Rect.fromCircle(center: headC.translate(0, -r * 0.05), radius: r * 1.06), math.pi, math.pi, true, hat);
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(headC.dx - r * 0.2, headC.dy - r * 0.16, r * 1.45, r * 0.2), Radius.circular(r * 0.1)), hat);
      case 4: // 리본 핀
        final bow = Paint()..color = const Color(0xFFE07A8A);
        final p = headC.translate(r * 0.55, -r * 0.72);
        canvas.drawPath(
          Path()
            ..moveTo(p.dx, p.dy)
            ..lineTo(p.dx - r * 0.32, p.dy - r * 0.2)
            ..lineTo(p.dx - r * 0.32, p.dy + r * 0.2)
            ..close()
            ..moveTo(p.dx, p.dy)
            ..lineTo(p.dx + r * 0.32, p.dy - r * 0.2)
            ..lineTo(p.dx + r * 0.32, p.dy + r * 0.2)
            ..close(),
          bow,
        );
        canvas.drawCircle(p, r * 0.09, accent..color = const Color(0xFFB54E5F));
      case 5: // 비니
        final beanie = Paint()..color = const Color(0xFF2F5D3A);
        canvas.drawArc(Rect.fromCircle(center: headC.translate(0, -r * 0.1), radius: r * 1.08), math.pi, math.pi, true, beanie);
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(headC.dx - r * 1.1, headC.dy - r * 0.32, r * 2.2, r * 0.3), Radius.circular(r * 0.12)), Paint()..color = const Color(0xFF244A2D));
        canvas.drawCircle(headC.translate(0, -r * 1.2), r * 0.18, Paint()..color = const Color(0xFFE6E1D6));
      default:
        break;
    }
  }

  @override
  bool shouldRepaint(AvatarPainter old) {
    final a = avatar;
    final b = old.avatar;
    if (a == null || b == null) return a != b;
    return a.skin != b.skin ||
        a.hairStyle != b.hairStyle ||
        a.hairColor != b.hairColor ||
        a.outfit != b.outfit ||
        a.accessory != b.accessory ||
        a.expression != b.expression;
  }
}
