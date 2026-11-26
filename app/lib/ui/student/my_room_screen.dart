import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import '../../domain/models.dart';
import '../../domain/views.dart';
import '../avatar.dart';
import '../scenes.dart';
import '../scope.dart';
import '../theme.dart';

/// 나의 방. 본인만 들어온다. 확인된 결과물과 회복·재시작 기록만 방을 바꾼다.
class MyRoomScreen extends StatelessWidget {
  const MyRoomScreen({super.key, required this.studentId});

  final String studentId;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final s = store.state;
    final me = s.student(studentId);
    final room = myRoom(s, studentId, studentId);
    final status = todayStatus(s, studentId, store.now());
    final wallpaperIndex = me.wallpaper % wallpapers.length;
    final wall = wallpapers[wallpaperIndex];
    final showPhoto = wallpaperIndex == 0;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: [
        const Row(
          children: [
            Icon(Icons.lock_outline, size: 18, color: SColors.forest),
            SizedBox(width: 6),
            Expanded(child: Text('나만 들어올 수 있는 방이에요. 선생님·보호자·친구에게 보이지 않아요.', style: TextStyle(color: SColors.muted))),
          ],
        ),
        const SizedBox(height: 12),
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 860),
            child: AspectRatio(
              aspectRatio: 16 / 10,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: LayoutBuilder(builder: (context, cons) {
                  final size = cons.maxWidth * 0.12;
                  return Stack(
                    children: [
                      Positioned.fill(
                        child: Semantics(
                          label: '나의 방: 책 ${room.books}권, 화분 ${room.plantStage}단계${room.lampOn ? ', 스탠드 켜짐' : ''}',
                          image: true,
                          child: showPhoto
                              ? CustomPaint(
                                  foregroundPainter: PhotoBooksPainter(room.books),
                                  child: Image.asset(roomPhoto, fit: BoxFit.fill, excludeFromSemantics: true),
                                )
                              : CustomPaint(painter: MyRoomPainter(room, wall)),
                        ),
                      ),
                      Positioned(
                        left: cons.maxWidth * 0.5 - size / 2,
                        top: cons.maxHeight * (showPhoto ? 0.73 : 0.6),
                        child: AvatarView(avatar: me.avatar, size: size, semanticLabel: '나'),
                      ),
                    ],
                  );
                }),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _Fact(icon: Icons.menu_book, text: '책 ${room.books}권'),
            _Fact(icon: Icons.spa_outlined, text: '화분 ${room.plantStage}단계'),
            _Fact(icon: Icons.mail_outline, text: '선생님 편지 ${room.feedbackCount}통'),
            _Fact(icon: Icons.light_outlined, text: room.lampOn ? '스탠드 켜짐' : '스탠드 꺼짐'),
          ],
        ),
        const SectionTitle('오늘의 상태'),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final m in DailyMood.values)
                      ChoiceChip(
                        label: Text(m.label),
                        selected: status?.mood == m,
                        onSelected: (_) => runAction(
                          context,
                          () => store.setDailyStatus(studentId, m, share: status?.shareWithTeacher ?? false),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('담당 선생님께 오늘 상태 공유'),
                  subtitle: const Text('기본은 나만 봐요. 켜면 담당 선생님만 볼 수 있고, 평가나 순위에 쓰이지 않아요. 보호자에게는 보이지 않아요.'),
                  value: status?.shareWithTeacher ?? false,
                  onChanged: status == null
                      ? null
                      : (v) => runAction(context, () => store.setDailyStatus(studentId, status.mood, share: v)),
                ),
                const Text('도움이 필요하면 상태 대신 교실의 ‘도움 요청’을 눌러 주세요.', style: TextStyle(fontSize: 12, color: SColors.muted)),
              ],
            ),
          ),
        ),
        const SectionTitle('회복·재시작 기록 (나만 봐요)'),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final k in SelfRecordKind.values)
              ActionChip(
                avatar: const Icon(Icons.favorite_border, size: 18),
                label: Text(k.label),
                onPressed: () => runAction(context, () => store.addSelfRecord(studentId, k), success: '기록했어요. 방의 스탠드가 켜져요.'),
              ),
          ],
        ),
        const SectionTitle('방이 바뀐 이유'),
        if (room.events.isEmpty)
          const InfoNote('아직 기록이 없어요. 결과를 남기고 선생님이 확인하면 책장에 책이 꽂혀요.')
        else
          Card(
            child: Column(
              children: [
                for (final e in room.events)
                  ListTile(
                    leading: Icon(
                      e.kind == GrowthKind.confirmedWork ? Icons.verified_outlined : Icons.favorite_border,
                      color: e.kind == GrowthKind.confirmedWork ? SColors.forest : SColors.coral,
                    ),
                    title: Text(e.reason),
                    subtitle: Text('${mdhm(e.createdAt)} · ${e.kind == GrowthKind.confirmedWork ? '선생님이 확인 → 책장·화분' : '나만 보는 기록 → 스탠드'}'),
                  ),
              ],
            ),
          ),
        const SectionTitle('방 배경 (무료)'),
        Wrap(
          spacing: 10,
          children: [
            for (var i = 0; i < wallpapers.length; i++)
              Semantics(
                button: true,
                selected: me.wallpaper == i,
                label: i == 0 ? '실사풍 공부방' : '벽지 ${i + 1}',
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => runAction(context, () => store.setWallpaper(studentId, i)),
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: wallpapers[i],
                      image: i == 0
                          ? const DecorationImage(image: AssetImage(roomPhoto), fit: BoxFit.cover)
                          : null,
                      shape: BoxShape.circle,
                      border: Border.all(color: me.wallpaper == i ? SColors.forest : SColors.line, width: me.wallpaper == i ? 3 : 1),
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 24),
        OutlinedButton.icon(
          onPressed: () => _export(context),
          icon: const Icon(Icons.download_outlined),
          label: const Text('내 기록 내보내기'),
        ),
        const SizedBox(height: 6),
        const Text('쉬거나 멈춰도 방은 줄어들지 않아요. 공부시간이나 결제로 방이 바뀌지 않아요.',
            style: TextStyle(fontSize: 12, color: SColors.muted), textAlign: TextAlign.center),
      ],
    );
  }

  Future<void> _export(BuildContext context) async {
    final store = StoreScope.read(context);
    final data = await runAction(context, () => store.exportMine(studentId));
    if (data == null || !context.mounted) return;
    final text = const JsonEncoder.withIndent('  ').convert(data);
    await showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('내 기록'),
        content: SizedBox(
          width: 520,
          height: 360,
          child: SingleChildScrollView(child: SelectableText(text, style: const TextStyle(fontSize: 12))),
        ),
        actions: [
          FilledButton(onPressed: () => Navigator.pop(c), child: const Text('닫기')),
        ],
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Chip(
      avatar: Icon(icon, size: 16, color: SColors.forest),
      label: Text(text),
      backgroundColor: SColors.paper,
      side: const BorderSide(color: SColors.line),
    );
  }
}
