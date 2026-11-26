import 'package:material_ui/material_ui.dart';

import '../../domain/models.dart';
import '../../domain/views.dart';
import '../avatar.dart';
import '../scenes.dart';
import '../scope.dart';
import '../theme.dart';
import 'class_room_screen.dart';

/// 수오재 스토리의 집 지도. 나의 방 + 스터디카페 + 다섯 과목 교실 + 현관.
class HouseMapScreen extends StatelessWidget {
  const HouseMapScreen({
    super.key,
    required this.studentId,
    required this.onOpenMyRoom,
  });

  final String studentId;
  final VoidCallback onOpenMyRoom;

  static const order = [
    Space.studyCafe,
    Space.korean,
    Space.english,
    Space.math,
    Space.social,
    Space.science,
  ];

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final s = store.state;
    final now = store.now();
    final me = s.student(studentId);
    final here = activeCheckIn(s, studentId, now);

    return LayoutBuilder(builder: (context, cons) {
      final wide = cons.maxWidth >= 760;
      final cols = wide ? 4 : 2;
      final tiles = <Widget>[
        _PlaceTile(
          kind: PlaceKind.myRoom,
          title: '나의 방',
          icon: Icons.lock_outline,
          floor: wallpapers[me.wallpaper % wallpapers.length],
          accent: SColors.forest,
          status: '나만 들어가요',
          onTap: onOpenMyRoom,
        ),
        for (final space in order)
          _PlaceTile(
            kind: space.isClass ? PlaceKind.classroom : PlaceKind.studyCafe,
            title: space.label,
            icon: spaceIcon(space),
            floor: spaceColor(space),
            accent: spaceAccent(space),
            enabled: me.enrolled.contains(space),
            status: me.enrolled.contains(space)
                ? '빈 자리 ${freeSeats(s, space, now)} / ${space.seatCount}'
                : '수강하지 않는 수업',
            hereAvatar: here?.space == space ? me.avatar : null,
            onTap: () => enterSpace(context, studentId, space),
          ),
        _PlaceTile(
          kind: PlaceKind.entrance,
          title: '현관',
          icon: Icons.door_front_door_outlined,
          floor: const Color(0xFFEDE3D3),
          accent: SColors.woodDark,
          status: '이 집의 약속',
          onTap: () => _showPromises(context),
        ),
      ];

      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          const Text(
            '방을 눌러 들어가요. 교실에서는 모두 이름 없이 캐릭터로만 보여요.',
            style: TextStyle(color: SColors.muted),
          ),
          if (here != null) ...[
            const SizedBox(height: 12),
            _HereBanner(
              space: here.space,
              onTap: () => enterSpace(context, studentId, here.space),
            ),
          ],
          const SizedBox(height: 14),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1000),
              child: Column(
                children: [
                  SizedBox(
                    height: wide ? 96 : 72,
                    width: double.infinity,
                    child: CustomPaint(painter: RoofPainter()),
                  ),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFD9C3A0),
                      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(16)),
                      border: Border.all(color: const Color(0xFF9C7550), width: 3),
                    ),
                    child: GridView.count(
                      crossAxisCount: cols,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      mainAxisSpacing: 8,
                      crossAxisSpacing: 8,
                      childAspectRatio: wide ? 1.3 : 1.05,
                      children: tiles,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SectionTitle('들어갈 수 있는 곳'),
          Card(
            child: Column(
              children: [
                for (final space in order.where(me.enrolled.contains))
                  ListTile(
                    leading: Icon(spaceIcon(space), color: spaceAccent(space)),
                    title: Text(space.label),
                    subtitle: Text('빈 자리 ${freeSeats(s, space, now)}개'),
                    trailing: here?.space == space
                        ? const Chip(label: Text('지금 여기'))
                        : const Icon(Icons.chevron_right),
                    onTap: () => enterSpace(context, studentId, space),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          const InfoNote('교실 입장은 내가 직접 남기는 출석 선언이에요. 학원 출결 시스템과는 아직 연결되어 있지 않아서 실제 출결과 다를 수 있어요.'),
        ],
      );
    });
  }

