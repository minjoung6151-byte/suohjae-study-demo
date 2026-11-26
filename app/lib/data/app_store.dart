import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/models.dart';
import '../domain/seed.dart';
import '../domain/views.dart';

/// 상태 저장소 경계. 체험판은 브라우저 저장소를 쓰고, 실제 서비스에서는 이 자리에
/// Supabase 저장소 계층이 들어간다(D-007: 공급자 호출을 화면 코드에서 격리).
///
/// 브라우저 저장소는 실제 다중 사용자 백엔드가 아니다. 같은 브라우저의 여러 탭이
/// 체험 데이터를 나눠 보게 할 뿐이며, 동시 저장의 원자성을 보장하지 않는다.
abstract class StateStorage {
  Future<String?> read();
  Future<void> write(String value);

  /// 읽을 수 없는 기록을 덮어쓰기 전에 원본을 따로 보관한다.
  Future<void> backup(String value);
}

class MemoryStorage implements StateStorage {
  String? value;
  String? backupValue;
  bool failWrites = false;

  @override
  Future<String?> read() async => value;

  @override
  Future<void> write(String v) async {
    if (failWrites) throw StateError('write failed');
    value = v;
  }

  @override
  Future<void> backup(String v) async => backupValue = v;
}

class BrowserStorage implements StateStorage {
  static const key = 'suohjae_story_demo_state_v1';
  static const backupKey = 'suohjae_story_demo_state_backup';
  final _prefs = SharedPreferencesAsync();

  @override
  Future<String?> read() => _prefs.getString(key);
  @override
  Future<void> write(String v) => _prefs.setString(key, v);
  @override
  Future<void> backup(String v) => _prefs.setString(backupKey, v);
}

/// 저장에 실패했다. 화면은 이 오류를 받아 사용자에게 알린다.
class SaveFailed implements Exception {
  @override
  String toString() => '저장하지 못했어요. 잠시 뒤 다시 시도해 주세요.';
}

class AppStore extends ChangeNotifier {
  AppStore({required this.storage, DateTime Function()? clock})
      : _clock = clock ?? DateTime.now;

  final StateStorage storage;
  final DateTime Function() _clock;
  AppState _s = AppState.empty();
  String? _lastRaw;
  Timer? _sync;
  bool _busy = false;

  /// 마지막 저장 실패 안내. 성공하면 지워진다.
  String? saveError;

  /// 손상된 체험 기록을 백업하고 새 체험 데이터로 시작했다.
  bool recoveredFromCorrupt = false;

  AppState get state => _s;
  DateTime now() => _clock();

  static AppState _decode(String raw) =>
      AppState.fromJson(Map<String, dynamic>.from(jsonDecode(raw) as Map));

  Future<void> load() async {
    final raw = await storage.read();
    if (raw != null) {
      try {
        _s = _decode(raw);
        _lastRaw = raw;
        notifyListeners();
        return;
      } on Object {
        await storage.backup(raw);
        recoveredFromCorrupt = true;
      }
    }
    _s = buildSeed(now());
    await _commit();
  }

  /// 다른 탭의 변경을 가져오고, 기한이 지난 도움 요청을 재배정한다.
  void startSync({Duration every = const Duration(seconds: 2)}) {
    _sync?.cancel();
    _sync = Timer.periodic(every, (_) => tick());
  }

  Future<void> tick() async {
    if (_busy) return;
    _busy = true;
    try {
      if (await _pull()) notifyListeners();
      if (_autoReassign()) await _commit();
    } on Object {
      // 다음 주기에 다시 시도한다. 실패 안내는 saveError로 남는다.
    } finally {
      _busy = false;
    }
  }

  @override
  void dispose() {
    _sync?.cancel();
    super.dispose();
  }

  /// 저장소의 최신 상태를 가져온다. 바뀌었으면 true.
  Future<bool> _pull() async {
    final raw = await storage.read();
    if (raw == null || raw == _lastRaw) return false;
    try {
      _s = _decode(raw);
      _lastRaw = raw;
      return true;
    } on Object {
      return false;
    }
  }

