import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:newshub/main.dart';

void main() {
  testWidgets('Menampilkan app bar dan navigasi awal Guest', (tester) async {
    await tester.pumpWidget(const NewsHub());

    expect(find.text('NewsHub.'), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('Beranda'), findsOneWidget);
    expect(find.text('Eksplorasi'), findsOneWidget);
    expect(find.text('Masuk'), findsOneWidget);
  });
}
