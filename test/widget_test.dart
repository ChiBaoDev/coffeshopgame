import 'package:flutter_test/flutter_test.dart';
import 'package:flame/game.dart';
import 'package:coffeeshopgame/game/my_game.dart';

void main() {
  testWidgets('GameWidget can build MyGame', (WidgetTester tester) async {
    await tester.pumpWidget(GameWidget(game: MyGame()));
    expect(find.byType(GameWidget), findsOneWidget);
  });
}