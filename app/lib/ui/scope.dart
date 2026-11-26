import 'package:material_ui/material_ui.dart';

import '../data/app_store.dart';
import '../domain/views.dart';

class StoreScope extends InheritedNotifier<AppStore> {
  const StoreScope({super.key, required AppStore store, required super.child})
      : super(notifier: store);

  static AppStore of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<StoreScope>()!.notifier!;

  /// 다시 그리기를 구독하지 않고 저장소만 쓴다(버튼 동작용).
  static AppStore read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<StoreScope>()!.notifier!;
}

/// 저장소 작업을 실행하고 실패하면 안내한다. 성공하면 결과를, 실패하면 null을 준다.
Future<T?> runAction<T>(
  BuildContext context,
  Future<T> Function() action, {
  String? success,
}) async {
  final messenger = ScaffoldMessenger.maybeOf(context);
  try {
    final result = await action();
    if (success != null) {
      messenger?.showSnackBar(SnackBar(content: Text(success)));
    }
    return result;
  } on AccessDenied catch (e) {
    messenger?.showSnackBar(SnackBar(content: Text(e.message)));
  } on SaveFailed catch (e) {
    messenger?.showSnackBar(SnackBar(content: Text(e.toString())));
  } on StateError catch (e) {
    messenger?.showSnackBar(SnackBar(content: Text(e.message)));
  } on ArgumentError catch (e) {
    messenger?.showSnackBar(SnackBar(content: Text('${e.message}')));
  }
  return null;
}

/// 저장 실패나 기록 복구 안내 띠.
class StoreNotice extends StatelessWidget {
  const StoreNotice({super.key});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final text = store.saveError ??
        (store.recoveredFromCorrupt
            ? '이전 체험 기록을 읽을 수 없어 원본을 따로 보관하고 새 체험 데이터로 시작했어요.'
            : null);
    if (text == null) return const SizedBox.shrink();
    return MaterialBanner(
      content: Text(text),
      backgroundColor: const Color(0xFFFFF3D6),
      actions: [
        TextButton(
          onPressed: () => store.tick(),
          child: const Text('다시 확인'),
        ),
      ],
    );
  }
}

void goHome(BuildContext context) =>
    Navigator.of(context).popUntil((r) => r.isFirst);
