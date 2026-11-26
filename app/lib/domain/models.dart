// 수오재 스토리 도메인 모델.
//
// 상태 의미 분리 원칙(설계 문서 7절)을 그대로 따른다.
// - CheckIn: 학생이 직접 남긴 수업 입장(출석) 선언. 실제 학원 출결과 다르다.
// - StudySession: 학생이 직접 켜고 끈 타이머. 실제 집중 시간이 아니다.
// - DailyStatus: 오늘의 상태. 기본은 본인만 보며 평가에 쓰지 않는다.
// - GrowthEvent: 나의 방을 바꾸는 유일한 근거.

enum Space {
  studyCafe('수오재 스터디카페', '스터디카페', 16),
  korean('국어 교실', '국어', 12),
  english('영어 교실', '영어', 12),
  math('수학 교실', '수학', 12),
  social('사회 교실', '사회', 12),
  science('과학 교실', '과학', 12);

  const Space(this.label, this.short, this.seatCount);

  final String label;
  final String short;
  final int seatCount;

  bool get isClass => this != Space.studyCafe;
}

enum DailyMood {
  bright('기운 있어요'),
  steady('잔잔해요'),
  tired('조금 지쳤어요'),
  heavy('마음이 무거워요'),
  unsure('잘 모르겠어요');

  const DailyMood(this.label);
  final String label;
}

enum HelpKind {
  concept('개념이 막혔어요'),
  problem('문제 풀이가 막혔어요'),
  plan('계획을 같이 세우고 싶어요'),
  talk('잠깐 이야기하고 싶어요');

  const HelpKind(this.label);
  final String label;
}

enum HelpStatus { open, resolved }

enum SubmissionStatus { waiting, confirmed }

/// D-012: 성장 이벤트는 두 종류뿐이다.
enum GrowthKind { confirmedWork, selfRecord }

enum SelfRecordKind {
  restarted('멈췄다가 다시 시작했어요'),
  rested('충분히 쉬고 돌아왔어요'),
  smallGoal('작은 목표 하나를 끝냈어요'),
  askedHelp('용기 내서 도움을 요청했어요');

  const SelfRecordKind(this.label);
  final String label;
}

enum CounselStatus { requested, done }

DateTime? _dt(Object? v) => v == null ? null : DateTime.parse(v as String);
String? _iso(DateTime? t) => t?.toIso8601String();
Map<String, dynamic> _map(Object? v) => Map<String, dynamic>.from(v as Map);

/// 학생이 무료로 꾸미는 캐릭터. 공부시간·점수·결제와 연결하지 않는다.
class Avatar {
  const Avatar({
    this.skin = 1,
    this.hairStyle = 0,
    this.hairColor = 0,
    this.outfit = 0,
    this.accessory = 0,
    this.expression = 0,
    this.showInClass = true,
  });

  static const skinCount = 5;
  static const hairStyleCount = 5;
  static const hairColorCount = 6;
  static const outfitCount = 7;
  static const accessoryCount = 6;
  static const expressionCount = 4;

  final int skin;
  final int hairStyle;
  final int hairColor;
  final int outfit;
  final int accessory;
  final int expression;

  /// 끄면 교실에서는 기본 실루엣으로 보인다. 어느 쪽이든 이름은 보이지 않는다.
  final bool showInClass;

  Avatar copyWith({
    int? skin,
    int? hairStyle,
    int? hairColor,
    int? outfit,
    int? accessory,
    int? expression,
    bool? showInClass,
  }) {
    return Avatar(
      skin: skin ?? this.skin,
      hairStyle: hairStyle ?? this.hairStyle,
      hairColor: hairColor ?? this.hairColor,
      outfit: outfit ?? this.outfit,
      accessory: accessory ?? this.accessory,
      expression: expression ?? this.expression,
      showInClass: showInClass ?? this.showInClass,
    );
  }

  Map<String, dynamic> toJson() => {
        'skin': skin,
        'hairStyle': hairStyle,
        'hairColor': hairColor,
        'outfit': outfit,
        'accessory': accessory,
        'expression': expression,
        'showInClass': showInClass,
      };

  factory Avatar.fromJson(Map<String, dynamic> j) => Avatar(
        skin: j['skin'] as int? ?? 1,
        hairStyle: j['hairStyle'] as int? ?? 0,
        hairColor: j['hairColor'] as int? ?? 0,
        outfit: j['outfit'] as int? ?? 0,
        accessory: j['accessory'] as int? ?? 0,
        expression: j['expression'] as int? ?? 0,
        showInClass: j['showInClass'] as bool? ?? true,
      );
}

