import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../domain/models.dart';
import '../../domain/views.dart';
import '../avatar.dart';
import '../scenes.dart';
import '../scope.dart';
import '../theme.dart';

/// 수업 교실. 다른 학생은 이름 없이 캐릭터로만 보인다(D-008).
class ClassRoomScreen extends StatefulWidget {
  const ClassRoomScreen({
    super.key,
    required this.studentId,
    required this.space,
  });

  final String studentId;
  final Space space;

  @override
  State<ClassRoomScreen> createState() => _ClassRoomScreenState();
}

class _ClassRoomScreenState extends State<ClassRoomScreen> {
  Timer? _tick;
  bool _walkedIn = false;

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _walkedIn = true);
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final s = store.state;
    final now = store.now();
    final view = classRoomForStudent(s, widget.studentId, widget.space, now);

    if (view.mySeat == null) {
      return Scaffold(
        appBar: AppBar(title: Text(widget.space.label)),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text('지금은 이 교실에 들어와 있지 않아요. 집 지도에서 다시 들어와 주세요.', textAlign: TextAlign.center),
          ),
        ),
      );
    }

    final isStudyCafe = widget.space == Space.studyCafe;
    void moveSeat(int seat) {
      runAction(context, () => store.moveSeat(widget.studentId, seat));
    }

    final scene = isStudyCafe
        ? _StudyCafeScene(view: view, onSeatTap: moveSeat)
        : _ClassScene(view: view, walkedIn: _walkedIn, onSeatTap: moveSeat);
    final panel = _ControlPanel(studentId: widget.studentId, space: widget.space);

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.space.label),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(
              child: Text('빈 자리 ${view.freeCount} / ${view.seats.length}',
                  style: const TextStyle(color: SColors.muted)),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          const StoreNotice(),
          Expanded(
            child: LayoutBuilder(builder: (context, cons) {
              if (cons.maxWidth >= 900) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: isStudyCafe
                          ? SingleChildScrollView(padding: const EdgeInsets.all(12), child: scene)
                          : Padding(padding: const EdgeInsets.all(12), child: scene),
                    ),
                    SizedBox(width: 360, child: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(0, 12, 12, 12), child: panel)),
                  ],
                );
              }
              return ListView(
                padding: const EdgeInsets.all(12),
                children: [
                  if (isStudyCafe)
                    scene
                  else
                    SizedBox(height: math.max(340, cons.maxHeight * 0.58), child: scene),
                  const SizedBox(height: 12),
                  panel,
                ],
              );
            }),
          ),
        ],
      ),
    );
  }
}

class _StudyCafeScene extends StatelessWidget {
  const _StudyCafeScene({required this.view, required this.onSeatTap});

  final ClassRoomView view;
  final ValueChanged<int> onSeatTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: AspectRatio(
            aspectRatio: 2.2,
            child: Image.asset(studyCafePhoto, fit: BoxFit.cover, semanticLabel: '수오재 자습실 전경'),
          ),
        ),
        const SizedBox(height: 16),
        const SectionTitle('자습실 좌석 선택'),
        const Text('체험용 좌석이에요. 빈 자리를 누르면 이동할 수 있어요.'),
        const SizedBox(height: 12),
        LayoutBuilder(builder: (context, constraints) {
          const gap = 8.0;
          final columns = constraints.maxWidth < 420 ? 3 : 4;
          final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
          return Wrap(
            spacing: gap,
            runSpacing: gap,
            children: [
              for (final seat in view.seats)
                SizedBox(
                  width: width,
                  child: OutlinedButton(
                    onPressed: seat.occupied ? null : () => onSeatTap(seat.seat),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                      disabledBackgroundColor: seat.isMe ? const Color(0xFFCDE3C9) : null,
                      disabledForegroundColor: seat.isMe ? SColors.forestDark : SColors.muted,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('${seat.seat + 1}번', style: const TextStyle(fontWeight: FontWeight.w700)),
                        Text(seat.isMe ? '내 자리' : seat.occupied ? '사용 중' : '빈 자리'),
                      ],
                    ),
                  ),
                ),
            ],
          );
        }),
      ],
    );
  }
}

class _ClassScene extends StatelessWidget {
  const _ClassScene({
    required this.view,
    required this.walkedIn,
    required this.onSeatTap,
  });

  final ClassRoomView view;
  final bool walkedIn;
  final ValueChanged<int> onSeatTap;

