import 'package:material_ui/material_ui.dart';

import '../../domain/models.dart';
import '../scope.dart';
import '../theme.dart';

/// 내 기록: 결과물, 도움 요청, 입장(출석 선언). 본인 것만 보인다.
class RecordsScreen extends StatelessWidget {
  const RecordsScreen({super.key, required this.studentId});

  final String studentId;

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context).state;
    final subs = s.submissions.where((x) => x.studentId == studentId).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final helps = s.helpRequests.where((x) => x.studentId == studentId).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final checkIns = s.checkIns.where((x) => x.studentId == studentId).toList()
      ..sort((a, b) => b.enteredAt.compareTo(a.enteredAt));

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
      children: [
        const SectionTitle('내가 남긴 결과'),
        if (subs.isEmpty)
          const InfoNote('교실에서 ‘결과 남기기’를 누르면 여기에 쌓여요.')
        else
          for (final x in subs)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Card(
                child: ListTile(
                  title: Text('${x.space.short} · ${x.title}'),
                  subtitle: Text(x.status == SubmissionStatus.confirmed
                      ? '선생님 확인${x.feedback != null ? ' · “${x.feedback}”' : ''}'
                      : '확인 대기 · ${mdhm(x.createdAt)}'),
                  trailing: Icon(
                    x.status == SubmissionStatus.confirmed ? Icons.verified_outlined : Icons.hourglass_empty,
                    color: x.status == SubmissionStatus.confirmed ? SColors.forest : SColors.muted,
                  ),
                ),
              ),
            ),
        const SectionTitle('도움 요청'),
        if (helps.isEmpty)
          const InfoNote('아직 보낸 도움 요청이 없어요.')
        else
          Card(
            child: Column(
              children: [
                for (final r in helps)
                  ListTile(
                    leading: const Icon(Icons.support_outlined),
                    title: Text('${r.space.short} · ${r.kind.label}'),
                    subtitle: Text(r.status == HelpStatus.resolved
                        ? '선생님이 확인했어요 · ${mdhm(r.resolvedAt!)}'
                        : '확인 기다리는 중 · ${mdhm(r.createdAt)}'),
                  ),
              ],
            ),
          ),
        const SectionTitle('수업 입장 기록'),
        const InfoNote('내가 직접 남긴 입장 선언이에요. 학원 출결 시스템과는 연결되어 있지 않아요(미연동).'),
        const SizedBox(height: 8),
        if (checkIns.isNotEmpty)
          Card(
            child: Column(
              children: [
                for (final c in checkIns.take(15))
                  ListTile(
                    dense: true,
                    leading: Icon(spaceIcon(c.space), color: spaceAccent(c.space)),
                    title: Text(c.space.label),
                    subtitle: Text('${mdhm(c.enteredAt)} 입장${c.leftAt != null ? ' · ${hhmm(c.leftAt!)} 나감' : ''}'),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}
