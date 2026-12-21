import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:hadithi/main.dart';

void main() {
  test('catalog defines all nine hadith books in the expected order', () {
    expect(books.length, 9);
    expect(books.map((book) => book.id).toSet().length, 9);
    expect(books.first.name, 'صحيح البخاري');
    expect(books[1].name, 'صحيح مسلم');
    expect(books.last.name, 'سنن الدارمي');
  });

  testWidgets('home screen displays all nine book titles', (tester) async {
    await tester.pumpWidget(const HadithiApp());
    for (final book in books) {
      expect(find.text(book.name), findsOneWidget);
    }
  });
}