class Student {
  Student({
    required this.id,
    required this.name,
    required this.grade,
    required this.enrolled,
    this.avatar = const Avatar(),
    this.wallpaper = 0,
  });

  final String id;
  final String name;
  final String grade;

  /// 들어갈 수 있는 공간. 스터디카페는 모든 학생이 이용한다.
  final Set<Space> enrolled;
  Avatar avatar;
  int wallpaper;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'grade': grade,
        'enrolled': enrolled.map((e) => e.name).toList(),
        'avatar': avatar.toJson(),
        'wallpaper': wallpaper,
      };

  factory Student.fromJson(Map<String, dynamic> j) => Student(
        id: j['id'] as String,
        name: j['name'] as String,
        grade: j['grade'] as String,
        enrolled: (j['enrolled'] as List)
            .map((e) => Space.values.byName(e as String))
            .toSet(),
        avatar: Avatar.fromJson(_map(j['avatar'])),
        wallpaper: j['wallpaper'] as int? ?? 0,
      );
}

class Staff {
  Staff({
    required this.id,
    required this.name,
    required this.spaces,
    this.isAdmin = false,
  });

  final String id;
  final String name;
  final Set<Space> spaces;
  final bool isAdmin;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'spaces': spaces.map((e) => e.name).toList(),
        'isAdmin': isAdmin,
      };

  factory Staff.fromJson(Map<String, dynamic> j) => Staff(
        id: j['id'] as String,
        name: j['name'] as String,
        spaces: (j['spaces'] as List)
            .map((e) => Space.values.byName(e as String))
            .toSet(),
        isAdmin: j['isAdmin'] as bool? ?? false,
      );
}

class Guardian {
  Guardian({required this.id, required this.name, required this.childIds});

  final String id;
  final String name;
  final List<String> childIds;

  Map<String, dynamic> toJson() =>
      {'id': id, 'name': name, 'childIds': childIds};

  factory Guardian.fromJson(Map<String, dynamic> j) => Guardian(
        id: j['id'] as String,
        name: j['name'] as String,
        childIds: (j['childIds'] as List).cast<String>(),
      );
}

/// 학생이 직접 남긴 수업 입장(출석) 선언. 실제 출결 시스템과 연동하지 않는다(D-009).
class CheckIn {
  CheckIn({
    required this.id,
    required this.studentId,
    required this.space,
    required this.seat,
    required this.enteredAt,
    this.leftAt,
  });

  final String id;
  final String studentId;
  final Space space;
  int seat;
  final DateTime enteredAt;
  DateTime? leftAt;

  Map<String, dynamic> toJson() => {
        'id': id,
        'studentId': studentId,
        'space': space.name,
        'seat': seat,
        'enteredAt': _iso(enteredAt),
        'leftAt': _iso(leftAt),
      };

  factory CheckIn.fromJson(Map<String, dynamic> j) => CheckIn(
        id: j['id'] as String,
        studentId: j['studentId'] as String,
        space: Space.values.byName(j['space'] as String),
        seat: j['seat'] as int,
        enteredAt: _dt(j['enteredAt'])!,
        leftAt: _dt(j['leftAt']),
      );
}

/// 학생이 직접 시작·종료한 타이머. 실제 집중 시간으로 부르지 않는다.
class StudySession {
  StudySession({
    required this.id,
    required this.studentId,
    required this.space,
    required this.startedAt,
    this.endedAt,
  });

  final String id;
  final String studentId;
  final Space space;
  final DateTime startedAt;
  DateTime? endedAt;

  Map<String, dynamic> toJson() => {
        'id': id,
        'studentId': studentId,
        'space': space.name,
        'startedAt': _iso(startedAt),
        'endedAt': _iso(endedAt),
      };

  factory StudySession.fromJson(Map<String, dynamic> j) => StudySession(
        id: j['id'] as String,
        studentId: j['studentId'] as String,
        space: Space.values.byName(j['space'] as String),
        startedAt: _dt(j['startedAt'])!,
        endedAt: _dt(j['endedAt']),
      );
}

class HelpRequest {
  HelpRequest({
    required this.id,
    required this.studentId,
    required this.space,
    required this.kind,
    required this.createdAt,
    required this.assigneeId,
    required this.assignedAt,
    this.status = HelpStatus.open,
    this.resolvedAt,
    this.resolvedBy,
    List<String>? history,
  }) : history = history ?? [assigneeId];

  final String id;
  final String studentId;
  final Space space;
  final HelpKind kind;
  final DateTime createdAt;