  Future<void> _commit() async {
    final raw = jsonEncode(_s.toJson());
    try {
      await storage.write(raw);
    } on Object {
      // 저장하지 못한 변경은 화면에 남기지 않는다.
      final last = _lastRaw;
      if (last != null) _s = _decode(last);
      saveError = SaveFailed().toString();
      notifyListeners();
      throw SaveFailed();
    }
    _lastRaw = raw;
    saveError = null;
    notifyListeners();
  }

  /// 모든 변경의 입구. 최신 상태를 다시 읽은 뒤 적용하고 저장한다.
  /// 변경 중 예외가 나면 마지막으로 저장된 상태로 되돌린다.
  Future<T> _mutate<T>(T Function(AppState s) change) async {
    await _pull();
    final T result;
    try {
      result = change(_s);
    } on Object {
      final last = _lastRaw;
      if (last != null) _s = _decode(last);
      rethrow;
    }
    await _commit();
    return result;
  }

  void _log(AppState s, String actorId, String action, String detail) {
    s.audit.add(AuditEntry(
      at: now(),
      actorId: actorId,
      action: action,
      detail: detail,
    ));
    if (s.audit.length > 300) s.audit.removeRange(0, s.audit.length - 300);
  }

  Future<void> resetDemo() async {
    _s = buildSeed(now());
    recoveredFromCorrupt = false;
    await _commit();
  }

  // -------------------------------------------------------------------------
  // 학생
  // -------------------------------------------------------------------------

  /// 수업 입장(출석) 선언. 목적지 권한과 빈 자리를 먼저 확인한 뒤에만
  /// 이전 입장과 켜 둔 타이머를 닫는다.
  Future<CheckIn> checkIn(String studentId, Space space) => _mutate((s) {
        final st = s.student(studentId);
        if (!st.enrolled.contains(space)) {
          throw AccessDenied('수강하지 않는 교실에는 들어갈 수 없어요.');
        }
        final t = now();
        final current = activeCheckIn(s, studentId, t);
        if (current != null && current.space == space) return current;
        final taken = activeIn(s, space, t).map((c) => c.seat).toSet();
        final seat = List.generate(space.seatCount, (i) => i)
            .firstWhere((i) => !taken.contains(i), orElse: () => -1);
        if (seat < 0) throw StateError('빈 자리가 없어요.');
        _closePresence(s, studentId, t);
        final c = CheckIn(
          id: s.nextId('ci'),
          studentId: studentId,
          space: space,
          seat: seat,
          enteredAt: t,
        );
        s.checkIns.add(c);
        return c;
      });

  Future<void> moveSeat(String studentId, int seat) => _mutate((s) {
        final t = now();
        final c = activeCheckIn(s, studentId, t);
        if (c == null || seat < 0 || seat >= c.space.seatCount) return;
        if (activeIn(s, c.space, t).any((x) => x.seat == seat)) {
          throw StateError('방금 다른 친구가 앉은 자리예요.');
        }
        c.seat = seat;
      });

  Future<void> leave(String studentId) =>
      _mutate((s) => _closePresence(s, studentId, now()));

  void _closePresence(AppState s, String studentId, DateTime t) {
    for (final c in s.checkIns) {
      if (c.studentId == studentId && c.leftAt == null) c.leftAt = t;
    }
    final sess = activeSession(s, studentId);
    if (sess != null) sess.endedAt = t;
  }

  Future<void> startTimer(String studentId) => _mutate((s) {
        final t = now();
        final c = activeCheckIn(s, studentId, t);
        if (c == null || activeSession(s, studentId) != null) return;
        s.sessions.add(StudySession(
          id: s.nextId('ss'),
          studentId: studentId,
          space: c.space,
          startedAt: t,
        ));
      });

  Future<void> stopTimer(String studentId) => _mutate((s) {
        activeSession(s, studentId)?.endedAt = now();
      });

