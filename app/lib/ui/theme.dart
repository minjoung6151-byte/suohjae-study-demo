import 'package:material_ui/material_ui.dart';

import '../domain/models.dart';

/// 공통 색상 토큰. 따뜻한 나무·크림과 숲색을 기본으로 한다.
class SColors {
  static const forest = Color(0xFF2F5D3A);
  static const forestDark = Color(0xFF1E3D26);
  static const sage = Color(0xFF8DB596);
  static const cream = Color(0xFFFAF7F1);
  static const paper = Color(0xFFFFFDF9);
  static const wood = Color(0xFFE8D4B4);
  static const woodDark = Color(0xFFB98D5E);
  static const wall = Color(0xFFF3ECE0);
  static const ink = Color(0xFF2A2A28);
  static const muted = Color(0xFF6B6B66);
  static const coral = Color(0xFFC8553D);
  static const coralSoft = Color(0xFFFBE7E1);
  static const line = Color(0xFFE4DCCD);
}

Color spaceColor(Space s) => switch (s) {
      Space.studyCafe => const Color(0xFFDCE8D5),
      Space.korean => const Color(0xFFF4DFCC),
      Space.english => const Color(0xFFD7E5F1),
      Space.math => const Color(0xFFE6DEF3),
      Space.social => const Color(0xFFF3E8C4),
      Space.science => const Color(0xFFD2ECE4),
    };

Color spaceAccent(Space s) => switch (s) {
      Space.studyCafe => const Color(0xFF4E7D57),
      Space.korean => const Color(0xFFB2643A),
      Space.english => const Color(0xFF3F6E99),
      Space.math => const Color(0xFF6E5A9E),
      Space.social => const Color(0xFF9A7B1F),
      Space.science => const Color(0xFF2F8571),
    };

IconData spaceIcon(Space s) => switch (s) {
      Space.studyCafe => Icons.local_cafe_outlined,
      Space.korean => Icons.menu_book_outlined,
      Space.english => Icons.translate,
      Space.math => Icons.functions,
      Space.social => Icons.public,
      Space.science => Icons.science_outlined,
    };

const wallpapers = [
  Color(0xFFF3ECE0),
  Color(0xFFE3EDE1),
  Color(0xFFE2E9F2),
  Color(0xFFF2E3E0),
  Color(0xFFEDE6F2),
];

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: SColors.forest,
    primary: SColors.forest,
    surface: SColors.cream,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: SColors.cream,
    appBarTheme: const AppBarTheme(
      backgroundColor: SColors.cream,
      foregroundColor: SColors.ink,
      elevation: 0,
      scrolledUnderElevation: 0.5,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w700,
        color: SColors.ink,
      ),
    ),
    cardTheme: CardThemeData(
      color: SColors.paper,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: SColors.line),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    chipTheme: const ChipThemeData(showCheckmark: false),
  );
}

String hhmm(DateTime t) =>
    '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

String mdhm(DateTime t) => '${t.month}/${t.day} ${hhmm(t)}';

String clock(Duration d) {
  final h = d.inHours;
  final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
  final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
  return h > 0 ? '$h:$m:$s' : '$m:$s';
}

/// 체험 모드 표시. 실제 데이터가 아님을 늘 보여 준다.
class DemoBadge extends StatelessWidget {
  const DemoBadge({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF3D6),
        borderRadius: BorderRadius.circular(99),
      ),
      child: const Text(
        '체험 모드 · 합성 데이터',
        style: TextStyle(fontSize: 12, color: Color(0xFF7A5A12)),
      ),
    );
  }
}

class InfoNote extends StatelessWidget {
  const InfoNote(this.text, {super.key, this.icon = Icons.info_outline});

  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF0EEE8),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: SColors.muted),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                  fontSize: 13, color: SColors.muted, height: 1.45),
            ),
          ),
        ],
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.trailing});

  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 10),
      child: Row(
        children: [
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: SColors.ink,
              ),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}
