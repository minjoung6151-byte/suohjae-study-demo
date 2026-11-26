import 'package:material_ui/material_ui.dart';

import '../../domain/models.dart';
import '../../domain/views.dart';
import '../scope.dart';
import '../theme.dart';

/// 학원 화면. 학생을 관찰하는 관제판이 아니라, 학생이 보낸 도움 요청과
/// 결과물을 먼저 처리하는 화면이다(설계 5.2, 8절).
class AcademyShell extends StatefulWidget {
  const AcademyShell({super.key, required this.staffId});

  final String staffId;

  @override
  State<AcademyShell> createState() => _AcademyShellState();
}

class _AcademyShellState extends State<AcademyShell> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final s = store.state;
    final me = s.staffMember(widget.staffId);
    final helpCount = helpQueueFor(s, widget.staffId, store.now()).length;
    final subCount = waitingSubmissionsFor(s, widget.staffId).length;

    final tabs = <(String, IconData, Widget, int)>[
      ('도움 요청', Icons.support_outlined, _HelpQueue(staffId: widget.staffId), helpCount),
      if (me.spaces.isNotEmpty) ('결과 확인', Icons.fact_check_outlined, _Submissions(staffId: widget.staffId), subCount),
      if (me.spaces.isNotEmpty) ('수업 입장', Icons.meeting_room_outlined, _Roster(staffId: widget.staffId), 0),
      if (me.isAdmin) ('운영 관리', Icons.admin_panel_settings_outlined, _Admin(staffId: widget.staffId), 0),
    ];
    final tab = _tab.clamp(0, tabs.length - 1);

    Widget icon((String, IconData, Widget, int) t) =>
        t.$4 > 0 ? Badge(label: Text('${t.$4}'), child: Icon(t.$2)) : Icon(t.$2);

    return LayoutBuilder(builder: (context, cons) {
      final wide = cons.maxWidth >= 840;
      final body = Column(
        children: [
          const StoreNotice(),
          Expanded(child: tabs[tab].$3),
        ],
      );
      return Scaffold(
        appBar: AppBar(
          title: Text(me.isAdmin ? '학원 운영' : '${me.name} · ${me.spaces.map((e) => e.short).join(', ')}'),
          actions: [
            IconButton(tooltip: '처음 화면으로', onPressed: () => goHome(context), icon: const Icon(Icons.logout)),
          ],
        ),
        body: wide
            ? Row(
                children: [
                  NavigationRail(
                    selectedIndex: tab,
                    labelType: NavigationRailLabelType.all,
                    onDestinationSelected: (i) => setState(() => _tab = i),
                    destinations: [
                      for (final t in tabs) NavigationRailDestination(icon: icon(t), label: Text(t.$1)),
                    ],
                  ),
                  const VerticalDivider(width: 1),
                  Expanded(child: body),
                ],
              )
            : body,
        bottomNavigationBar: wide || tabs.length < 2
            ? null
            : NavigationBar(
                selectedIndex: tab,
                onDestinationSelected: (i) => setState(() => _tab = i),
                destinations: [
                  for (final t in tabs) NavigationDestination(icon: icon(t), label: t.$1),
                ],
              ),
      );
    });
  }
}

class _Page extends StatelessWidget {
  const _Page({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 820),
        child: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 32), children: children),
      ),
    );
  }
}

class _HelpQueue extends StatelessWidget {
  const _HelpQueue({required this.staffId});

