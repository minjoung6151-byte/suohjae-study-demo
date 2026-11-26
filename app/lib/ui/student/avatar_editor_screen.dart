import 'package:material_ui/material_ui.dart';

import '../../domain/models.dart';
import '../avatar.dart';
import '../scope.dart';
import '../theme.dart';

/// 캐릭터 꾸미기. 모든 선택지는 처음부터 무료로 열려 있다.
class AvatarEditorScreen extends StatelessWidget {
  const AvatarEditorScreen({super.key, required this.studentId});

  final String studentId;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final a = store.state.student(studentId).avatar;

    void set(Avatar next) => runAction(context, () => store.updateAvatar(studentId, next));

    Widget options(String title, int count, Avatar Function(int i) make, int selected, {List<String>? names, bool swatch = false, List<Color>? colors}) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionTitle(title),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (var i = 0; i < count; i++)
                Semantics(
                  button: true,
                  selected: selected == i,
                  label: '$title ${names != null ? names[i] : i + 1}',
                  excludeSemantics: true,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => set(make(i)),
                    child: Container(
                      width: swatch ? 48 : 72,
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: SColors.paper,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: selected == i ? SColors.forest : SColors.line, width: selected == i ? 2.5 : 1),
                      ),
                      child: swatch
                          ? Container(
                              height: 32,
                              decoration: BoxDecoration(color: colors![i], shape: BoxShape.circle),
                            )
                          : Column(
                              children: [
                                AvatarView(avatar: make(i), size: 44),
                                if (names != null)
                                  Text(names[i], style: const TextStyle(fontSize: 11), overflow: TextOverflow.ellipsis),
                              ],
                            ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: [
        Center(
          child: Container(
            width: 200,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFE6EFE3),
              borderRadius: BorderRadius.circular(28),
            ),
            child: AvatarView(avatar: a, size: 168, semanticLabel: '내 캐릭터 미리보기'),
          ),
        ),
        const SizedBox(height: 10),
        const Text(
          '모든 꾸미기는 무료이고, 공부시간·점수·결제와 관계없어요.',
          textAlign: TextAlign.center,
          style: TextStyle(color: SColors.muted),
        ),
        const SizedBox(height: 8),
        Card(
          child: SwitchListTile(
            title: const Text('교실에서 꾸민 모습으로 보이기'),
            subtitle: const Text('끄면 교실의 다른 친구에게는 기본 실루엣으로 보여요. 어느 쪽이든 이름은 보이지 않지만, 꾸민 모습이 독특하면 친구가 알아볼 수도 있어요.'),
            value: a.showInClass,
            onChanged: (v) => set(a.copyWith(showInClass: v)),
          ),
        ),
        options('피부', Avatar.skinCount, (i) => a.copyWith(skin: i), a.skin, swatch: true, colors: skinTones),
        options('머리 모양', Avatar.hairStyleCount, (i) => a.copyWith(hairStyle: i), a.hairStyle, names: hairStyleNames),
        options('머리 색', Avatar.hairColorCount, (i) => a.copyWith(hairColor: i), a.hairColor, swatch: true, colors: hairColors),
        options('옷', Avatar.outfitCount, (i) => a.copyWith(outfit: i), a.outfit, names: outfitNames),
        options('소품', Avatar.accessoryCount, (i) => a.copyWith(accessory: i), a.accessory, names: accessoryNames),
        options('표정', Avatar.expressionCount, (i) => a.copyWith(expression: i), a.expression, names: expressionNames),
      ],
    );
  }
}