  /// 학생이 명시적으로 보낸 도움 요청만 큐에 들어간다.
  Future<HelpRequest> requestHelp(
    String studentId,
    Space space,
    HelpKind kind,
  ) =>
      _mutate((s) {
        for (final r in s.helpRequests) {
          if (r.studentId == studentId && r.status == HelpStatus.open) {
            return r;
          }
        }
        final t = now();
        final assignee = s.staff.firstWhere(
          (x) => !x.isAdmin && x.spaces.contains(space),
          orElse: () => s.staff.firstWhere((x) => x.isAdmin),
        );
        final r = HelpRequest(
          id: s.nextId('help'),
          studentId: studentId,
          space: space,
          kind: kind,
          createdAt: t,
          assigneeId: assignee.id,
          assignedAt: t,
        );
        s.helpRequests.add(r);
        return r;
      });

  Future<Submission> submit(
    String studentId,
    Space space,
    String title,
    String note,
  ) {
    final cleanTitle = title.trim();
    if (cleanTitle.isEmpty) {
      return Future.error(ArgumentError('제목을 적어 주세요.'));
    }
    final cleanNote = note.trim();
    return _mutate((s) {
      final sub = Submission(
        id: s.nextId('sub'),
        studentId: studentId,
        space: space,
        title: cleanTitle.length > 40 ? cleanTitle.substring(0, 40) : cleanTitle,
        note: cleanNote.length > 200 ? cleanNote.substring(0, 200) : cleanNote,
        createdAt: now(),
      );
      s.submissions.add(sub);
      return sub;
    });
  }

  Future<void> addSelfRecord(String studentId, SelfRecordKind kind) =>
      _mutate((s) {
        s.growth.add(GrowthEvent(
          id: s.nextId('g'),
          studentId: studentId,
          kind: GrowthKind.selfRecord,
          reason: kind.label,
          createdAt: now(),
        ));
      });

  Future<void> setDailyStatus(
    String studentId,
    DailyMood mood, {
    required bool share,
  }) =>
      _mutate((s) {
        final existing = todayStatus(s, studentId, now());
        if (existing != null) {
          existing
            ..mood = mood
            ..shareWithTeacher = share;
        } else {
          s.statuses.add(DailyStatus(
            studentId: studentId,
            day: dayKey(now()),
            mood: mood,
            shareWithTeacher: share,
          ));
        }
      });

  Future<void> updateAvatar(String studentId, Avatar avatar) =>
      _mutate((s) => s.student(studentId).avatar = avatar);

  Future<void> setWallpaper(String studentId, int wallpaper) =>
      _mutate((s) => s.student(studentId).wallpaper = wallpaper);

  Future<Map<String, dynamic>> exportMine(String studentId) => _mutate((s) {
        final data = exportStudentData(s, studentId, studentId);
        _log(s, studentId, '내보내기', '본인 기록 내보내기');
        return data;
      });

  // -------------------------------------------------------------------------
  // 학원
  // -------------------------------------------------------------------------

  HelpRequest _help(AppState s, String id) =>
      s.helpRequests.firstWhere((r) => r.id == id);

  /// D-013: 현재 담당자만 처리한다. 관리자도 넘겨받은 요청만 처리한다.
  Future<void> resolveHelp(String staffId, String requestId) => _mutate((s) {
        final r = _help(s, requestId);
        if (r.assigneeId != staffId) {
          throw AccessDenied('현재 담당자만 처리할 수 있어요.');
        }
        if (r.status == HelpStatus.resolved) return;
        r
          ..status = HelpStatus.resolved
          ..resolvedAt = now()
          ..resolvedBy = staffId;
        _log(s, staffId, '도움 요청 해결',
            '${s.student(r.studentId).name} · ${r.space.short}');
      });

  /// 같은 공간의 다른 선생님, 없으면 관리자에게 넘긴다.
  Future<bool> reassignHelp(String staffId, String requestId) => _mutate((s) {
        final r = _help(s, requestId);
        if (r.assigneeId != staffId) {
          throw AccessDenied('현재 담당자만 넘길 수 있어요.');
        }
        final target = _nextAssignee(s, r);
        if (target == null) return false;
        _moveTo(s, r, target, staffId);
        return true;
      });

