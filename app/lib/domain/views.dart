// 역할별로 볼 수 있는 정보만 잘라 내는 투영(projection) 함수들.
//
// 화면은 AppState를 직접 읽지 않고 이 함수들을 거친다. 역할별 노출 규칙을 한곳에
// 모아 테스트하기 위한 것이며, 이것 자체는 보안 경계가 아니다. 체험판은 합성 데이터
// 전체를 브라우저에 두므로 개발자 도구로 원본을 볼 수 있다. 실제 서비스에서는 같은
// 규칙을 Supabase Auth와 기본 거부 RLS, 서버 함수로 옮기고, 다른 학생의 데이터를
// 응답 본문과 Realtime 메시지에 아예 싣지 않는다(설계 4.2절).

import 'models.dart';
import 'seed.dart';

/// 좌석 점유 선언은 이 시간이 지나면 만료되어 `정보 없음`으로 본다.
const checkInExpiry = Duration(hours: 4);

/// D-013: 이 시간 동안 처리되지 않은 도움 요청은 관리자에게 재배정한다.
const helpReassignAfter = Duration(minutes: 10);

/// 선생님 근무시간(데모 기본값). 실제 값은 T-005 전에 정한다.
const workStartHour = 14;
const workEndHour = 22;

class AccessDenied implements Exception {
  AccessDenied(this.message);
  final String message;
  @override
  String toString() => 'AccessDenied: $message';
}

bool isWorkingHours(DateTime now) =>
    now.hour >= workStartHour && now.hour < workEndHour;

bool isActive(CheckIn c, DateTime now) =>
    c.leftAt == null && now.difference(c.enteredAt) < checkInExpiry;

CheckIn? activeCheckIn(AppState s, String studentId, DateTime now) {
  for (final c in s.checkIns.reversed) {
    if (c.studentId == studentId && isActive(c, now)) return c;
  }
  return null;
}

StudySession? activeSession(AppState s, String studentId) {
  for (final x in s.sessions.reversed) {
    if (x.studentId == studentId && x.endedAt == null) return x;
  }
  return null;
}

List<CheckIn> activeIn(AppState s, Space space, DateTime now) => s.checkIns
    .where((c) => c.space == space && isActive(c, now))
    .toList();

int freeSeats(AppState s, Space space, DateTime now) =>
    space.seatCount - activeIn(s, space, now).length;

// ---------------------------------------------------------------------------
// 학생: 교실 (다른 학생은 익명)
// ---------------------------------------------------------------------------

/// 교실 좌석 하나. 다른 학생의 이름·ID·타이머·상태·도움 요청은 담지 않는다(D-008).
class SeatView {
  const SeatView({
    required this.seat,
    required this.occupied,
    required this.isMe,
    this.avatar,
  });

  final int seat;
  final bool occupied;
  final bool isMe;

  /// 학생이 `교실에서 꾸민 모습 보이기`를 끄면 null(기본 실루엣)이다.
  final Avatar? avatar;
}

class ClassRoomView {
  const ClassRoomView({required this.space, required this.seats, this.mySeat});

  final Space space;
  final List<SeatView> seats;
  final int? mySeat;

  int get occupiedCount => seats.where((x) => x.occupied).length;
  int get freeCount => seats.length - occupiedCount;
}

ClassRoomView classRoomForStudent(
  AppState s,
  String viewerId,
  Space space,
  DateTime now,
) {
  final viewer = s.student(viewerId);
  if (!viewer.enrolled.contains(space)) {
    throw AccessDenied('수강하지 않는 교실입니다.');
  }
  final bySeat = {for (final c in activeIn(s, space, now)) c.seat: c};
  int? mySeat;
  final seats = <SeatView>[];
  for (var i = 0; i < space.seatCount; i++) {
    final c = bySeat[i];
    if (c == null) {
      seats.add(SeatView(seat: i, occupied: false, isMe: false));
      continue;
    }
    final me = c.studentId == viewerId;
    if (me) mySeat = i;
    final who = s.student(c.studentId);
    seats.add(SeatView(
      seat: i,
      occupied: true,
      isMe: me,
      avatar: me || who.avatar.showInClass ? who.avatar : null,
    ));
  }
  return ClassRoomView(space: space, seats: seats, mySeat: mySeat);
}

