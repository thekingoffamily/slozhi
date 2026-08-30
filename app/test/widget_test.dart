import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:slozhi/game.dart';
import 'package:slozhi/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setMockInitialValues({});

  test('2+2 becomes 4, merge once', () {
    expect(slideLine([2, 2, 0, 0]).line, [4, 0, 0, 0]);
    expect(slideLine([2, 2, 0, 0]).score, 4);
    expect(slideLine([2, 2, 2, 2]).line, [4, 4, 0, 0]);
    expect(slideLine([2, 2, 4, 0]).line, [4, 4, 0, 0]);
    expect(slideLine([4, 2, 2, 0]).line, [4, 4, 0, 0]);
  });

  testWidgets('brand on first frame', (tester) async {
    await tester.pumpWidget(const SlozhiApp());
    await tester.pump();
    expect(find.text('Сложи'), findsWidgets);
  });
}
