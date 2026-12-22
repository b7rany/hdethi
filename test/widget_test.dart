import 'dart:convert';
import 'dart:ui' show Size;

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
    expect(books.first.category, 'الصحاح');
    expect(books[2].category, 'السنن');
    expect(books[7].category, 'المسانيد');
    expect(books[6].category, 'الموطآت');
  });

  test('search normalization strips tashkeel and converts Arabic digits', () {
    expect(normalizeSearchQuery('الْحَدِيثُ ١٢٣'), 'الحديث 123');
    expect(normalizeSearchQuery('حديث ۱۲'), 'حديث 12');
  });

  test('all seventeen standard editions are bundled and nine expanded editions are available', () {
    expect(books.every((book) => BookStorage.isBundled(book.id)), isTrue);
    expect(books.where((book) => BookStorage.supportsExpanded(book.id)).length, 9);
    expect(BookStorage.supportsExpanded('musnad_ahmad'), isTrue);
    expect(BookStorage.supportsExpanded('adab'), isFalse);
    expect(books.where((book) => BookStorage.supportsExpanded(book.id)).every((book) => book.expandedCount > 0 && book.expandedBytes > 0), isTrue);
  });

  testWidgets('home screen starts in list mode and can switch to four-column grid',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const HadithiApp());
    await tester.pumpAndSettle();

    expect(find.text('كتب الحديث السبعة عشر'), findsOneWidget);
    expect(find.text('صحيح البخاري'), findsOneWidget);
    expect(find.text('صحيح مسلم'), findsOneWidget);

    await tester.tap(find.byTooltip('عرض شبكي'));
    await tester.pumpAndSettle();

    // The grid is built in groups of four; verify the first row's four titles.
    expect(find.text('صحيح البخاري'), findsOneWidget);
    expect(find.text('صحيح مسلم'), findsOneWidget);
    expect(find.text('سنن أبي داود'), findsOneWidget);
    expect(find.text('سنن النسائي'), findsOneWidget);
  });

  testWidgets('home exposes book filtering and direct hadith search', (tester) async {
    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const HadithiApp());
    await tester.pumpAndSettle();

    expect(find.text('ابحث عن كتاب أو مؤلف...'), findsOneWidget);
    expect(find.text('مدمجة'), findsOneWidget);
    expect(find.text('نسخة موسعة'), findsOneWidget);
    expect(find.text('الصحاح'), findsOneWidget);
    expect(find.text('السنن'), findsOneWidget);
    expect(find.text('المسانيد'), findsOneWidget);
    expect(find.text('الموطآت'), findsOneWidget);
    expect(find.text('المتون المختارة'), findsOneWidget);
    expect(find.text('حديث اليوم'), findsOneWidget);

    await tester.tap(find.byTooltip('بحث في الأحاديث'));
    await tester.pumpAndSettle();
    expect(find.text('البحث في الأحاديث'), findsOneWidget);
    expect(find.text('نطاق البحث: '), findsOneWidget);
    expect(find.text('كلمة أو عبارة أو رقم حديث'), findsOneWidget);
  });

  test('nested collection JSON parses Arabic hadiths and chapter names', () {
    final parsed = parseCollection(jsonEncode({
      'collection': {'id': 'fixture'},
      'books': [
        {
          'chapters': [
            {'chapter_number': 1, 'name_ar': 'باب النية'}
          ],
          'hadiths': [
            {
              'hadith_number': '1',
              'chapter_number': 1,
              'text_ar': 'إنما الأعمال بالنيات',
              'matn_ar': 'الأعمال بالنيات'
            }
          ]
        }
      ]
    }));
    expect(parsed, hasLength(1));
    expect(parsed.single.number, '1');
    expect(parsed.single.text, 'إنما الأعمال بالنيات');
    expect(parsed.single.chapter, 'باب النية');
    expect(parsed.single.searchText, contains('الأعمال بالنيات'));
    expect(parsed.single.explanation, isEmpty);
  });

  test('expanded collection JSON preserves its explanation field', () {
    final parsed = parseCollection(jsonEncode({
      'collection': {'id': 'bukhari'},
      'hadiths': [
        {
          'hadith_number': '1',
          'text_ar': 'نص الحديث المشكول',
          'explanation_ar': 'شرح مرفق من المصدر'
        }
      ]
    }));
    expect(parsed, hasLength(1));
    expect(parsed.single.text, 'نص الحديث المشكول');
    expect(parsed.single.explanation, 'شرح مرفق من المصدر');
  });

  test('flat collection JSON parses the forty hadith collections', () {
    final parsed = parseCollection(jsonEncode({
      'collection': {'id': 'nawawi40'},
      'hadiths': [
        {'hadith_number': '1', 'text_ar': 'حديث الأربعين'}
      ]
    }));
    expect(parsed, hasLength(1));
    expect(parsed.single.text, 'حديث الأربعين');
  });
}
