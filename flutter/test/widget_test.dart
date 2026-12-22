import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:newshub/core/api_client.dart';
import 'package:newshub/main.dart';

void main() {
  tearDown(() {
    api.user = null;
    api.token = null;
  });

  testWidgets('Menampilkan app bar dan navigasi awal Guest', (tester) async {
    await tester.pumpWidget(const NewsHub());

    expect(find.text('NewsHub.'), findsOneWidget);
    expect(find.textContaining('Selamat datang'), findsNothing);
    expect(find.byIcon(Icons.notifications_outlined), findsNothing);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('Beranda'), findsOneWidget);
    expect(find.text('Eksplorasi'), findsOneWidget);
    expect(find.text('Masuk'), findsOneWidget);
  });

  testWidgets('Menampilkan teks selamat datang di AppBar saat sudah login', (
    tester,
  ) async {
    api.user = {'id': 1, 'name': 'Budi', 'role': 'member'};
    await tester.pumpWidget(const NewsHub());

    expect(find.text('NewsHub.'), findsOneWidget);
    expect(find.byIcon(Icons.notifications_outlined), findsOneWidget);
    final greetingFinder = find.text('Selamat datang, Budi');
    expect(greetingFinder, findsOneWidget);

    final greetingWidget = tester.widget<Text>(greetingFinder);
    final rootSpan = greetingWidget.textSpan! as TextSpan;
    expect(rootSpan.text, 'Selamat datang, ');
    final usernameSpan = rootSpan.children!.single as TextSpan;
    expect(usernameSpan.text, 'Budi');
    expect(usernameSpan.style?.fontWeight, FontWeight.bold);
  });
}