  @override
  Widget build(BuildContext context) {
    final space = view.space;
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: LayoutBuilder(builder: (context, cons) {
        final w = cons.maxWidth;
        final h = cons.maxHeight;
        const cols = 4;
        final rows = (view.seats.length / cols).ceil();
        final top = h * (space.isClass ? 0.46 : 0.3);
        final bottom = h * 0.95;
        final left = w * 0.1;
        final right = w * 0.94;
        final cw = (right - left) / cols;
        final ch = (bottom - top) / rows;
        final avatarSize = math.min(cw * 0.5, ch * 0.62);
        final deskW = cw * 0.7;
        final deskH = math.max(12.0, ch * 0.22);

        Offset seatAvatarTopLeft(int i) {
          final r = i ~/ cols;
          final c = i % cols;
          final cx = left + (c + 0.5) * cw;
          final deskTop = top + r * ch + ch * 0.62;
          return Offset(cx - avatarSize / 2, deskTop - avatarSize * 1.25 * 0.78);
        }

        Rect deskRect(int i) {
          final r = i ~/ cols;
          final c = i % cols;
          final cx = left + (c + 0.5) * cw;
          return Rect.fromLTWH(cx - deskW / 2, top + r * ch + ch * 0.62, deskW, deskH);
        }

        final children = <Widget>[
          Positioned.fill(
            child: space.isClass
                ? Image.asset(classroomPhoto, fit: BoxFit.fill, excludeFromSemantics: true)
                : CustomPaint(painter: ClassroomBackgroundPainter(space)),
          ),
          // 칠판
          Positioned(
            left: w * 0.24,
            right: w * 0.24,
            top: h * (space.isClass ? 0.15 : 0.035),
            height: h * 0.17,
            child: Container(
              decoration: space.isClass ? null : BoxDecoration(
                color: const Color(0xFF35523C),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFB98D5E), width: 4),
              ),
              alignment: Alignment.center,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(space.label, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 18)),
                      const Text('이름 없이 함께 공부하는 곳', style: TextStyle(color: Color(0xFFD8E6D8), fontSize: 12)),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ];

        // 다른 친구들(익명) 먼저, 책상은 그 앞에 그린다.
        for (final seat in view.seats) {
          if (!seat.occupied || seat.isMe) continue;
          final p = seatAvatarTopLeft(seat.seat);
          children.add(Positioned(
            left: p.dx,
            top: p.dy,
            child: Tooltip(
              message: '익명 친구',
              child: AvatarView(avatar: seat.avatar, size: avatarSize, semanticLabel: '익명 친구'),
            ),
          ));
        }

        // 나: 문에서 자리까지 걸어 들어온다.
        final mySeat = view.mySeat!;
        final target = seatAvatarTopLeft(mySeat);
        final door = Offset(0, h - avatarSize * 1.25);
        final me = view.seats[mySeat];
        children.add(AnimatedPositioned(
          duration: const Duration(milliseconds: 900),
          curve: Curves.easeOutCubic,
          left: walkedIn ? target.dx : door.dx,
          top: walkedIn ? target.dy : door.dy,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AvatarView(avatar: me.avatar, size: avatarSize, semanticLabel: '나'),
            ],
          ),
        ));

        for (final seat in view.seats) {
          final d = deskRect(seat.seat);
          children.add(Positioned.fromRect(
            rect: d,
            child: Semantics(
              button: !seat.occupied,
              label: seat.isMe
                  ? '내 자리'
                  : seat.occupied
                      ? '사용 중인 자리'
                      : '빈 자리, 눌러서 옮기기',
              excludeSemantics: true,
              child: GestureDetector(
                onTap: seat.occupied ? null : () => onSeatTap(seat.seat),
                child: Container(
                  decoration: BoxDecoration(
                    color: seat.isMe ? const Color(0xFFCDE3C9) : const Color(0xFFC9A57A),
                    borderRadius: BorderRadius.circular(5),
                    border: seat.isMe ? Border.all(color: SColors.forest, width: 2) : null,
                    boxShadow: const [BoxShadow(color: Color(0x22000000), blurRadius: 3, offset: Offset(0, 2))],
                  ),
                  alignment: Alignment.center,
                  child: seat.isMe
                      ? const FittedBox(child: Text('나', style: TextStyle(fontWeight: FontWeight.w800, color: SColors.forestDark)))
                      : null,
                ),
              ),
            ),
          ));
        }

        return Stack(clipBehavior: Clip.hardEdge, children: children);
      }),
    );
  }
}

class _ControlPanel extends StatelessWidget {
  const _ControlPanel({required this.studentId, required this.space});

