import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:bookmark_manager/main.dart' as app;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  group('收藏夹管理器集成测试', () {
    testWidgets('应用启动测试', (tester) async {
      app.main();
      await tester.pumpAndSettle();

      expect(find.text('每日推荐'), findsOneWidget);
      expect(find.text('暂无推荐'), findsOneWidget);
    });

    testWidgets('导航测试', (tester) async {
      app.main();
      await tester.pumpAndSettle();

      await tester.tap(find.text('收藏'));
      await tester.pumpAndSettle();
      expect(find.text('我的收藏'), findsOneWidget);

      await tester.tap(find.text('标签'));
      await tester.pumpAndSettle();
      expect(find.text('标签管理'), findsOneWidget);

      await tester.tap(find.text('推荐'));
      await tester.pumpAndSettle();
      expect(find.text('每日推荐'), findsOneWidget);
    });
  });
}
