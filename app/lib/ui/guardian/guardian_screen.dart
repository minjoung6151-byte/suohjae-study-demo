import 'package:material_ui/material_ui.dart';

import '../../domain/models.dart';
import '../../domain/views.dart';
import '../scope.dart';
import '../theme.dart';

/// 학부모 화면: 실시간 감시가 아니라 선생님이 확인한 주간 성장 요약(D-008, D-012).
class GuardianScreen extends StatefulWidget {
  const GuardianScreen({super.key, required this.guardianId});

  final String guardianId;

  @override
  State<GuardianScreen> createState() => _GuardianScreenState();
}

class _GuardianScreenState extends State<GuardianScreen> {
  String? _childId;
  final _logged = <String>{};

  static const topics = ['학습 계획 상담', '생활·마음 상담', '수업 관련 문의'];

  void _logView(String childId) {
    if (_logged.contains(childId)) return;
    _logged.add(childId);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      runAction(context, () => StoreScope.read(context).logGuardianView(widget.guardianId, childId));
    });
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final s = store.state;
    final g = s.guardian(widget.guardianId);
    final childId = _childId ?? g.childIds.first;
    _logView(childId);
    final summary = weeklySummary(s, widget.guardianId, childId, store.now());
    final counsels = s.counsels
        .where((c) => c.guardianId == widget.guardianId && c.studentId == childId)
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    return Scaffold(
      appBar: AppBar(
        title: const Text('이번 주 성장 요약'),
        actions: [
          IconButton(tooltip: '처음 화면으로', onPressed: () => goHome(context), icon: const Icon(Icons.logout)),
        ],
      ),
      body: Column(
        children: [
          const StoreNotice(),
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                  children: [
                    if (g.childIds.length > 1)
                      SegmentedButton<String>(
                        segments: [
                          for (final id in g.childIds) ButtonSegment(value: id, label: Text(s.student(id).name)),
                        ],
                        selected: {childId},
                        onSelectionChanged: (v) => setState(() => _childId = v.first),
                      ),
                    Text(
                      '${summary.studentName} · ${summary.from.month}/${summary.from.day} ~ ${summary.to.month}/${summary.to.day}',
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 10),
                    const InfoNote(
                      '이 화면에는 선생님이 확인한 결과와 피드백만 보여요. 실시간 위치·접속·교실 입장·타이머·오늘의 상태·나의 방은 '
                      '아이의 사생활을 지키기 위해 보여 드리지 않아요.',
                      icon: Icons.shield_outlined,
                    ),
                    const SizedBox(height: 14),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            const Icon(Icons.verified_outlined, color: SColors.forest, size: 32),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                '이번 주 선생님이 확인한 결과물 ${summary.items.length}개',
                                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SectionTitle('확인된 결과와 피드백'),
                    if (summary.items.isEmpty)
                      const InfoNote('이번 주에 선생님이 확인한 결과물이 아직 없어요. 확인되면 여기에 모여요.')
                    else
                      for (final item in summary.items)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Card(
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(item.reason, style: const TextStyle(fontWeight: FontWeight.w600)),
                                  if (item.feedback != null) ...[
                                    const SizedBox(height: 6),
                                    Text('“${item.feedback}”', style: const TextStyle(color: SColors.forestDark)),
                                  ],
                                  const SizedBox(height: 6),
                                  Text(
                                    '${item.teacherName ?? '선생님'} · ${mdhm(item.at)}',
                                    style: const TextStyle(fontSize: 12, color: SColors.muted),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                    const SectionTitle('상담 요청'),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final t in topics)
                          ActionChip(
                            avatar: const Icon(Icons.event_note_outlined, size: 18),
                            label: Text(t),
                            onPressed: () => runAction(
                              context,
                              () => store.requestCounsel(widget.guardianId, childId, t),
                              success: '상담 요청을 보냈어요. 학원에서 연락드릴게요.',
                            ),
                          ),
                      ],
                    ),
                    if (counsels.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Card(
                        child: Column(
                          children: [
                            for (final c in counsels)
                              ListTile(
                                dense: true,
                                title: Text(c.topic),
                                subtitle: Text(mdhm(c.createdAt)),
                                trailing: Text(c.status == CounselStatus.done ? '처리 완료' : '요청됨'),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