  final String studentId;
  final Space space;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final s = store.state;
    final now = store.now();
    final session = activeSession(s, studentId);
    final running = session != null && session.space == space;
    final elapsed = running ? now.difference(session.startedAt) : Duration.zero;
    HelpRequest? openHelp;
    for (final r in s.helpRequests) {
      if (r.studentId == studentId && r.status == HelpStatus.open) openHelp = r;
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(Icons.timer_outlined, color: SColors.forest, size: 30),
                const SizedBox(width: 10),
                Text(
                  clock(elapsed),
                  style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w800, fontFeatures: [FontFeature.tabularFigures()]),
                ),
              ],
            ),
            const SizedBox(height: 4),
            const Text('내가 직접 켜고 끄는 타이머예요. 다른 친구에게는 보이지 않아요.',
                style: TextStyle(fontSize: 12, color: SColors.muted)),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () => runAction(
                      context,
                      () => running ? store.stopTimer(studentId) : store.startTimer(studentId),
                    ),
                    icon: Icon(running ? Icons.pause : Icons.play_arrow),
                    label: Text(running ? '멈춤' : '시작'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      if (running) await runAction(context, () => store.stopTimer(studentId));
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('쉬고 와도 괜찮아요. 돌아오면 다시 시작을 눌러요.')),
                        );
                      }
                    },
                    icon: const Icon(Icons.coffee_outlined),
                    label: const Text('휴식'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            FilledButton.tonalIcon(
              style: FilledButton.styleFrom(backgroundColor: SColors.coralSoft, foregroundColor: SColors.coral),
              onPressed: openHelp != null ? null : () => _askHelp(context),
              icon: const Icon(Icons.support_outlined),
              label: Text(openHelp != null ? '도움 요청을 보냈어요' : '도움 요청'),
            ),
            if (openHelp != null) ...[
              const SizedBox(height: 8),
              InfoNote(
                isWorkingHours(now)
                    ? '${openHelp.kind.label} · 담당 선생님 확인을 기다리고 있어요. 다른 친구에게는 보이지 않아요.'
                    : '지금은 선생님 근무시간($workStartHour:00~$workEndHour:00)이 아니에요. 다음 근무시간에 확인해요.',
                icon: Icons.support_outlined,
              ),
            ],
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () => _submit(context),
              icon: const Icon(Icons.upload_file_outlined),
              label: const Text('결과 남기기'),
            ),
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: () async {
                final done = await runAction(context, () async {
                  await store.leave(studentId);
                  return true;
                });
                if (done == true && context.mounted) Navigator.of(context).pop();
              },
              icon: const Icon(Icons.logout),
              label: Text(space == Space.studyCafe ? '자습실 나가기' : '수업 나가기'),
            ),
            const SizedBox(height: 4),
            const InfoNote('빈 자리를 누르면 자리를 옮길 수 있어요. 다른 친구에게는 내 이름·타이머·상태가 보이지 않아요.'),
            if (space == Space.studyCafe) ...[
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: AspectRatio(
                  aspectRatio: 4 / 3,
                  child: Image.asset(studyDeskPhoto, fit: BoxFit.cover, semanticLabel: '수오재 개인 자습 책상'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _askHelp(BuildContext context) async {
    final store = StoreScope.read(context);
    final kind = await showModalBottomSheet<HelpKind>(
      context: context,
      showDragHandle: true,
      builder: (c) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Text('어떤 도움이 필요해요? 담당 선생님께만 전달돼요.', style: TextStyle(fontWeight: FontWeight.w600)),
            ),
            for (final k in HelpKind.values)
              ListTile(
                leading: const Icon(Icons.chat_bubble_outline),
                title: Text(k.label),
                onTap: () => Navigator.pop(c, k),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (kind == null || !context.mounted) return;
    await runAction(
      context,
      () => store.requestHelp(studentId, space, kind),
      success: '도움 요청을 보냈어요.',
    );
  }

  Future<void> _submit(BuildContext context) async {
    final store = StoreScope.read(context);
    final result = await showModalBottomSheet<(String, String)>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (c) => _SubmitSheet(space: space),
    );
    if (result == null || !context.mounted) return;
    await runAction(
      context,
      () => store.submit(studentId, space, result.$1, result.$2),
      success: '결과를 남겼어요. 선생님이 확인하면 나의 방에 반영돼요.',
    );
  }
}

class _SubmitSheet extends StatefulWidget {
  const _SubmitSheet({required this.space});

  final Space space;

  @override
  State<_SubmitSheet> createState() => _SubmitSheetState();
}

class _SubmitSheetState extends State<_SubmitSheet> {
  final _title = TextEditingController();
  final _note = TextEditingController();

  @override
  void dispose() {
    _title.dispose();
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('${widget.space.short} 결과 남기기', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          TextField(
            controller: _title,
            maxLength: 40,
            decoration: const InputDecoration(labelText: '무엇을 했나요?', hintText: '예: 수열 기본 문제 20개', border: OutlineInputBorder()),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _note,
            maxLength: 200,
            maxLines: 3,
            decoration: const InputDecoration(labelText: '짧은 설명 (선택)', border: OutlineInputBorder()),
          ),
          const SizedBox(height: 8),
          const Text('사진·파일 첨부는 다음 단계(T-006)에서 추가해요.', style: TextStyle(fontSize: 12, color: SColors.muted)),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: () {
              if (_title.text.trim().isEmpty) return;
              Navigator.pop(context, (_title.text, _note.text));
            },
            child: const Text('남기기'),
          ),
        ],
      ),
    );
  }
}