  final String staffId;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final s = store.state;
    final now = store.now();
    final items = helpQueueFor(s, staffId, now);
    final me = s.staffMember(staffId);
    return _Page(children: [
      const SectionTitle('지금 처리할 도움 요청'),
      const InfoNote('학생이 직접 보낸 도움 요청만 보여요. 컨디션·접속·타이머로 자동 경보를 만들지 않아요. '
          '근무시간에 10분 동안 처리되지 않으면 관리자에게 넘어가요(체험 기본값).'),
      const SizedBox(height: 12),
      if (!isWorkingHours(now))
        const Padding(
          padding: EdgeInsets.only(bottom: 12),
          child: InfoNote('지금은 근무시간이 아니에요. 학생에게는 다음 근무시간에 확인한다고 안내되고 있어요.', icon: Icons.nightlight_outlined),
        ),
      if (items.isEmpty)
        const InfoNote('처리할 도움 요청이 없어요.', icon: Icons.check_circle_outline)
      else
        for (final item in items)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(spaceIcon(item.request.space), color: spaceAccent(item.request.space)),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text('${item.studentName} · ${item.request.space.short}',
                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                        ),
                        if (item.overdue)
                          const Chip(
                            label: Text('재배정 시간 지남'),
                            backgroundColor: SColors.coralSoft,
                            side: BorderSide.none,
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(item.request.kind.label),
                    Text('기다린 시간 ${item.waited.inMinutes}분${item.request.history.length > 1 ? ' · 넘겨받은 요청' : ''}',
                        style: const TextStyle(color: SColors.muted, fontSize: 13)),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        FilledButton.icon(
                          onPressed: () => runAction(context, () => store.resolveHelp(staffId, item.request.id), success: '해결로 표시했어요.'),
                          icon: const Icon(Icons.check),
                          label: const Text('해결했어요'),
                        ),
                        if (!me.isAdmin)
                          OutlinedButton.icon(
                            onPressed: () async {
                              final moved = await runAction(context, () => store.reassignHelp(staffId, item.request.id));
                              if (moved == false && context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('넘길 수 있는 담당자가 없어요.')));
                              }
                            },
                            icon: const Icon(Icons.forward),
                            label: const Text('다른 담당자에게 넘기기'),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
    ]);
  }
}

class _Submissions extends StatelessWidget {
  const _Submissions({required this.staffId});

  final String staffId;

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context).state;
    final items = waitingSubmissionsFor(s, staffId);
    return _Page(children: [
      const SectionTitle('확인을 기다리는 결과물'),
      const InfoNote('‘확인’만 눌러도 돼요. 짧은 문장을 고르거나 한 줄을 덧붙일 수 있어요. 확인한 결과물은 학생의 나의 방과 보호자 주간 요약에 반영돼요.'),
      const SizedBox(height: 12),
      if (items.isEmpty)
        const InfoNote('확인할 결과물이 없어요.', icon: Icons.check_circle_outline)
      else
        for (final sub in items)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _SubmissionCard(key: ValueKey(sub.id), staffId: staffId, sub: sub, studentName: s.student(sub.studentId).name),
          ),
    ]);
  }
}

class _SubmissionCard extends StatefulWidget {
  const _SubmissionCard({
    super.key,
    required this.staffId,
    required this.sub,
    required this.studentName,
  });

  final String staffId;
  final Submission sub;
  final String studentName;

  @override
  State<_SubmissionCard> createState() => _SubmissionCardState();
}

class _SubmissionCardState extends State<_SubmissionCard> {
  static const templates = ['잘 정리했어요', '꾸준함이 보여요', '틀린 이유를 잘 찾았어요', '다음엔 근거도 적어 봐요'];
  final _line = TextEditingController();

  @override
  void dispose() {
    _line.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.read(context);
    final sub = widget.sub;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${widget.studentName} · ${sub.space.short}', style: const TextStyle(color: SColors.muted, fontSize: 13)),
            const SizedBox(height: 4),
            Text(sub.title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            if (sub.note.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(sub.note),
            ],
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final t in templates)
                  ActionChip(label: Text(t), onPressed: () => setState(() => _line.text = t)),
              ],
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _line,
              maxLength: 80,
              decoration: const InputDecoration(
                isDense: true,
                labelText: '한 줄 피드백 (선택)',
                border: OutlineInputBorder(),
              ),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton.icon(
                onPressed: () => runAction(
                  context,
                  () => store.confirmSubmission(widget.staffId, sub.id, feedback: _line.text),
                  success: '확인했어요. 학생의 방에 반영돼요.',
                ),
                icon: const Icon(Icons.verified_outlined),
                label: const Text('확인'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Roster extends StatelessWidget {
  const _Roster({required this.staffId});

  final String staffId;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final s = store.state;
    final now = store.now();
    final roster = rosterFor(s, staffId, now);
    final statuses = sharedStatusesFor(s, staffId, now);
    return _Page(children: [
      const SectionTitle('내 수업 입장 현황'),
      const InfoNote('학생이 직접 남긴 입장 선언이에요. 실제 출결은 미연동이라 여기서 출결을 다시 입력하지 않아요. '
          '타이머 시간과 순위는 보여주지 않아요.'),
      const SizedBox(height: 12),
      for (final entry in roster.entries) ...[
        Card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ListTile(
                leading: Icon(spaceIcon(entry.key), color: spaceAccent(entry.key)),
                title: Text(entry.key.label, style: const TextStyle(fontWeight: FontWeight.w700)),
                trailing: Text('입장 선언 ${entry.value.length}명'),
              ),
              if (entry.value.isEmpty)
                const Padding(
                  padding: EdgeInsets.fromLTRB(16, 0, 16, 14),
                  child: Text('아직 들어온 학생이 없어요.', style: TextStyle(color: SColors.muted)),
                )
              else
                for (final r in entry.value)
                  ListTile(
                    dense: true,
                    title: Text(r.studentName),
                    subtitle: Text('${r.seat + 1}번 자리 · ${hhmm(r.enteredAt)} 입장'),
                  ),
            ],
          ),
        ),
        const SizedBox(height: 10),
      ],
      const SectionTitle('학생이 공유한 오늘의 상태'),
      const InfoNote('학생이 직접 공유를 켠 경우에만 보여요. 평가·우선순위·순위에 쓰지 않아요.'),
      const SizedBox(height: 8),
      if (statuses.isEmpty)
        const Text('공유된 상태가 없어요.', style: TextStyle(color: SColors.muted))
      else
        Card(
          child: Column(
            children: [
              for (final x in statuses)
                ListTile(dense: true, title: Text(x.studentName), trailing: Text(x.mood.label)),
            ],
          ),
        ),
    ]);
  }
}