// ---------------------------------------------------------------------------
// 학생: 나의 방 (본인 전용)
// ---------------------------------------------------------------------------

class RoomView {
  const RoomView({required this.events, required this.feedbackCount});

  final List<GrowthEvent> events;
  final int feedbackCount;

  int get confirmedCount =>
      events.where((e) => e.kind == GrowthKind.confirmedWork).length;
  int get selfRecordCount =>
      events.where((e) => e.kind == GrowthKind.selfRecord).length;

  /// 책장에 꽂히는 책 수. 확인된 결과물만 반영한다.
  int get books => confirmedCount.clamp(0, 14);

  /// 화분 단계(0~4). 성장 이벤트는 지워지지 않으므로 줄어들지 않는다.
  int get plantStage {
    final c = confirmedCount;
    if (c >= 10) return 4;
    if (c >= 6) return 3;
    if (c >= 3) return 2;
    if (c >= 1) return 1;
    return 0;
  }

  /// 회복·재시작 기록이 있으면 책상 스탠드가 켜진다.
  bool get lampOn => selfRecordCount > 0;

  /// 확인된 결과물이 있는 과목은 벽에 작은 액자로 걸린다.
  Set<Space> get subjectFrames => events
      .where((e) => e.kind == GrowthKind.confirmedWork && e.space != null)
      .map((e) => e.space!)
      .toSet();
}

RoomView myRoom(AppState s, String viewerId, String studentId) {
  if (viewerId != studentId) {
    throw AccessDenied('나의 방은 본인만 볼 수 있습니다.');
  }
  final events = s.growth.where((e) => e.studentId == studentId).toList()
    ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  final feedback = s.submissions
      .where((x) => x.studentId == studentId && x.feedback != null)
      .length;
  return RoomView(events: events, feedbackCount: feedback);
}

DailyStatus? todayStatus(AppState s, String studentId, DateTime now) {
  final day = dayKey(now);
  for (final x in s.statuses) {
    if (x.studentId == studentId && x.day == day) return x;
  }
  return null;
}

// ---------------------------------------------------------------------------
// 학원: 선생님·관리자
// ---------------------------------------------------------------------------

/// 결과물·공유 상태·입장 현황은 명시적 담당관계가 있을 때만 다룬다.
/// 관리자라는 이유만으로 일괄 열람하지 않는다(설계 4.2절, D-008).
/// 관리자가 수업을 맡으면 그 공간을 [Staff.spaces]에 담당으로 등록한다.
bool canHandleSpace(Staff staff, Space space) => staff.spaces.contains(space);

class HelpItem {
  const HelpItem({
    required this.request,
    required this.studentName,
    required this.waited,
    required this.overdue,
  });

  final HelpRequest request;
  final String studentName;
  final Duration waited;
  final bool overdue;
}

/// 학생이 직접 보낸 요청 중 지금 이 사람이 담당자인 것만. 오래 기다린 순서.
List<HelpItem> helpQueueFor(AppState s, String staffId, DateTime now) {
  final items = s.helpRequests
      .where((r) => r.status == HelpStatus.open && r.assigneeId == staffId)
      .map((r) => HelpItem(
            request: r,
            studentName: s.student(r.studentId).name,
            waited: now.difference(r.createdAt),
            overdue: now.difference(r.assignedAt) >= helpReassignAfter,
          ))
      .toList()
    ..sort((a, b) => a.request.createdAt.compareTo(b.request.createdAt));
  return items;
}

int openHelpCountAll(AppState s) =>
    s.helpRequests.where((r) => r.status == HelpStatus.open).length;

List<Submission> waitingSubmissionsFor(AppState s, String staffId) {
  final staff = s.staffMember(staffId);
  return s.submissions
      .where((x) =>
          x.status == SubmissionStatus.waiting &&
          canHandleSpace(staff, x.space))
      .toList()
    ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
}

class RosterEntry {
  const RosterEntry({
    required this.studentName,
    required this.seat,
    required this.enteredAt,
  });

  final String studentName;
  final int seat;
  final DateTime enteredAt;
}

