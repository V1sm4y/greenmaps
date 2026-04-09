import 'package:ecoroute/app.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('shows the planner shell', (tester) async {
    await tester.pumpWidget(const EcoRouteApp());

    expect(find.textContaining('Route smarter'), findsOneWidget);
    expect(find.text('Planner'), findsOneWidget);
    expect(find.text('Insights'), findsOneWidget);
    expect(find.text('Method'), findsOneWidget);
  });
}
