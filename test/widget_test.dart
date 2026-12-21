import 'package:flutter_test/flutter_test.dart';
import 'package:hadithi/main.dart';

void main() {
  test('the app catalog contains all nine hadith books', () {
    expect(books.length, 9);
    expect(books.first.name, 'صحيح البخاري');
    expect(books[1].name, 'صحيح مسلم');
    expect(books.last.name, 'سنن الدارمي');
  });
}
