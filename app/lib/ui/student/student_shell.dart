import 'package:material_ui/material_ui.dart';

import '../scope.dart';
import 'avatar_editor_screen.dart';
import 'house_map_screen.dart';
import 'my_room_screen.dart';
import 'records_screen.dart';

class StudentShell extends StatefulWidget {
  const StudentShell({super.key, required this.studentId});

  final String studentId;

  @override
  State<StudentShell> createState() => _StudentShellState();
}

class _StudentShellState extends State<StudentShell> {
  int _tab = 0;

  static const _titles = ['수오재 스토리의 집', '나의 방', '내 캐릭터', '내 기록'];

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final me = store.state.student(widget.studentId);
    final pages = [
      HouseMapScreen(
        studentId: widget.studentId,
        onOpenMyRoom: () => setState(() => _tab = 1),
      ),
      MyRoomScreen(studentId: widget.studentId),
      AvatarEditorScreen(studentId: widget.studentId),
      RecordsScreen(studentId: widget.studentId),
    ];
    return Scaffold(
      appBar: AppBar(
        title: Text(_titles[_tab]),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 4),
            child: Center(child: Text('${me.name} · ${me.grade}')),
          ),
          IconButton(
            tooltip: '처음 화면으로',
            onPressed: () => goHome(context),
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: Column(
        children: [
          const StoreNotice(),
          Expanded(child: pages[_tab]),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.house_outlined), selectedIcon: Icon(Icons.house), label: '집'),
          NavigationDestination(icon: Icon(Icons.bed_outlined), selectedIcon: Icon(Icons.bed), label: '나의 방'),
          NavigationDestination(icon: Icon(Icons.face_outlined), selectedIcon: Icon(Icons.face), label: '캐릭터'),
          NavigationDestination(icon: Icon(Icons.list_alt_outlined), selectedIcon: Icon(Icons.list_alt), label: '기록'),
        ],
      ),
    );
  }
}