  /// D-013: 재배정 후에는 현재 담당자만 처리한다.
  String assigneeId;
  DateTime assignedAt;
  HelpStatus status;
  DateTime? resolvedAt;
  String? resolvedBy;
  final List<String> history;

  Map<String, dynamic> toJson() => {
        'id': id,
        'studentId': studentId,
        'space': space.name,
        'kind': kind.name,
        'createdAt': _iso(createdAt),
        'assigneeId': assigneeId,
        'assignedAt': _iso(assignedAt),
        'status': status.name,
        'resolvedAt': _iso(resolvedAt),
        'resolvedBy': resolvedBy,
        'history': history,
      };

  factory HelpRequest.fromJson(Map<String, dynamic> j) => HelpRequest(
        id: j['id'] as String,
        studentId: j['studentId'] as String,
        space: Space.values.byName(j['space'] as String),
        kind: HelpKind.values.byName(j['kind'] as String),
        createdAt: _dt(j['createdAt'])!,
        assigneeId: j['assigneeId'] as String,
        assignedAt: _dt(j['assignedAt'])!,
        status: HelpStatus.values.byName(j['status'] as String),
        resolvedAt: _dt(j['resolvedAt']),
        resolvedBy: j['resolvedBy'] as String?,
        history: (j['history'] as List).cast<String>(),
      );
}

class Submission {
  Submission({
    required this.id,
    required this.studentId,
    required this.space,
    required this.title,
    required this.note,
    required this.createdAt,
    this.status = SubmissionStatus.waiting,
    this.feedback,
    this.confirmedBy,
    this.confirmedAt,
  });

  final String id;
  final String studentId;
  final Space space;
  final String title;
  final String note;
  final DateTime createdAt;
  SubmissionStatus status;
  String? feedback;
  String? confirmedBy;
  DateTime? confirmedAt;

  Map<String, dynamic> toJson() => {
        'id': id,
        'studentId': studentId,
        'space': space.name,
        'title': title,
        'note': note,
        'createdAt': _iso(createdAt),
        'status': status.name,
        'feedback': feedback,
        'confirmedBy': confirmedBy,
        'confirmedAt': _iso(confirmedAt),
      };

  factory Submission.fromJson(Map<String, dynamic> j) => Submission(
        id: j['id'] as String,
        studentId: j['studentId'] as String,
        space: Space.values.byName(j['space'] as String),
        title: j['title'] as String,
        note: j['note'] as String,
        createdAt: _dt(j['createdAt'])!,
        status: SubmissionStatus.values.byName(j['status'] as String),
        feedback: j['feedback'] as String?,
        confirmedBy: j['confirmedBy'] as String?,
        confirmedAt: _dt(j['confirmedAt']),
      );
}

class GrowthEvent {
  GrowthEvent({
    required this.id,
    required this.studentId,
    required this.kind,
    required this.reason,
    required this.createdAt,
    this.space,
    this.sourceId,
  });

  final String id;
  final String studentId;
  final GrowthKind kind;

  /// 학생이 읽을 수 있는 변화 이유.
  final String reason;
  final DateTime createdAt;
  final Space? space;
  final String? sourceId;

  Map<String, dynamic> toJson() => {
        'id': id,
        'studentId': studentId,
        'kind': kind.name,
        'reason': reason,
        'createdAt': _iso(createdAt),
        'space': space?.name,
        'sourceId': sourceId,
      };

  factory GrowthEvent.fromJson(Map<String, dynamic> j) => GrowthEvent(
        id: j['id'] as String,
        studentId: j['studentId'] as String,
        kind: GrowthKind.values.byName(j['kind'] as String),
        reason: j['reason'] as String,
        createdAt: _dt(j['createdAt'])!,
        space: j['space'] == null
            ? null
            : Space.values.byName(j['space'] as String),
        sourceId: j['sourceId'] as String?,
      );
}

class DailyStatus {
  DailyStatus({
    required this.studentId,
    required this.day,
    required this.mood,
    this.shareWithTeacher = false,
  });

  final String studentId;
  final String day;
  DailyMood mood;

  /// 기본값은 본인만 보기(D-006).
  bool shareWithTeacher;

  Map<String, dynamic> toJson() => {
        'studentId': studentId,
        'day': day,
        'mood': mood.name,
        'shareWithTeacher': shareWithTeacher,
      };

  factory DailyStatus.fromJson(Map<String, dynamic> j) => DailyStatus(
        studentId: j['studentId'] as String,
        day: j['day'] as String,
        mood: DailyMood.values.byName(j['mood'] as String),
        shareWithTeacher: j['shareWithTeacher'] as bool? ?? false,
      );
}

