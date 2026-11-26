import 'models.dart';

/// 체험용 합성 데이터. 실제 학생·교사·보호자 정보가 아니다.
/// 기존 운영 시스템(yeolka-note, suohjae-core)의 데이터를 읽거나 복사하지 않는다(D-001, D-009).
AppState buildSeed(DateTime now) {
  final s = AppState.empty();
  const cafe = Space.studyCafe;

  s.staff.addAll([
    Staff(id: 't-cafe', name: '이도윤 매니저', spaces: {cafe}),
    Staff(id: 't-kor', name: '한서연 선생님', spaces: {Space.korean}),
    Staff(id: 't-eng', name: '박준호 선생님', spaces: {Space.english}),
    Staff(id: 't-math', name: '최유진 선생님', spaces: {Space.math}),
    Staff(id: 't-soc', name: '정민재 선생님', spaces: {Space.social}),
    Staff(id: 't-sci', name: '윤하린 선생님', spaces: {Space.science}),
    Staff(id: 'a-1', name: '원장 (관리자)', spaces: {}, isAdmin: true),
  ]);

  s.students.addAll([
    Student(
      id: 's-1',
      name: '김하늘',
      grade: '고1',
      enrolled: {cafe, Space.korean, Space.english, Space.math},
      avatar: const Avatar(skin: 1, hairStyle: 1, hairColor: 0, outfit: 2, accessory: 2, expression: 0),
    ),
    Student(
      id: 's-2',
      name: '이바다',
      grade: '중3',
      enrolled: {cafe, Space.english, Space.science},
      avatar: const Avatar(skin: 2, hairStyle: 0, hairColor: 1, outfit: 0, accessory: 1, expression: 1),
    ),
    Student(
      id: 's-3',
      name: '박솔',
      grade: '고2',
      enrolled: {cafe, Space.korean, Space.social},
      avatar: const Avatar(skin: 0, hairStyle: 2, hairColor: 3, outfit: 4, accessory: 4, expression: 2),
    ),
    Student(
      id: 's-4',
      name: '최별',
      grade: '고1',
      enrolled: {cafe, Space.english, Space.math, Space.science},
      avatar: const Avatar(skin: 3, hairStyle: 3, hairColor: 2, outfit: 5, accessory: 3, expression: 3),
    ),
    Student(
      id: 's-5',
      name: '정이음',
      grade: '중2',
      enrolled: {cafe, Space.korean, Space.math},
      avatar: const Avatar(skin: 1, hairStyle: 4, hairColor: 4, outfit: 1, accessory: 0, expression: 0),
    ),
    Student(
      id: 's-6',
      name: '강노을',
      grade: '고2',
      enrolled: {cafe, Space.english, Space.social, Space.science},
      avatar: const Avatar(skin: 4, hairStyle: 1, hairColor: 5, outfit: 3, accessory: 5, expression: 1),
    ),
    Student(
      id: 's-7',
      name: '윤가람',
      grade: '고3',
      enrolled: {cafe, Space.korean, Space.math, Space.science},
      avatar: const Avatar(skin: 2, hairStyle: 0, hairColor: 0, outfit: 6, accessory: 0, expression: 2, showInClass: false),
    ),
    Student(
      id: 's-8',
      name: '서다온',
      grade: '중3',
      enrolled: {cafe, Space.english, Space.math},
      avatar: const Avatar(skin: 0, hairStyle: 2, hairColor: 1, outfit: 2, accessory: 1, expression: 0),
    ),
  ]);

  s.guardians.addAll([
    Guardian(id: 'g-1', name: '김하늘 보호자', childIds: ['s-1']),
    Guardian(id: 'g-2', name: '이바다 보호자', childIds: ['s-2']),
  ]);

  // 다른 학생들이 이미 교실에 들어와 있는 상태(익명으로만 보인다).
  final entered = now.subtract(const Duration(minutes: 20));
  void seatIn(String sid, Space space, int seat) {
    s.checkIns.add(CheckIn(
      id: s.nextId('ci'),
      studentId: sid,
      space: space,
      seat: seat,
      enteredAt: entered,
    ));
  }

  seatIn('s-2', Space.english, 2);
  seatIn('s-6', Space.english, 7);
  seatIn('s-4', Space.math, 5);
  seatIn('s-8', Space.math, 0);
  seatIn('s-3', Space.korean, 4);
  seatIn('s-5', Space.korean, 9);
  seatIn('s-7', cafe, 3);

  // 김하늘의 확인된 성장 기록.
  final kor = Submission(
    id: s.nextId('sub'),
    studentId: 's-1',
    space: Space.korean,
    title: '현대시 화자 정리',
    note: '화자의 정서 변화를 표로 정리했어요.',
    createdAt: now.subtract(const Duration(days: 3)),
    status: SubmissionStatus.confirmed,
    feedback: '정서 변화의 근거를 시어에서 잘 찾았어요.',
    confirmedBy: 't-kor',
    confirmedAt: now.subtract(const Duration(days: 2)),
  );
  final math = Submission(
    id: s.nextId('sub'),
    studentId: 's-1',
    space: Space.math,
    title: '이차함수 오답 다시 풀기',
    note: '틀린 3문제의 이유를 적고 다시 풀었어요.',
    createdAt: now.subtract(const Duration(days: 1)),
    status: SubmissionStatus.confirmed,
    feedback: '틀린 이유를 스스로 찾은 점이 좋아요.',
    confirmedBy: 't-math',
    confirmedAt: now.subtract(const Duration(hours: 20)),
  );
  s.submissions.addAll([kor, math]);
  for (final sub in [kor, math]) {
    s.growth.add(GrowthEvent(
      id: s.nextId('g'),
      studentId: sub.studentId,
      kind: GrowthKind.confirmedWork,
      reason: confirmedReason(sub),
      createdAt: sub.confirmedAt!,
      space: sub.space,
      sourceId: sub.id,
    ));
  }
  s.growth.add(GrowthEvent(
    id: s.nextId('g'),
    studentId: 's-1',
    kind: GrowthKind.selfRecord,
    reason: SelfRecordKind.restarted.label,
    createdAt: now.subtract(const Duration(days: 2, hours: 3)),
  ));

  // 선생님 확인을 기다리는 결과물.
  s.submissions.addAll([
    Submission(
      id: s.nextId('sub'),
      studentId: 's-3',
      space: Space.korean,
      title: '고전시가 핵심 정리',
      note: '시어의 의미를 세 가지로 나눠 정리했어요.',
      createdAt: now.subtract(const Duration(minutes: 40)),
    ),
    Submission(
      id: s.nextId('sub'),
      studentId: 's-4',
      space: Space.math,
      title: '수열 기본 문제 20개',
      note: '17개 맞았고, 틀린 3개는 표시했어요.',
      createdAt: now.subtract(const Duration(minutes: 25)),
    ),
  ]);

  // 학생이 직접 보낸 도움 요청.
  final helpAt = now.subtract(const Duration(minutes: 4));
  s.helpRequests.add(HelpRequest(
    id: s.nextId('help'),
    studentId: 's-5',
    space: Space.korean,
    kind: HelpKind.concept,
    createdAt: helpAt,
    assigneeId: 't-kor',
    assignedAt: helpAt,
  ));

  // 학생이 선생님 공유를 직접 켠 오늘의 상태.
  s.statuses.add(DailyStatus(
    studentId: 's-3',
    day: dayKey(now),
    mood: DailyMood.tired,
    shareWithTeacher: true,
  ));

  return s;
}

String confirmedReason(Submission sub) =>
    '${sub.space.short} 결과물 「${sub.title}」을 선생님이 확인했어요';

String dayKey(DateTime t) =>
    '${t.year}-${t.month.toString().padLeft(2, '0')}-${t.day.toString().padLeft(2, '0')}';