  void _showPromises(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('이 집의 약속'),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('• 나의 방은 나만 들어갈 수 있어요.'),
            SizedBox(height: 6),
            Text('• 교실에서는 이름 없이 캐릭터로만 보여요.'),
            SizedBox(height: 6),
            Text('• 공부시간이나 순위를 비교하지 않아요.'),
            SizedBox(height: 6),
            Text('• 쉬거나 멈춰도 방은 줄어들지 않아요.'),
            SizedBox(height: 6),
            Text('• 도움이 필요하면 언제든 요청해도 돼요.'),
          ],
        ),
        actions: [
          FilledButton(onPressed: () => Navigator.pop(c), child: const Text('알겠어요')),
        ],
      ),
    );
  }
}

/// 교실 입장(출석 선언) 확인 후 교실로 들어간다.
Future<void> enterSpace(
  BuildContext context,
  String studentId,
  Space space,
) async {
  final store = StoreScope.read(context);
  final me = store.state.student(studentId);
  if (!me.enrolled.contains(space)) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${space.label}은 수강하지 않는 수업이라 들어갈 수 없어요.')),
    );
    return;
  }
  final here = activeCheckIn(store.state, studentId, store.now());
  if (here?.space != space) {
    final ok = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      builder: (c) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(spaceIcon(space), color: spaceAccent(space)),
                  const SizedBox(width: 8),
                  Text('${space.label}에 들어갈까요?', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                '들어가면 이 수업에 출석했다는 기록이 남아요. 내가 직접 남기는 기록이라 실제 학습이나 집중을 증명하지는 않아요.'
                '${here != null ? '\n지금 있던 ${here.space.label}에서는 나가고, 켜 둔 타이머도 멈춰요.' : ''}',
                style: const TextStyle(height: 1.5),
              ),
              const SizedBox(height: 8),
              const Text(
                '교실의 다른 친구에게는 이름 없이 캐릭터로만 보여요.',
                style: TextStyle(color: SColors.muted),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(c, false),
                      child: const Text('다음에'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      onPressed: () => Navigator.pop(c, true),
                      child: const Text('입장하기'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    if (ok != true || !context.mounted) return;
    final entered = await runAction(context, () => store.checkIn(studentId, space));
    if (entered == null || !context.mounted) return;
  }
  await Navigator.of(context).push(MaterialPageRoute<void>(
    builder: (_) => ClassRoomScreen(studentId: studentId, space: space),
  ));
}

class _HereBanner extends StatelessWidget {
  const _HereBanner({required this.space, required this.onTap});

  final Space space;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFE6EFE3),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Icon(spaceIcon(space), color: SColors.forest),
              const SizedBox(width: 10),
              Expanded(child: Text('지금 ${space.label}에 있어요')),
              const Text('다시 들어가기', style: TextStyle(color: SColors.forest, fontWeight: FontWeight.w700)),
            ],
          ),
        ),
      ),
    );
  }
}

class _PlaceTile extends StatelessWidget {
  const _PlaceTile({
    required this.kind,
    required this.title,
    required this.icon,
    required this.floor,
    required this.accent,
    required this.status,
    required this.onTap,
    this.enabled = true,
    this.hereAvatar,
  });

  final PlaceKind kind;
  final String title;
  final IconData icon;
  final Color floor;
  final Color accent;
  final String status;
  final VoidCallback onTap;
  final bool enabled;
  final Avatar? hereAvatar;

  @override
  Widget build(BuildContext context) {
    final photo = switch (kind) {
      PlaceKind.myRoom => roomPhoto,
      PlaceKind.classroom => classroomPhoto,
      PlaceKind.studyCafe => studyCafePhoto,
      _ => null,
    };
    return Semantics(
      button: true,
      enabled: enabled,
      label: '$title, $status',
      excludeSemantics: true,
      child: Opacity(
        opacity: enabled ? 1 : 0.45,
        child: Material(
          color: floor,
          borderRadius: BorderRadius.circular(12),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Stack(
              children: [
                Positioned.fill(
                  child: photo == null
                      ? CustomPaint(painter: RoomMiniPainter(kind, floor, accent))
                      : Image.asset(photo, fit: BoxFit.cover, excludeFromSemantics: true),
                ),
                Positioned(
                  left: 8,
                  top: 8,
                  right: 8,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.92),
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(icon, size: 15, color: accent),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              title,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  right: 8,
                  bottom: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.55),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(status, style: const TextStyle(fontSize: 11, color: Colors.white)),
                  ),
                ),
                if (hereAvatar != null)
                  Positioned(
                    left: 8,
                    bottom: 4,
                    child: AvatarView(avatar: hereAvatar, size: 30),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