  Staff? _nextAssignee(AppState s, HelpRequest r) {
    for (final x in s.staff) {
      if (!x.isAdmin &&
          x.spaces.contains(r.space) &&
          x.id != r.assigneeId &&
          !r.history.contains(x.id)) {
        return x;
      }
    }
    for (final x in s.staff) {
      if (x.isAdmin && x.id != r.assigneeId) return x;
    }
    return null;
  }

  void _moveTo(AppState s, HelpRequest r, Staff target, String actorId) {
    final from = s.staffMember(r.assigneeId).name;
    r
      ..assigneeId = target.id
      ..assignedAt = now()
      ..history.add(target.id);
    _log(s, actorId, '도움 요청 재배정', '$from → ${target.name}');
  }

  /// D-013: 근무시간 중 기한이 지난 요청은 관리자에게 넘긴다(관리자에서는 멈춘다).
  bool _autoReassign() {
    final t = now();
    if (!isWorkingHours(t)) return false;
    final admin = _s.staff.where((x) => x.isAdmin).firstOrNull;
    if (admin == null) return false;
    var changed = false;
    for (final r in _s.helpRequests) {
      if (r.status != HelpStatus.open) continue;
      if (_s.staffMember(r.assigneeId).isAdmin) continue;
      if (t.difference(r.assignedAt) < helpReassignAfter) continue;
      _moveTo(_s, r, admin, 'system');
      changed = true;
    }
    return changed;
  }

  /// 결과물 확인. 확인된 결과물만 나의 방 성장 이벤트가 된다(D-012).
  Future<void> confirmSubmission(
    String staffId,
    String submissionId, {
    String? feedback,
  }) =>
      _mutate((s) {
        final staff = s.staffMember(staffId);
        final sub = s.submissions.firstWhere((x) => x.id == submissionId);
        if (!canHandleSpace(staff, sub.space)) {
          throw AccessDenied('담당 과목의 결과물만 확인할 수 있어요.');
        }
        if (sub.status == SubmissionStatus.confirmed) return;
        final text = feedback?.trim();
        sub
          ..status = SubmissionStatus.confirmed
          ..feedback = (text == null || text.isEmpty)
              ? null
              : (text.length > 80 ? text.substring(0, 80) : text)
          ..confirmedBy = staffId
          ..confirmedAt = now();
        s.growth.add(GrowthEvent(
          id: s.nextId('g'),
          studentId: sub.studentId,
          kind: GrowthKind.confirmedWork,
          reason: confirmedReason(sub),
          createdAt: now(),
          space: sub.space,
          sourceId: sub.id,
        ));
        _log(s, staffId, '결과물 확인',
            '${s.student(sub.studentId).name} · ${sub.title}');
      });

  // -------------------------------------------------------------------------
  // 학부모
  // -------------------------------------------------------------------------

  Future<void> logGuardianView(String guardianId, String studentId) =>
      _mutate((s) {
        if (!s.guardian(guardianId).childIds.contains(studentId)) {
          throw AccessDenied('연결된 자녀의 정보만 볼 수 있습니다.');
        }
        _log(s, guardianId, '주간 요약 열람', s.student(studentId).name);
      });

  Future<void> requestCounsel(
    String guardianId,
    String studentId,
    String topic,
  ) =>
      _mutate((s) {
        if (!s.guardian(guardianId).childIds.contains(studentId)) {
          throw AccessDenied('연결된 자녀에 대해서만 요청할 수 있어요.');
        }
        s.counsels.add(CounselRequest(
          id: s.nextId('cs'),
          guardianId: guardianId,
          studentId: studentId,
          topic: topic,
          createdAt: now(),
        ));
      });

  Future<void> finishCounsel(String adminId, String counselId) =>
      _mutate((s) {
        if (!s.staffMember(adminId).isAdmin) {
          throw AccessDenied('관리자만 처리할 수 있어요.');
        }
        s.counsels.firstWhere((c) => c.id == counselId).status =
            CounselStatus.done;
        _log(s, adminId, '상담 요청 처리', counselId);
      });
}