/// 담당 공간의 현재 입장 선언. 타이머 시간과 컨디션은 포함하지 않는다.
Map<Space, List<RosterEntry>> rosterFor(
  AppState s,
  String staffId,
  DateTime now,
) {
  final staff = s.staffMember(staffId);
  return {
    for (final space in Space.values.where(staff.spaces.contains))
      space: (activeIn(s, space, now)
            ..sort((a, b) => a.seat.compareTo(b.seat)))
          .map((c) => RosterEntry(
                studentName: s.student(c.studentId).name,
                seat: c.seat,
                enteredAt: c.enteredAt,
              ))
          .toList(),
  };
}

class SharedStatus {
  const SharedStatus({required this.studentName, required this.mood});
  final String studentName;
  final DailyMood mood;
}

/// 학생이 공유를 켠 오늘의 상태만, 담당 공간 학생에 한해 보인다(D-006).
List<SharedStatus> sharedStatusesFor(
  AppState s,
  String staffId,
  DateTime now,
) {
  final staff = s.staffMember(staffId);
  final day = dayKey(now);
  return s.statuses
      .where((x) => x.day == day && x.shareWithTeacher)
      .where((x) {
        final st = s.student(x.studentId);
        return st.enrolled.any(staff.spaces.contains);
      })
      .map((x) => SharedStatus(
            studentName: s.student(x.studentId).name,
            mood: x.mood,
          ))
      .toList();
}

// ---------------------------------------------------------------------------
// 학부모: 주간 성장 요약
// ---------------------------------------------------------------------------

class WeeklyItem {
  const WeeklyItem({
    required this.reason,
    required this.at,
    this.feedback,
    this.teacherName,
  });

  final String reason;
  final DateTime at;
  final String? feedback;
  final String? teacherName;
}

class WeeklySummary {
  const WeeklySummary({
    required this.studentName,
    required this.from,
    required this.to,
    required this.items,
  });

  final String studentName;
  final DateTime from;
  final DateTime to;
  final List<WeeklyItem> items;
}

/// D-012: 선생님이 확인한 결과물과 그 피드백만. 회복·재시작 기록, 오늘의 상태,
/// 입장·타이머·도움 요청 원본은 포함하지 않는다.
WeeklySummary weeklySummary(
  AppState s,
  String guardianId,
  String studentId,
  DateTime now,
) {
  final g = s.guardian(guardianId);
  if (!g.childIds.contains(studentId)) {
    throw AccessDenied('연결된 자녀의 정보만 볼 수 있습니다.');
  }
  final from = now.subtract(const Duration(days: 7));
  final items = <WeeklyItem>[];
  for (final e in s.growth) {
    if (e.studentId != studentId ||
        e.kind != GrowthKind.confirmedWork ||
        e.createdAt.isBefore(from)) {
      continue;
    }
    Submission? sub;
    for (final x in s.submissions) {
      if (x.id == e.sourceId) sub = x;
    }
    items.add(WeeklyItem(
      reason: e.reason,
      at: e.createdAt,
      feedback: sub?.feedback,
      teacherName: sub?.confirmedBy == null
          ? null
          : s.staffMember(sub!.confirmedBy!).name,
    ));
  }
  items.sort((a, b) => b.at.compareTo(a.at));
  return WeeklySummary(
    studentName: s.student(studentId).name,
    from: from,
    to: now,
    items: items,
  );
}

// ---------------------------------------------------------------------------
// 내보내기(설계 10.2절 권리행사)
// ---------------------------------------------------------------------------

Map<String, dynamic> exportStudentData(
  AppState s,
  String viewerId,
  String studentId,
) {
  if (viewerId != studentId) {
    throw AccessDenied('본인의 기록만 내보낼 수 있습니다.');
  }
  final st = s.student(studentId);
  return {
    'student': {'name': st.name, 'grade': st.grade},
    'avatar': st.avatar.toJson(),
    'submissions': s.submissions
        .where((x) => x.studentId == studentId)
        .map((x) => x.toJson())
        .toList(),
    'growth': s.growth
        .where((x) => x.studentId == studentId)
        .map((x) => x.toJson())
        .toList(),
    'dailyStatuses': s.statuses
        .where((x) => x.studentId == studentId)
        .map((x) => x.toJson())
        .toList(),
    'checkIns': s.checkIns
        .where((x) => x.studentId == studentId)
        .map((x) => x.toJson())
        .toList(),
    'helpRequests': s.helpRequests
        .where((x) => x.studentId == studentId)
        .map((x) => x.toJson())
        .toList(),
  };
}
