import 'package:material_ui/material_ui.dart';

import 'academy/academy_shell.dart';
import 'avatar.dart';
import 'guardian/guardian_screen.dart';
import 'scenes.dart';
import 'scope.dart';
import 'student/student_shell.dart';
import 'theme.dart';

enum Who { student, guardian, academy }

class EntryScreen extends StatelessWidget {
  const EntryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 32, 20, 32),
              children: [
                const Row(
                  children: [
                    HouseLogo(size: 64),
                    SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '수오재 스토리',
                            style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: SColors.ink),
                          ),
                          SizedBox(height: 2),
                          Text(
                            '나를 지키는 집',
                            style: TextStyle(fontSize: 16, color: SColors.forest, fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                const Align(alignment: Alignment.centerLeft, child: DemoBadge()),
                const SizedBox(height: 10),
                const InfoNote(
                  '열린아카데미학원과 관리형 스터디카페 수오재를 위한 체험판이에요. '
                  '등장하는 학생·선생님·보호자는 모두 가상의 인물이고, 실제 계정이나 출결 시스템과 연결되어 있지 않아요.',
                ),
                const SectionTitle('내 방 책장에 책을 꽂아 보세요'),
                const InfoNote(
                  '학생에서 김하늘을 선택하고 수학 교실에서 ‘결과 남기기’를 눌러요. '
                  '첫 화면으로 돌아와 학원에서 최유진 선생님을 선택하고 ‘결과 확인’에서 제출물을 확인해요. '
                  '다시 김하늘의 ‘나의 방’을 열면 책이 한 권 늘어나요. '
                  '같은 브라우저에서 이어서 체험하고, 제출할 때는 예시 내용만 사용해 주세요.',
                  icon: Icons.menu_book_outlined,
                ),
                const SectionTitle('누가 들어오나요?'),
                _RoleCard(
                  icon: Icons.home_outlined,
                  title: '학생',
                  desc: '집 지도에서 나의 방과 수업 교실로 들어가요',
                  onTap: () => _pick(context, Who.student),
                ),
                const SizedBox(height: 10),
                _RoleCard(
                  icon: Icons.family_restroom_outlined,
                  title: '학부모',
                  desc: '선생님이 확인한 이번 주 성장 요약을 봐요',
                  onTap: () => _pick(context, Who.guardian),
                ),
                const SizedBox(height: 10),
                _RoleCard(
                  icon: Icons.school_outlined,
                  title: '학원 (선생님·관리자)',
                  desc: '도움 요청과 결과물을 먼저 확인해요',
                  onTap: () => _pick(context, Who.academy),
                ),
                const SizedBox(height: 24),
                Center(
                  child: TextButton.icon(
                    onPressed: () => _confirmReset(context),
                    icon: const Icon(Icons.restart_alt, size: 18),
                    label: const Text('체험 데이터 처음으로'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _pick(BuildContext context, Who who) {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => AccountPickerScreen(who: who),
    ));
  }

  Future<void> _confirmReset(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('체험 데이터를 처음 상태로 돌릴까요?'),
        content: const Text('이 브라우저에 저장된 체험 기록이 모두 처음 상태로 바뀌어요. 실제 데이터에는 영향이 없어요.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('취소')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('처음으로')),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      await runAction(context, () => StoreScope.read(context).resetDemo(),
          success: '체험 데이터를 처음 상태로 돌렸어요.');
    }
  }
}

class _RoleCard extends StatelessWidget {
  const _RoleCard({
    required this.icon,
    required this.title,
    required this.desc,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String desc;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: const Color(0xFFE6EFE3),
                child: Icon(icon, color: SColors.forest),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Text(desc, style: const TextStyle(color: SColors.muted)),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: SColors.muted),
            ],
          ),
        ),
      ),
    );
  }
}

class AccountPickerScreen extends StatelessWidget {
  const AccountPickerScreen({super.key, required this.who});

  final Who who;

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context).state;
    final tiles = <Widget>[];
    switch (who) {
      case Who.student:
        for (final st in s.students) {
          tiles.add(_AccountTile(
            leading: AvatarView(avatar: st.avatar, size: 36),
            title: st.name,
            subtitle: '${st.grade} · ${st.enrolled.where((e) => e.isClass).map((e) => e.short).join(', ')}',
            onTap: () => _open(context, StudentShell(studentId: st.id)),
          ));
        }
      case Who.guardian:
        for (final g in s.guardians) {
          tiles.add(_AccountTile(
            leading: const CircleAvatar(child: Icon(Icons.person_outline)),
            title: g.name,
            subtitle: '연결된 자녀 ${g.childIds.length}명',
            onTap: () => _open(context, GuardianScreen(guardianId: g.id)),
          ));
        }
      case Who.academy:
        for (final x in s.staff) {
          tiles.add(_AccountTile(
            leading: CircleAvatar(
              child: Icon(x.isAdmin ? Icons.admin_panel_settings_outlined : Icons.badge_outlined),
            ),
            title: x.name,
            subtitle: x.isAdmin ? '계정·권한·운영 관리' : '담당: ${x.spaces.map((e) => e.label).join(', ')}',
            onTap: () => _open(context, AcademyShell(staffId: x.id)),
          ));
        }
    }
    final title = switch (who) {
      Who.student => '학생 체험 계정',
      Who.guardian => '보호자 체험 계정',
      Who.academy => '학원 체험 계정',
    };
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const InfoNote('체험판이라 비밀번호 없이 가상 계정을 골라 들어가요. 실제 서비스에서는 학원이 발급한 본인 계정으로만 로그인해요.'),
              const SizedBox(height: 12),
              ...tiles,
            ],
          ),
        ),
      ),
    );
  }

  void _open(BuildContext context, Widget page) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  }
}

class _AccountTile extends StatelessWidget {
  const _AccountTile({
    required this.leading,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final Widget leading;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Card(
        child: ListTile(
          minVerticalPadding: 12,
          leading: leading,
          title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
          subtitle: Text(subtitle),
          trailing: const Icon(Icons.chevron_right),
          onTap: onTap,
        ),
      ),
    );
  }
}
