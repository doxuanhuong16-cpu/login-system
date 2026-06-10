import 'package:flutter_test/flutter_test.dart';
import 'package:login/app.dart';

void main() {
  testWidgets('shows login page first', (tester) async {
    await tester.pumpWidget(const AuthApp());

    expect(find.text('Login'), findsOneWidget);
    expect(find.text("Don't have an account?"), findsOneWidget);
    expect(find.text('LOGIN'), findsOneWidget);
  });
}