class AuditEntry {
  AuditEntry({
    required this.at,
    required this.actorId,
    required this.action,
    required this.detail,
  });

  final DateTime at;
  final String actorId;
  final String action;
  final String detail;

  Map<String, dynamic> toJson() => {
        'at': _iso(at),
        'actorId': actorId,
        'action': action,
        'detail': detail,
      };

  factory AuditEntry.fromJson(Map<String, dynamic> j) => AuditEntry(
        at: _dt(j['at'])!,
        actorId: j['actorId'] as String,
        action: j['action'] as String,
        detail: j['detail'] as String,
      );
}

class CounselRequest {
  CounselRequest({
    required this.id,
    required this.guardianId,
    required this.studentId,
    required this.topic,
    required this.createdAt,
    this.status = CounselStatus.requested,
  });

  final String id;
  final String guardianId;
  final String studentId;
  final String topic;
  final DateTime createdAt;
  CounselStatus status;

  Map<String, dynamic> toJson() => {
        'id': id,
        'guardianId': guardianId,
        'studentId': studentId,
        'topic': topic,
        'createdAt': _iso(createdAt),
        'status': status.name,
      };

  factory CounselRequest.fromJson(Map<String, dynamic> j) => CounselRequest(
        id: j['id'] as String,
        guardianId: j['guardianId'] as String,
        studentId: j['studentId'] as String,
        topic: j['topic'] as String,
        createdAt: _dt(j['createdAt'])!,
        status: CounselStatus.values.byName(j['status'] as String),
      );
}

class AppState {
  AppState({
    required this.students,
    required this.staff,
    required this.guardians,
    required this.checkIns,
    required this.sessions,
    required this.helpRequests,
    required this.submissions,
    required this.growth,
    required this.statuses,
    required this.audit,
    required this.counsels,
    this.seq = 0,
  });

  factory AppState.empty() => AppState(
        students: [],
        staff: [],
        guardians: [],
        checkIns: [],
        sessions: [],
        helpRequests: [],
        submissions: [],
        growth: [],
        statuses: [],
        audit: [],
        counsels: [],
      );

  static const schemaVersion = 1;

  final List<Student> students;
  final List<Staff> staff;
  final List<Guardian> guardians;
  final List<CheckIn> checkIns;
  final List<StudySession> sessions;
  final List<HelpRequest> helpRequests;
  final List<Submission> submissions;
  final List<GrowthEvent> growth;
  final List<DailyStatus> statuses;
  final List<AuditEntry> audit;
  final List<CounselRequest> counsels;
  int seq;

  String nextId(String prefix) => '$prefix-${++seq}';

  Student student(String id) => students.firstWhere((s) => s.id == id);
  Staff staffMember(String id) => staff.firstWhere((s) => s.id == id);
  Guardian guardian(String id) => guardians.firstWhere((g) => g.id == id);

  Map<String, dynamic> toJson() => {
        'schemaVersion': schemaVersion,
        'seq': seq,
        'students': students.map((e) => e.toJson()).toList(),
        'staff': staff.map((e) => e.toJson()).toList(),
        'guardians': guardians.map((e) => e.toJson()).toList(),
        'checkIns': checkIns.map((e) => e.toJson()).toList(),
        'sessions': sessions.map((e) => e.toJson()).toList(),
        'helpRequests': helpRequests.map((e) => e.toJson()).toList(),
        'submissions': submissions.map((e) => e.toJson()).toList(),
        'growth': growth.map((e) => e.toJson()).toList(),
        'statuses': statuses.map((e) => e.toJson()).toList(),
        'audit': audit.map((e) => e.toJson()).toList(),
        'counsels': counsels.map((e) => e.toJson()).toList(),
      };

  factory AppState.fromJson(Map<String, dynamic> j) {
    List<T> list<T>(String key, T Function(Map<String, dynamic>) f) =>
        ((j[key] as List?) ?? const []).map((e) => f(_map(e))).toList();
    return AppState(
      seq: j['seq'] as int? ?? 0,
      students: list('students', Student.fromJson),
      staff: list('staff', Staff.fromJson),
      guardians: list('guardians', Guardian.fromJson),
      checkIns: list('checkIns', CheckIn.fromJson),
      sessions: list('sessions', StudySession.fromJson),
      helpRequests: list('helpRequests', HelpRequest.fromJson),
      submissions: list('submissions', Submission.fromJson),
      growth: list('growth', GrowthEvent.fromJson),
      statuses: list('statuses', DailyStatus.fromJson),
      audit: list('audit', AuditEntry.fromJson),
      counsels: list('counsels', CounselRequest.fromJson),
    );
  }
}