class _Admin extends StatelessWidget {
  const _Admin({required this.staffId});

  final String staffId;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final s = store.state;
    final counsels = s.counsels.reversed.toList();
    final audit = s.audit.reversed.take(40).toList();
    return _Page(children: [
      const InfoNote('관리자 화면은 계정·담당·운영 설정을 위한 곳이에요. 학생의 결과물·오늘 상태·입장 현황은 담당 선생님 권한으로만 봐요.'),
      SectionTitle('전체 미처리 도움 요청 ${openHelpCountAll(s)}건'),
      const Text('개별 내용은 담당 선생님이 처리하고, 기한이 지나 넘어온 요청만 ‘도움 요청’ 탭에 보여요.', style: TextStyle(color: SColors.muted)),
      const SectionTitle('학생과 수강 공간'),
      Card(
        child: Column(
          children: [
            for (final st in s.students)
              ListTile(
                dense: true,
                title: Text('${st.name} · ${st.grade}'),
                subtitle: Text(st.enrolled.map((e) => e.short).join(', ')),
              ),
          ],
        ),
      ),
      const SectionTitle('선생님과 담당'),
      Card(
        child: Column(
          children: [
            for (final x in s.staff)
              ListTile(
                dense: true,
                title: Text(x.name),
                subtitle: Text(x.isAdmin ? '관리자' : x.spaces.map((e) => e.label).join(', ')),
              ),
          ],
        ),
      ),
      const SectionTitle('보호자 상담 요청'),
      if (counsels.isEmpty)
        const Text('상담 요청이 없어요.', style: TextStyle(color: SColors.muted))
      else
        Card(
          child: Column(
            children: [
              for (final c in counsels)
                ListTile(
                  dense: true,
                  title: Text('${s.guardian(c.guardianId).name} · ${c.topic}'),
                  subtitle: Text(mdhm(c.createdAt)),
                  trailing: c.status == CounselStatus.done
                      ? const Text('처리 완료')
                      : TextButton(
                          onPressed: () => runAction(context, () => store.finishCounsel(staffId, c.id)),
                          child: const Text('처리 완료로'),
                        ),
                ),
            ],
          ),
        ),
      const SectionTitle('접근·변경 기록'),
      if (audit.isEmpty)
        const Text('기록이 없어요.', style: TextStyle(color: SColors.muted))
      else
        Card(
          child: Column(
            children: [
              for (final a in audit)
                ListTile(
                  dense: true,
                  title: Text('${a.action} · ${a.detail}'),
                  subtitle: Text('${mdhm(a.at)} · ${_actor(s, a.actorId)}'),
                ),
            ],
          ),
        ),
    ]);
  }

  String _actor(AppState s, String id) {
    if (id == 'system') return '자동';
    for (final x in s.staff) {
      if (x.id == id) return x.name;
    }
    for (final g in s.guardians) {
      if (g.id == id) return g.name;
    }
    for (final st in s.students) {
      if (st.id == id) return st.name;
    }
    return id;
  }
}
