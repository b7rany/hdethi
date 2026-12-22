import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hadithi/main.dart';

void main() {
  test('catalog defines all seventeen hadith collections with unique ids', () {
    expect(books.length, 17);
    expect(books.map((book) => book.id).toSet().length, 17);
    expect(books.first.name, 'صحيح البخاري');
    expect(books[1].name, 'صحيح مسلم');
    expect(books.any((book) => book.id == 'adab'), isTrue);
    expect(books.any((book) => book.id == 'shahwaliullah40'), isTrue);
    expect(books.last.name, 'أربعون شاه ولي الله');
  });

  test('only Bukhari and Muslim are bundled', () {
    expect(books.where((book) => BookStorage.isBundled(book.id)).map((b) => b.id).toList(),
      ['bukhari', 'muslim']);
  });

  testWidgets('home screen can scroll through all seventeen book titles', (tester) async {
    await tester.pumpWidget(const HadithiApp());
    final scrollable = find.byType(Scrollable).first;
    for (final book in books) {
      await tester.scrollUntilVisible(
        find.text(book.name),
        250,
        scrollable: scrollable,
        maxScrolls: 30,
      );
      expect(find.text(book.name), findsWidgets);
    }
  });
}
