# مصادر بيانات حديثي — خطة الاستيراد

هذه الخطة تخص فرع `source-import-audit` ولا تغيّر بيانات الإصدار الحالي.

## المجموعات الـ17 المختارة

| مفتاح التطبيق | الكتاب | مصدر النص العربي |
|---|---|---|
| bukhari | صحيح البخاري | samt-qa/open-hadith-data |
| muslim | صحيح مسلم | samt-qa/open-hadith-data |
| abudawud | سنن أبي داود | samt-qa/open-hadith-data |
| tirmidhi | جامع الترمذي | samt-qa/open-hadith-data |
| nasai | سنن النسائي | samt-qa/open-hadith-data |
| ibnmajah | سنن ابن ماجه | samt-qa/open-hadith-data |
| malik | موطأ مالك | samt-qa/open-hadith-data |
| ahmad | مسند أحمد | samt-qa/open-hadith-data |
| darimi | سنن الدارمي | samt-qa/open-hadith-data |
| adabmufrad | الأدب المفرد | samt-qa/open-hadith-data |
| riyadussalihin | رياض الصالحين | Jaguar16/open-hadith-data |
| shamail | الشمائل المحمدية | Jaguar16/open-hadith-data |
| bulugh | بلوغ المرام | Jaguar16/open-hadith-data |
| mishkat | مشكاة المصابيح | Jaguar16/open-hadith-data |
| nawawi40 | الأربعون النووية | Jaguar16/open-hadith-data |
| qudsi40 | الأربعون القدسية | Jaguar16/open-hadith-data |
| shahwaliullah40 | أربعون شاه ولي الله | Jaguar16/open-hadith-data |

## الإصدارات المثبتة وبصمات التنزيل

- samt-qa/open-hadith-data: الإصدار `v0.1.0`، الحزمة `open-hadith-data-0.1.0.zip`.
  SHA-256: `7d3a5f32f9a509affbb6921b8bbeaf589261e844a1e9db2a2779ea7797f20d7d`.
- Jaguar16/open-hadith-data: الإصدار `v1.1.0`، الحزمة `collections-json.zip`.
  SHA-256: `13ffb061ea3afbfb009c015d76daf4a5c131fa966574f77ab8c2841a019972d2`.

## حدود الترخيص والمحتوى

- نصوص الأحاديث العربية التراثية ملك عام وفق بيانات المصدرين.
- بيانات samt التنظيمية ونتائج المقابلة والتصحيحات مرخصة CC BY 4.0؛ يجب ذكر المصدر.
- بيانات Jaguar المهيكلة مرخصة CC0، لكن الترجمات الإنجليزية من Sunnah.com مستثناة من ذلك.
- لن تُستورد الترجمات الإنجليزية أو الحواشي أو الشروح أو أحكام المحققين ضمن هذه المرحلة.
- بيانات samt المنشورة في الحزمة المثبتة بلا تشكيل؛ لن نُنشئ تشكيلًا آليًا وننسبه إلى طبعة محققة.
- لا تُحذف البيانات القديمة ولا تُستبدل في `main` قبل اكتمال الفحص والتحويل والاختبارات.

صيغة النسبة المطلوبة لبيانات samt:
> open-hadith-data by samt-qa — https://github.com/samt-qa/open-hadith-data — CC BY 4.0

المصادر:
- https://github.com/samt-qa/open-hadith-data
- https://github.com/Jaguar16/open-hadith-data
