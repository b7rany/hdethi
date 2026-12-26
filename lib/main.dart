// ignore_for_file: deprecated_member_use

import 'dart:io';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

const appVersion = '1.2.2';
const appBuildNumber = '6';
const releasePageUrl = 'https://github.com/b7rany/hdethi/releases/latest';
const releaseApkUrl = 'https://github.com/b7rany/hdethi/releases/latest/download/app-release.apk';
const releaseNotes = <String>[
  'نقل بيانات الإعداد والبرمجة ورقم الإصدار إلى نهاية صفحة الإعدادات.',
  'إضافة صفحة «أهم التحديثات» التي تظهر تلقائيًا عند تثبيت إصدار جديد.',
  'إضافة رابط مباشر لصفحة الإصدار الجديد وتنزيل التطبيق.',
];


void main() => runApp(const HadithiApp());

class HadithBook {
  final String id, name, author, sourceId;
  final int expectedCount, expectedBytes, expandedCount, expandedBytes;
  const HadithBook(this.id, this.name, this.author, this.sourceId, this.expectedCount, this.expectedBytes,{this.expandedCount=0,this.expandedBytes=0});
  String get category {
    if (id == 'bukhari' || id == 'muslim') return 'الصحاح';
    if (['abu_dawud','tirmidhi','nasai','ibn_majah','darimi'].contains(id)) return 'السنن';
    if (id == 'musnad_ahmad') return 'المسانيد';
    if (id == 'muwatta_malik') return 'الموطآت';
    return 'المتون المختارة';
  }
}

const books = <HadithBook>[
  HadithBook('bukhari','صحيح البخاري','الإمام محمد بن إسماعيل البخاري','bukhari',7252,28891599,expandedCount:7008,expandedBytes:47454172),
  HadithBook('muslim','صحيح مسلم','الإمام مسلم بن الحجاج','muslim',3087,13130177,expandedCount:5362,expandedBytes:18940703),
  HadithBook('abu_dawud','سنن أبي داود','الإمام أبو داود السجستاني','abudawud',5274,18172195,expandedCount:4590,expandedBytes:23880251),
  HadithBook('tirmidhi','جامع الترمذي','الإمام محمد بن عيسى الترمذي','tirmidhi',3954,17089312,expandedCount:3891,expandedBytes:28674112),
  HadithBook('nasai','سنن النسائي','الإمام أحمد بن شعيب النسائي','nasai',5754,18724761,expandedCount:5662,expandedBytes:9269930),
  HadithBook('ibn_majah','سنن ابن ماجه','الإمام محمد بن يزيد ابن ماجه','ibnmajah',4339,13480111,expandedCount:4332,expandedBytes:8171560),
  HadithBook('muwatta_malik','موطأ الإمام مالك','الإمام مالك بن أنس','malik',1846,6767485,expandedCount:1594,expandedBytes:12256525),
  HadithBook('musnad_ahmad','مسند الإمام أحمد','الإمام أحمد بن حنبل','ahmad',1374,5404061,expandedCount:26363,expandedBytes:29426981),
  HadithBook('darimi','سنن الدارمي','الإمام عبد الله الدارمي','darimi',3406,7466042,expandedCount:3367,expandedBytes:3098725),
  HadithBook('adab','الأدب المفرد','الإمام محمد بن إسماعيل البخاري','adab',1322,4051108),
  HadithBook('riyadussalihin','رياض الصالحين','الإمام يحيى بن شرف النووي','riyadussalihin',1896,5173967),
  HadithBook('shamail','الشمائل المحمدية','الإمام محمد بن عيسى الترمذي','shamail',402,1230369),
  HadithBook('bulugh','بلوغ المرام','الإمام أحمد بن علي ابن حجر العسقلاني','bulugh',1557,3978055),
  HadithBook('mishkat','مشكاة المصابيح','الإمام محمد بن عبد الله الخطيب التبريزي','mishkat',5306,15575347),
  HadithBook('nawawi40','الأربعون النووية','الإمام يحيى بن شرف النووي','nawawi40',42,169258),
  HadithBook('qudsi40','الأربعون القدسية','أحاديث قدسية مختارة','qudsi40',40,191246),
  HadithBook('shahwaliullah40','أربعون شاه ولي الله','الإمام شاه ولي الله الدهلوي','shahwaliullah40',40,32024),
];
class Hadith {
  final String number, text, explanation, searchText, chapter;
  const Hadith(this.number,this.text,[this.explanation='', this.searchText='', this.chapter='']);
}


class BookStorage {
 static const expandedBookIds={'bukhari','muslim','abu_dawud','tirmidhi','nasai','ibn_majah','muwatta_malik','musnad_ahmad','darimi'};
 static bool isBundled(String id)=>true;
 static bool supportsExpanded(String id)=>expandedBookIds.contains(id);
 static String filename(HadithBook book)=>'${book.sourceId}.json';
 static String expandedFilename(HadithBook book)=>'${book.sourceId}_expanded.json';
 static Future<Directory> bookDir(String id) async {final root=await getApplicationDocumentsDirectory();final dir=Directory('${root.path}/hadithi_books/$id');if(!await dir.exists())await dir.create(recursive:true);return dir;}
 static Future<bool> isDownloaded(HadithBook book) async => true;
 static Future<bool> isExpandedDownloaded(HadithBook book) async {if(!supportsExpanded(book.id))return false;final d=await bookDir(book.id);return File('${d.path}/${expandedFilename(book)}').exists();}
 static Future<String> read(HadithBook book,String filename,{bool expanded=false}) async {
  if(!expanded)return rootBundle.loadString('data/hadith_v1/${book.sourceId}.json');
  if(!supportsExpanded(book.id))throw StateError('النسخة الموسعة غير متاحة لهذا الكتاب حاليًا');
  final d=await bookDir(book.id);final file=File('${d.path}/${expandedFilename(book)}');
  if(!await file.exists())throw StateError('النسخة الموسعة غير منزّلة');
  return file.readAsString();
 }
 static Future<void> delete(HadithBook book) async {final d=await bookDir(book.id);final file=File('${d.path}/${expandedFilename(book)}');if(await file.exists())await file.delete();}
 static Future<void> download(HadithBook book,{required void Function(double) onProgress}) async {
  if(!supportsExpanded(book.id))throw StateError('النسخة الموسعة غير متاحة لهذا الكتاب حاليًا');
  final d=await bookDir(book.id);
  const base='https://github.com/b7rany/hdethi/releases/download/hadith-data-v1.1.0/';
  final name=expandedFilename(book);
  final client=http.Client();
  final target=File('${d.path}/$name');
  final part=File('${d.path}/$name.part');
  try {
   if(await part.exists())await part.delete();
   final request=http.Request('GET',Uri.parse(base+Uri.encodeComponent(name)));
   request.headers['User-Agent']='Hadithi-Android';
   final response=await client.send(request).timeout(const Duration(seconds:120));
   if(response.statusCode!=200){await response.stream.drain<void>();throw HttpException('HTTP ${response.statusCode} for $name');}
   final total=response.contentLength??0;
   if(total<=0)throw const HttpException('ملف التنزيل فارغ أو حجمه غير معروف');
   var received=0;
   final out=part.openWrite();
   try {
    await for(final chunk in response.stream.timeout(const Duration(seconds:120))){
     out.add(chunk);received+=chunk.length;onProgress(received/total);
    }
    await out.flush();await out.close();
    if(received!=total)throw HttpException('حجم الملف المستلم غير مطابق: $name');
    final decoded=jsonDecode(await part.readAsString());
    if(decoded is! Map || decoded['collection']?['id']!=book.sourceId || (decoded['hadiths'] is! List || (decoded['hadiths'] as List).isEmpty))throw const FormatException('ملف النسخة الموسعة غير صالح');
    if(await target.exists())await target.delete();
    await part.rename(target.path);
   } catch(_){await out.close();if(await part.exists())await part.delete();rethrow;}
   onProgress(1);
  } catch(_){if(await part.exists())await part.delete();rethrow;}
  finally{client.close();}
 }
}

TextSpan highlightedHadithSpan(BuildContext context,String source,String query) {
 final q=normalizeSearchQuery(query);
 if(q.isEmpty)return TextSpan(text:source);
 final normalized=<String>[];
 final starts=<int>[],ends=<int>[];
 var offset=0;
 for(final rune in source.runes){
  final char=String.fromCharCode(rune);
  final start=offset;offset+=char.length;
  if((rune>=0x064B&&rune<=0x065F)||rune==0x0670||rune==0x0640)continue;
  if(rune>=0x0660&&rune<=0x0669){normalized.add(String.fromCharCode(rune-0x0660+48));starts.add(start);ends.add(offset);continue;}
  if(rune>=0x06F0&&rune<=0x06F9){normalized.add(String.fromCharCode(rune-0x06F0+48));starts.add(start);ends.add(offset);continue;}
  if((rune>=0x0621&&rune<=0x064A)||(rune>=48&&rune<=57)||rune==32){
   normalized.add(char);starts.add(start);ends.add(offset);
  }
 }
 final clean=normalized.join();
 final at=clean.indexOf(q);
 if(at<0||at+q.length>starts.length)return TextSpan(text:source);
 final from=starts[at],to=ends[at+q.length-1];
 final base=Theme.of(context).textTheme.bodyLarge?.copyWith(fontSize:17,height:1.9)??const TextStyle(fontSize:17,height:1.9);
 return TextSpan(style:base,children:[
  if(from>0)TextSpan(text:source.substring(0,from)),
  TextSpan(text:source.substring(from,to),style:base.copyWith(backgroundColor:const Color(0x66D8B66F),fontWeight:FontWeight.bold)),
  if(to<source.length)TextSpan(text:source.substring(to)),
 ]);
}

String normalizeSearchQuery(String value)=>value
 .replaceAll(RegExp(r'[\u064B-\u065F\u0670\u0640]'),'')
 .replaceAllMapped(RegExp(r'[٠-٩۰-۹]'),(m){final c=m[0]!.codeUnitAt(0);return String.fromCharCode(c>=0x06F0?c-0x06F0+48:c-0x0660+48);})
 .replaceAll(RegExp(r'[^\u0621-\u064A0-9 ]'),'')
 .replaceAll(RegExp(r'\s+'),' ').trim();

List<Hadith> parseCollection(String raw) {
 final root=jsonDecode(raw);
 if(root is! Map)throw const FormatException('Invalid collection JSON');
 final output=<Hadith>[];
 void addHadith(dynamic value,[String chapter='']) {
  if(value is! Map)return;
  final number=(value['hadith_number']??value['reference']??'').toString();
  final text=(value['text_ar']??value['matn_ar']??'').toString();
  if(text.trim().isEmpty)return;
  final explanation=(value['explanation_ar']??value['explanation']??'').toString();
  final search=' ${value['matn_ar']??''} ${value['text_ar']??''}';
  output.add(Hadith(number,text,explanation,search,chapter));
 }
 final booksData=root['books'];
 if(booksData is List){for(final book in booksData){if(book is Map&&book['hadiths'] is List){final chapters=<String,String>{};if(book['chapters'] is List){for(final ch in book['chapters']){if(ch is Map)chapters['${ch['chapter_number']}']=(ch['name_ar']??'').toString();}}for(final hadith in book['hadiths']){final chapter=chapters['${(hadith as Map)['chapter_number']}']??'';addHadith(hadith,chapter);}}}}
 final flat=root['hadiths'];
 if(flat is List){for(final hadith in flat){addHadith(hadith);}}
 if(output.isEmpty)throw const FormatException('No Arabic hadith records found');
 return output;
}
final ValueNotifier<ThemeMode> appThemeMode=ValueNotifier(ThemeMode.dark);
final ValueNotifier<double> readingFontSize=ValueNotifier(21);
ThemeData buildHadithiTheme(Brightness b)=>ThemeData(useMaterial3:true,brightness:b,scaffoldBackgroundColor:b==Brightness.dark?const Color(0xFF0D211B):const Color(0xFFF6F1E5),colorScheme:ColorScheme.fromSeed(seedColor:const Color(0xFFC9A45C),brightness:b),appBarTheme:AppBarTheme(backgroundColor:b==Brightness.dark?const Color(0xFF102A22):const Color(0xFFE9DFC9),foregroundColor:b==Brightness.dark?const Color(0xFFF4EBD8):const Color(0xFF263B30)),cardTheme:CardThemeData(color:b==Brightness.dark?const Color(0xFF17362B):const Color(0xFFFFFCF5),elevation:0,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(18))),fontFamily:'sans-serif');
class HadithiApp extends StatefulWidget {
 const HadithiApp({super.key});
 @override State<HadithiApp> createState()=>_HadithiAppState();
}
class _HadithiAppState extends State<HadithiApp>{
 @override void initState(){super.initState();SharedPreferences.getInstance().then((p){
  appThemeMode.value=p.getBool('dark_mode')==false?ThemeMode.light:ThemeMode.dark;
  readingFontSize.value=p.getDouble('reading_font_size')??21;
  final shown=p.getString('last_seen_release_version');
  if(shown!=appVersion){
   WidgetsBinding.instance.addPostFrameCallback((_) async {
    if(!mounted)return;
    await p.setString('last_seen_release_version',appVersion);
    if(!mounted)return;
    Navigator.of(context).push(MaterialPageRoute(builder:(_)=>const WhatsNewPage()));
   });
  }
 });}
 @override Widget build(BuildContext context)=>ValueListenableBuilder<ThemeMode>(valueListenable:appThemeMode,builder:(context,mode,_)=>MaterialApp(debugShowCheckedModeBanner:false,title:'حديثي',locale:const Locale('ar'),theme:buildHadithiTheme(Brightness.light),darkTheme:buildHadithiTheme(Brightness.dark),themeMode:mode,supportedLocales:const [Locale('ar'),Locale('en')],localizationsDelegates:GlobalMaterialLocalizations.delegates,builder:(context,child)=>Directionality(textDirection:Localizations.localeOf(context).languageCode=='ar'?TextDirection.rtl:TextDirection.ltr,child:child??const SizedBox.shrink()),home:const HomePage()));
}

class HomePage extends StatefulWidget {
 const HomePage({super.key}); @override State<HomePage> createState()=>_HomePageState();
}
class _HomePageState extends State<HomePage>{
 final search=TextEditingController();bool listMode=true;String filter='الكل';
 @override void dispose(){search.dispose();super.dispose();}
 void openSearch([String query=''])=>Navigator.push(context,MaterialPageRoute(builder:(_)=>GlobalSearchPage(initialQuery:query)));
 @override Widget build(BuildContext context){
  final q=search.text.trim();
  final visible=books.where((b){final match=b.name.contains(q)||b.author.contains(q);if(!match)return false;if(filter=='مدمجة')return true;if(filter=='نسخة موسعة')return BookStorage.supportsExpanded(b.id);if(filter!='الكل')return b.category==filter;return true;}).toList();
  return Scaffold(appBar:AppBar(title:const Text('حديثي',style:TextStyle(fontWeight:FontWeight.bold)),centerTitle:true,leadingWidth:104,
   leading:Directionality(textDirection:TextDirection.rtl,child:Row(mainAxisSize:MainAxisSize.min,children:[IconButton(tooltip:'المفضلة',icon:const Icon(Icons.bookmark),onPressed:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>const FavoritesPage()))),IconButton(tooltip:'بحث في الأحاديث',icon:const Icon(Icons.manage_search),onPressed:()=>openSearch())])),
   actions:[Directionality(textDirection:TextDirection.ltr,child:Row(mainAxisSize:MainAxisSize.min,children:[IconButton(tooltip:'الإعدادات',icon:const Icon(Icons.settings),onPressed:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>const SettingsPage()))),IconButton(tooltip:listMode?'عرض شبكي':'عرض قائمة',icon:Icon(listMode?Icons.grid_view:Icons.view_list),onPressed:()=>setState(()=>listMode=!listMode))]))]),
   body:ListView(padding:const EdgeInsets.fromLTRB(14,8,14,22),children:[
    Container(padding:const EdgeInsets.all(20),decoration:BoxDecoration(gradient:const LinearGradient(colors:[Color(0xFF1E4938),Color(0xFF102A22)]),borderRadius:BorderRadius.circular(22),border:Border.all(color:const Color(0xFFB99755).withOpacity(.45))),child:const Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text('السنة النبوية بين يديك',style:TextStyle(fontSize:21,fontWeight:FontWeight.bold,color:Color(0xFFF4EBD8))),SizedBox(height:8),Text('النسخة العادية من الكتب السبعة عشر تعمل دون إنترنت، ويمكنك تنزيل النسخة الموسعة بالتشكيل للكتب المتاحة.',style:TextStyle(color:Color(0xFFE0D2B5),height:1.6))])),
    const SizedBox(height:12),
    Card(child:ListTile(
      leading:const CircleAvatar(child:Icon(Icons.today)),
      title:const Text('حديث اليوم'),
      subtitle:const Text('حديث مختار يوميًا من صحيح البخاري وصحيح مسلم'),
      trailing:const Icon(Icons.chevron_left),
      onTap:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>const DailyHadithPage())),
    )),
    const SizedBox(height:16),
    TextField(controller:search,onChanged:(_)=>setState(()=>filter='الكل'),onSubmitted:openSearch,decoration:InputDecoration(hintText:'ابحث عن كتاب أو مؤلف...',prefixIcon:const Icon(Icons.search),suffixIcon:IconButton(tooltip:'بحث في نصوص الأحاديث',icon:const Icon(Icons.manage_search),onPressed:()=>openSearch(search.text)),filled:true,border:OutlineInputBorder(borderRadius:BorderRadius.circular(16),borderSide:BorderSide.none))),
    const SizedBox(height:10),SizedBox(height:42,child:ListView(scrollDirection:Axis.horizontal,children:[for(final item in ['الكل','مدمجة','نسخة موسعة','الصحاح','السنن','المسانيد','الموطآت','المتون المختارة'])Padding(padding:const EdgeInsetsDirectional.only(end:8),child:ChoiceChip(label:Text(item),selected:filter==item,onSelected:(_)=>setState(()=>filter=item)))])),
    const SizedBox(height:12),Row(children:[const Expanded(child:Text('كتب الحديث السبعة عشر',style:TextStyle(fontSize:19,fontWeight:FontWeight.bold))),Text('${visible.length} كتاب',style:TextStyle(color:Theme.of(context).colorScheme.secondary))]),
    const SizedBox(height:10),
    if(visible.isEmpty)const Padding(padding:EdgeInsets.all(24),child:Center(child:Text('لا توجد كتب مطابقة للبحث.')))
    else if(listMode) ...visible.map((b)=>Padding(padding:const EdgeInsets.only(bottom:8),child:_BookListTile(book:b)))
    else ...[for(var i=0;i<visible.length;i+=3)Padding(padding:const EdgeInsets.only(bottom:10),child:Row(crossAxisAlignment:CrossAxisAlignment.start,children:[for(var j=0;j<3;j++)... [if(j>0)const SizedBox(width:10),Expanded(child:i+j<visible.length?_BookCard(book:visible[i+j]):const SizedBox(height:184))]]) )],
    const SizedBox(height:14),
    FutureBuilder<SharedPreferences>(future:SharedPreferences.getInstance(),builder:(context,s){final id=s.data?.getString('last_hadith_id');final bid=s.data?.getString('last_book_id');if(id==null||bid==null)return const SizedBox.shrink();final book=books.firstWhere((x)=>x.id==bid,orElse:()=>books.first);return Card(child:ListTile(leading:const Icon(Icons.history,color:Color(0xFFD8B66F)),title:const Text('متابعة القراءة'),subtitle:Text('${book.name} • الحديث رقم $id'),onTap:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>BookPage(book:book,initialHadithId:id)))));}),
    Card(child:ListTile(leading:const Icon(Icons.bookmark_outline,color:Color(0xFFD8B66F)),title:const Text('الأحاديث المفضلة'),subtitle:const Text('ارجع إلى الأحاديث التي حفظتها'),trailing:const Icon(Icons.chevron_left),onTap:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>const FavoritesPage())))),
    Card(child:ListTile(leading:const Icon(Icons.history,color:Color(0xFFD8B66F)),title:const Text('سجل القراءة'),subtitle:const Text('الأحاديث التي فتحتها مؤخرًا'),trailing:const Icon(Icons.chevron_left),onTap:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>const ReadingHistoryPage())))),
   ]));
 }
}
class DailyHadithPage extends StatelessWidget {
 const DailyHadithPage({super.key});
 Future<({HadithBook book, Hadith hadith})> loadDaily() async {
  final available=<({HadithBook book, Hadith hadith})>[];
  for(final id in ['bukhari','muslim']){
   final book=books.firstWhere((b)=>b.id==id);
   final parsed=parseCollection(await BookStorage.read(book,BookStorage.filename(book)));
   available.addAll(parsed.map((h)=>(book:book,hadith:h)));
  }
  if(available.isEmpty)throw StateError('لا توجد أحاديث متاحة');
  final today=DateTime.now();
  final dayNumber=today.difference(DateTime(2024,1,1)).inDays.abs();
  return available[dayNumber%available.length];
 }
 @override Widget build(BuildContext context)=>Scaffold(
  appBar:AppBar(title:const Text('حديث اليوم')),
  body:FutureBuilder<({HadithBook book, Hadith hadith})>(
   future:loadDaily(),
   builder:(context,s){
    if(s.connectionState!=ConnectionState.done)return const Center(child:CircularProgressIndicator());
    if(s.hasError||!s.hasData)return const Center(child:Text('تعذر تحميل حديث اليوم.'));
    final item=s.data!;
    return ListView(padding:const EdgeInsets.all(12),children:[
     Card(child:Padding(padding:const EdgeInsets.all(18),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      const Text('حديث اليوم',style:TextStyle(fontSize:20,fontWeight:FontWeight.bold,color:Color(0xFFD8B66F))),
      const SizedBox(height:8),
      Text(item.book.name,style:Theme.of(context).textTheme.titleMedium),
      const SizedBox(height:16),
      Text(item.hadith.text,style:TextStyle(fontSize:readingFontSize.value,height:2.0)),
      if(item.hadith.chapter.isNotEmpty)Padding(padding:const EdgeInsets.only(top:12),child:Text(item.hadith.chapter,style:Theme.of(context).textTheme.bodySmall)),
      const SizedBox(height:16),
      Align(alignment:AlignmentDirectional.centerEnd,child:FilledButton.icon(
       onPressed:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>HadithPage(book:item.book,hadith:item.hadith))),
       icon:const Icon(Icons.menu_book),label:const Text('فتح الحديث وأدواته'),
      )),
     ]))),
     const Padding(padding:EdgeInsets.all(12),child:Text('يُختار الحديث تلقائيًا بحسب تاريخ اليوم من الكتابين المدمجين، ويعمل دون اتصال بالإنترنت.',textAlign:TextAlign.center)),
    ]);
   },
  ),
 );
}

class _BookListTile extends StatelessWidget{
 final HadithBook book;const _BookListTile({required this.book});
 @override Widget build(BuildContext context)=>Card(child:ListTile(leading:const Icon(Icons.menu_book_rounded,color:Color(0xFFD8B66F),size:32),title:Text(book.name,style:const TextStyle(fontWeight:FontWeight.bold)),subtitle:Text(book.author),trailing:FutureBuilder<bool>(future:BookStorage.isDownloaded(book),builder:(context,s)=>Icon(BookStorage.isBundled(book.id)?Icons.offline_pin:s.data==true?Icons.check_circle:Icons.download,color:const Color(0xFFD8B66F))),onTap:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>BookPage(book:book)))));
}

class _BookCard extends StatelessWidget {
  final HadithBook book;
  const _BookCard({required this.book});
  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.onSurface;
    final secondary = Theme.of(context).colorScheme.onSurfaceVariant;
    return SizedBox(height:184, child: Card(
      clipBehavior:Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => BookPage(book:book))),
        child: Padding(padding: const EdgeInsets.symmetric(horizontal:5, vertical:12),
          child: Column(mainAxisAlignment:MainAxisAlignment.start,children: [
            Container(width:48,height:48,decoration:BoxDecoration(color:const Color(0xFFD8B66F).withOpacity(.16),borderRadius:BorderRadius.circular(14)),child:const Icon(Icons.menu_book_rounded,size:30,color:Color(0xFFD8B66F))),
            const SizedBox(height:8),
            Text(book.name,textAlign:TextAlign.center,maxLines:2,overflow:TextOverflow.ellipsis,style:TextStyle(fontWeight:FontWeight.bold,fontSize:13,color:primary,height:1.3)),
            const SizedBox(height:4),
            Expanded(child:Text(book.author,textAlign:TextAlign.center,maxLines:2,overflow:TextOverflow.ellipsis,style:TextStyle(fontSize:10,color:secondary,height:1.25))),
            FutureBuilder<bool>(future:BookStorage.isDownloaded(book),builder:(context,s){final ready=s.data==true;final bundled=BookStorage.isBundled(book.id);return Row(mainAxisAlignment:MainAxisAlignment.center,children:[Icon(bundled?Icons.offline_pin:ready?Icons.check_circle:Icons.download,size:13,color:bundled||ready?Colors.green:const Color(0xFFD8B66F)),const SizedBox(width:3),Flexible(child:Text(bundled?'مدمج':ready?'تم التنزيل':'تنزيل',maxLines:1,overflow:TextOverflow.ellipsis,style:TextStyle(fontSize:10,color:secondary)))]);}),
          ])),
      ),
    ));
  }
}

class DownloadBookPage extends StatefulWidget {
 final HadithBook book;const DownloadBookPage({super.key,required this.book});
 @override State<DownloadBookPage> createState()=>_DownloadBookPageState();
}
class _DownloadBookPageState extends State<DownloadBookPage>{
 bool checking=true,downloading=false,downloaded=false;double progress=0;String? error;
 @override void initState(){super.initState();check();}
 Future<void> check() async {final ok=await BookStorage.isExpandedDownloaded(widget.book);if(mounted)setState(() { downloaded=ok; checking=false; });}
 Future<void> start() async {setState(() { downloading=true; error=null; progress=0; });try{await BookStorage.download(widget.book,onProgress:(v){if(mounted)setState(() { progress=v; });});if(mounted)setState(() { downloaded=true; downloading=false; });}catch(e){if(mounted)setState(() { downloading=false; error='تعذر إكمال التنزيل. تحقق من الاتصال وحاول مجددًا.'; });}}
 Future<void> remove() async {await BookStorage.delete(widget.book);if(mounted)setState(() { downloaded=false; });}
 @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:Text('${widget.book.name} • النسخة الموسعة')),body:Center(child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:440),child:Padding(padding:const EdgeInsets.all(22),child:Column(mainAxisSize:MainAxisSize.min,children:[
  const Icon(Icons.menu_book_rounded,size:76,color:Color(0xFFD8B66F)),const SizedBox(height:16),Text(widget.book.name,style:const TextStyle(fontSize:22,fontWeight:FontWeight.bold)),const SizedBox(height:8),Text(widget.book.author),
  const SizedBox(height:20),Text('النسخة الموسعة بالتشكيل • ${widget.book.expandedCount} سجل • الحجم ${ (widget.book.expandedBytes / (1024 * 1024)).toStringAsFixed(2)} MB'),
  const Padding(padding:EdgeInsets.only(top:8),child:Text('ملاحظة: النسخة الموسعة من مصدر مستقل؛ لذلك قد يختلف عدد السجلات وترقيمها عن النسخة العادية.',textAlign:TextAlign.center,style:TextStyle(fontSize:12,height:1.5,color:Colors.orange))),
  if(widget.book.id=='musnad_ahmad')const Padding(padding:EdgeInsets.only(top:8),child:Text('النسخة العادية تضم 1,374 حديثًا في 8 كتب، أما ملف النسخة الموسعة فيضم 26,363 سجلًا. يلزم التحقق العلمي من اكتمال كل مصدر.',textAlign:TextAlign.center,style:TextStyle(color:Colors.orange,height:1.5))),
  const SizedBox(height:18),
  if(!BookStorage.supportsExpanded(widget.book.id))const Text('لا يتوفر مصدر موثوق للنسخة الموسعة من هذا الكتاب حتى الآن.')
  else if(checking)const CircularProgressIndicator()
  else if(downloading)...[LinearProgressIndicator(value:progress),const SizedBox(height:10),Text('جارٍ التنزيل ${(progress*100).toStringAsFixed(0)}%')]
  else if(downloaded)...[const Icon(Icons.check_circle,color:Colors.green,size:30),const Text('النسخة الموسعة محفوظة على جهازك ويمكن تصفحها والبحث فيها دون إنترنت.'),const SizedBox(height:12),FilledButton.icon(onPressed:()=>Navigator.pushReplacement(context,MaterialPageRoute(builder:(_)=>BookPage(book:widget.book,initialExpanded:true))),icon:const Icon(Icons.menu_book),label:const Text('فتح النسخة الموسعة')),TextButton(onPressed:remove,child:const Text('حذف النسخة المحفوظة'))]
  else FilledButton.icon(onPressed:start,icon:const Icon(Icons.download),label:const Text('تنزيل النسخة الموسعة وحفظها دون إنترنت')),
  if(error!=null)Padding(padding:const EdgeInsets.only(top:12),child:Text(error!,style:const TextStyle(color:Colors.red)))
 ])))));
}


class BookPage extends StatefulWidget {
  final HadithBook book; final String? initialHadithId; final bool initialExpanded;
  const BookPage({super.key,required this.book,this.initialHadithId,this.initialExpanded=false});
  @override State<BookPage> createState()=>_BookPageState();
}
class _BookPageState extends State<BookPage> {
  final search=TextEditingController();
  List<Hadith> items=[];
  bool loading=true, failed=false, expanded=false;
  @override void initState(){super.initState();expanded=widget.initialExpanded;load();}
  @override void dispose(){search.dispose();super.dispose();}
  Future<void> load() async {
    if(mounted)setState(()=>loading=true);
    try {
      final raw=await BookStorage.read(widget.book,BookStorage.filename(widget.book),expanded:expanded);
      final parsed=parseCollection(raw);
      if(!mounted)return;
      setState(() { items=parsed; failed=false; });
      final target=widget.initialHadithId;if(target!=null){final at=parsed.indexWhere((h)=>h.number==target);if(at>=0)WidgetsBinding.instance.addPostFrameCallback((_){if(mounted)Navigator.push(context,MaterialPageRoute(builder:(_)=>HadithPage(book:widget.book,hadith:parsed[at])));});}
    } catch(_){if(mounted)setState(()=>failed=true);}
    if(mounted)setState(()=>loading=false);
  }
  Future<void> toggleEdition() async {
    if(expanded){setState(()=>expanded=false);await load();return;}
    if(!BookStorage.supportsExpanded(widget.book.id)){if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('النسخة الموسعة غير متاحة لهذا الكتاب حاليًا.')));return;}
    if(!await BookStorage.isExpandedDownloaded(widget.book)){if(mounted)Navigator.push(context,MaterialPageRoute(builder:(_)=>DownloadBookPage(book:widget.book)));return;}
    if(mounted)setState(()=>expanded=true);
    await load();
  }
  String normalize(String s)=>normalizeSearchQuery(s);
  @override Widget build(BuildContext context){
    final q=normalize(search.text);
    final visible=q.isEmpty?items:items.where((h)=>normalize(h.searchText).contains(q)||h.number==q).toList();
    return Scaffold(appBar:AppBar(title:Text('${widget.book.name}${expanded?' • الموسعة':''}'),actions:[IconButton(tooltip:expanded?'العودة للنسخة العادية':'تنزيل/عرض النسخة الموسعة',icon:Icon(expanded?Icons.text_fields:Icons.text_format),onPressed:toggleEdition)]),body:Column(children:[
      Padding(padding:const EdgeInsets.all(12),child:TextField(controller:search,onChanged:(_)=>setState((){}),decoration:InputDecoration(hintText:'ابحث في أحاديث ${widget.book.name}',prefixIcon:const Icon(Icons.search),filled:true,fillColor:const Color(0xFF17362B),border:OutlineInputBorder(borderRadius:BorderRadius.circular(16),borderSide:BorderSide.none)))),
      if(widget.book.id=='musnad_ahmad')Padding(padding:const EdgeInsets.symmetric(horizontal:14,vertical:6),child:Text(expanded?'تنبيه: تحتوي النسخة الموسعة على 26,363 سجلًا بحسب ملف المصدر، ولا نجزم باكتمالها مقارنة بجميع طبعات المسند.':'تنبيه: تحتوي النسخة العادية على 1,374 حديثًا في 8 كتب فقط، ولا تمثل المسند كاملًا.',style:const TextStyle(color:Colors.orange,height:1.5))),
      Expanded(child:loading?const Center(child:CircularProgressIndicator()):failed?const Center(child:Text('تعذر فتح بيانات هذا الكتاب.')):ListView.builder(itemCount:visible.length,itemBuilder:(context,index){final h=visible[index];return HadithTile(book:widget.book,hadith:h);})),
      if(!loading&&!failed)Padding(padding:const EdgeInsets.all(8),child:Text('${visible.length} حديث',style:const TextStyle(color:Color(0xFFB8C9BE)))),
    ]));
  }
}

class HadithTile extends StatelessWidget {
  final HadithBook book; final Hadith hadith; final String? highlightQuery;
  const HadithTile({super.key,required this.book,required this.hadith,this.highlightQuery});
  @override Widget build(BuildContext context)=>Card(margin:const EdgeInsets.fromLTRB(12,4,12,8),child:InkWell(borderRadius:BorderRadius.circular(18),onTap:() async {final p=await SharedPreferences.getInstance();await p.setString('last_book_id',book.id);await p.setString('last_hadith_id',hadith.number);final history=p.getStringList('reading_history')??[];final key='${book.id}:${hadith.number}';history.remove(key);history.insert(0,key);await p.setStringList('reading_history',history.take(100).toList());if(context.mounted)Navigator.push(context,MaterialPageRoute(builder:(_)=>HadithPage(book:book,hadith:hadith)));},child:Padding(padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    Row(children:[Text('حديث رقم ${hadith.number}',style:const TextStyle(color:Color(0xFFD8B66F),fontWeight:FontWeight.bold)),const Spacer(),const Icon(Icons.open_in_new,size:16,color:Color(0xFFB8C9BE))]),
    if(hadith.chapter.isNotEmpty)Padding(padding:const EdgeInsets.only(top:5),child:Text(hadith.chapter,style:const TextStyle(fontSize:12,color:Color(0xFFB8C9BE)))),
    const SizedBox(height:10),Text.rich(highlightQuery==null?TextSpan(text:hadith.text,style:const TextStyle(fontSize:17,height:1.9,color:Color(0xFFF4EBD8))):highlightedHadithSpan(context,hadith.text,highlightQuery!),maxLines:4,overflow:TextOverflow.ellipsis),
  ]))));
}

class HadithPage extends StatefulWidget {
 final HadithBook book; final Hadith hadith;
 const HadithPage({super.key,required this.book,required this.hadith});
 @override State<HadithPage> createState()=>_HadithPageState();
}
class _HadithPageState extends State<HadithPage>{
 bool favorite=false,loadingFavorite=true;
 String get favoriteId=>'${widget.book.id}:${widget.hadith.number}';
 @override void initState(){super.initState();loadFavorite();}
 Future<void> loadFavorite() async {final p=await SharedPreferences.getInstance();if(mounted)setState(()=>favorite=(p.getStringList('favorites')??[]).contains(favoriteId));if(mounted)setState(()=>loadingFavorite=false);}
 Future<void> toggleFavorite() async {
  final p=await SharedPreferences.getInstance();final values=p.getStringList('favorites')??[];
  if(values.contains(favoriteId)){values.remove(favoriteId);}else{values.add(favoriteId);}
  await p.setStringList('favorites',values);if(mounted)setState(()=>favorite=values.contains(favoriteId));
  if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(favorite?'أضيف الحديث إلى المفضلة':'أزيل الحديث من المفضلة')));
 }
 String get shareText=>'${widget.book.name}\nالحديث رقم ${widget.hadith.number}\n\n${widget.hadith.text}\n\nالمصدر: تطبيق حديثي';
 Future<void> copyHadith() async {await Clipboard.setData(ClipboardData(text:shareText));if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('نُسخ الحديث مع اسم الكتاب ورقمه')));}
 Future<void> shareHadith() async {await Share.share(shareText,subject:'حديث من ${widget.book.name}');}
 @override Widget build(BuildContext context)=>Scaffold(
  appBar:AppBar(title:Text('${widget.book.name} • ${widget.hadith.number}'),actions:[
   IconButton(tooltip:'مشاركة الحديث',icon:const Icon(Icons.share_outlined),onPressed:shareHadith),
   IconButton(tooltip:'نسخ الحديث',icon:const Icon(Icons.copy),onPressed:copyHadith),
   IconButton(tooltip:favorite?'إزالة من المفضلة':'إضافة إلى المفضلة',icon:Icon(favorite?Icons.bookmark:Icons.bookmark_border),onPressed:loadingFavorite?null:toggleFavorite),
  ]),
  body:ListView(padding:const EdgeInsets.fromLTRB(20,18,20,28),children:[
   Row(children:[Expanded(child:Text(widget.book.name,style:const TextStyle(color:Color(0xFFD8B66F),fontWeight:FontWeight.bold))),Text('رقم ${widget.hadith.number}',style:Theme.of(context).textTheme.labelLarge)]),
   if(widget.hadith.chapter.isNotEmpty)...[const SizedBox(height:14),Container(padding:const EdgeInsets.all(12),decoration:BoxDecoration(color:Theme.of(context).colorScheme.surfaceContainerHighest,borderRadius:BorderRadius.circular(12)),child:Text('الباب: ${widget.hadith.chapter}',style:const TextStyle(fontWeight:FontWeight.w600)))],
   const SizedBox(height:22),
   ValueListenableBuilder<double>(valueListenable:readingFontSize,builder:(context,size,_)=>Text(widget.hadith.text,style:TextStyle(fontSize:size,height:2.15,color:Theme.of(context).brightness==Brightness.dark?const Color(0xFFF4EBD8):const Color(0xFF263B30)))),
   if(widget.hadith.explanation.isNotEmpty)...[const SizedBox(height:28),const Divider(),const Text('الشرح الوارد في المصدر',style:TextStyle(fontSize:18,fontWeight:FontWeight.bold,color:Color(0xFFD8B66F))),const SizedBox(height:10),ValueListenableBuilder<double>(valueListenable:readingFontSize,builder:(context,size,_)=>Text(widget.hadith.explanation,style:TextStyle(fontSize:size-2,height:1.9,color:Theme.of(context).brightness==Brightness.dark?const Color(0xFFE0D2B5):const Color(0xFF39483E))))],
   const SizedBox(height:26),
   Card(child:Padding(padding:const EdgeInsets.all(14),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    const Text('أدوات القراءة',style:TextStyle(fontWeight:FontWeight.bold)),
    const SizedBox(height:8),
    ValueListenableBuilder<double>(valueListenable:readingFontSize,builder:(context,size,_)=>Row(children:[
     const Icon(Icons.text_decrease),Expanded(child:Slider(min:16,max:32,divisions:8,value:size,onChanged:(v)async{readingFontSize.value=v;final p=await SharedPreferences.getInstance();await p.setDouble('reading_font_size',v);})),const Icon(Icons.text_increase),const SizedBox(width:6),Text(size.toInt().toString()),
    ])),
   ]))),
   const SizedBox(height:12),
   const Text('تنبيه: الشرح المعروض هو النص المرفق مع قاعدة البيانات، وليس حكمًا حديثيًا مستقلًا.',style:TextStyle(color:Color(0xFFB8C9BE),height:1.7)),
  ]),
 );
}

class DownloadsPage extends StatefulWidget {
 const DownloadsPage({super.key});
 @override State<DownloadsPage> createState()=>_DownloadsPageState();
}
class _DownloadsPageState extends State<DownloadsPage>{
 late Future<List<HadithBook>> future;
 @override void initState(){super.initState();future=load();}
 Future<List<HadithBook>> load() async {final found=<HadithBook>[];for(final b in books){if(await BookStorage.isExpandedDownloaded(b))found.add(b);}return found;}
 Future<void> remove(HadithBook book) async {await BookStorage.delete(book);if(mounted)setState(()=>future=load());}
 @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('إدارة التنزيلات')),body:FutureBuilder<List<HadithBook>>(future:future,builder:(context,s){
  if(s.connectionState!=ConnectionState.done)return const Center(child:CircularProgressIndicator());
  final saved=s.data??[];
  if(saved.isEmpty)return const Center(child:Padding(padding:EdgeInsets.all(24),child:Text('لا توجد نسخ موسعة محفوظة حاليًا. النسخ العادية للكتب السبعة عشر مدمجة في التطبيق.',textAlign:TextAlign.center,style:TextStyle(height:1.7))));
  final total=saved.fold<int>(0,(sum,b)=>sum+b.expandedBytes);
  return Column(children:[
   Padding(padding:const EdgeInsets.all(14),child:Card(child:ListTile(leading:const Icon(Icons.storage),title:Text('${saved.length} كتاب محفوظ'),subtitle:Text('الحجم التقريبي: ${(total/1048576).toStringAsFixed(1)} MB')))),
   Expanded(child:ListView.builder(itemCount:saved.length,itemBuilder:(context,i){final b=saved[i];return Card(child:ListTile(leading:const Icon(Icons.offline_pin,color:Colors.green),title:Text(b.name),subtitle:Text('نسخة موسعة • ${(b.expandedBytes/1048576).toStringAsFixed(1)} MB • ${b.expandedCount} سجل'),trailing:IconButton(tooltip:'حذف التنزيل',icon:const Icon(Icons.delete_outline),onPressed:()=>showDialog<void>(context:context,builder:(dialogContext)=>AlertDialog(title:const Text('حذف الكتاب؟'),content:Text('سيُحذف ${b.name} من الجهاز، ويمكن تنزيله مجددًا لاحقًا.'),actions:[TextButton(onPressed:()=>Navigator.pop(dialogContext),child:const Text('إلغاء')),FilledButton(onPressed:(){Navigator.pop(dialogContext);remove(b);},child:const Text('حذف'))])))));})),
  ]);
 }));
}

class SettingsPage extends StatelessWidget {
 const SettingsPage({super.key});
 Future<void> saveMode(bool dark) async {appThemeMode.value=dark?ThemeMode.dark:ThemeMode.light;final p=await SharedPreferences.getInstance();await p.setBool('dark_mode',dark);}
 Future<void> saveFont(double size) async {readingFontSize.value=size;final p=await SharedPreferences.getInstance();await p.setDouble('reading_font_size',size);}
 @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('الإعدادات')),body:ListView(padding:const EdgeInsets.all(18),children:[
  ValueListenableBuilder<ThemeMode>(valueListenable:appThemeMode,builder:(context,mode,_)=>SwitchListTile(title:const Text('الوضع الليلي'),subtitle:const Text('التبديل بين المظهر الداكن والنهاري'),value:mode==ThemeMode.dark,onChanged:saveMode)),
  Card(child:ListTile(leading:const Icon(Icons.download_for_offline),title:const Text('إدارة النسخ الموسعة'),subtitle:const Text('عرض النسخ الموسعة المحفوظة وحذفها أو إعادة تنزيلها'),trailing:const Icon(Icons.chevron_left),onTap:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>const DownloadsPage())))),
  const Divider(),const ListTile(title:Text('حجم خط القراءة'),subtitle:Text('تحكم بحجم نص الحديث والشرح')),
  ValueListenableBuilder<double>(valueListenable:readingFontSize,builder:(context,size,_)=>Column(children:[Slider(min:16,max:32,divisions:8,value:size,onChanged:saveFont),Text('معاينة حجم الخط',style:TextStyle(fontSize:size))])),
  const Divider(),const ListTile(leading:Icon(Icons.offline_pin),title:Text('العمل دون إنترنت'),subtitle:Text('النسخة العادية للكتب السبعة عشر مدمجة. ويمكن تنزيل النسخة الموسعة بالتشكيل للكتب التي يتوفر لها مصدر موثوق.')),
  const ListTile(leading:Icon(Icons.info_outline),title:Text('مصدر البيانات'),subtitle:Text('Jaguar16/Open-Hadith-Data v1.1.0 — النص العربي والبيانات المهيكلة.')),
  const Divider(),
  const SizedBox(height:8),
  const Center(child:Text('إعداد وبرمجة: طارق البحراني',style:TextStyle(color:Color(0xFF82988C),fontSize:13,fontWeight:FontWeight.w600))),
  const SizedBox(height:5),
  Center(child:Text('الإصدار $appVersion • رقم البناء $appBuildNumber',style:TextStyle(color:Theme.of(context).colorScheme.secondary,fontSize:12))),
 ]));
}


class WhatsNewPage extends StatelessWidget {
 const WhatsNewPage({super.key});
 Future<void> openLink(BuildContext context,String value) async {
  if(!await launchUrl(Uri.parse(value),mode:LaunchMode.externalApplication) && context.mounted){
   ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('تعذر فتح الرابط. تحقق من اتصال الإنترنت.')));
  }
 }
 @override Widget build(BuildContext context)=>Scaffold(
  appBar:AppBar(title:const Text('أهم التحديثات')),
  body:ListView(padding:const EdgeInsets.all(20),children:[
   Card(child:Padding(padding:const EdgeInsets.all(18),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    const Icon(Icons.system_update_alt,size:38,color:Color(0xFFD8B66F)),
    const SizedBox(height:10),
    const Text('حديثي — تحديث جديد',style:TextStyle(fontSize:21,fontWeight:FontWeight.bold)),
    const SizedBox(height:6),
    Text('الإصدار $appVersion • رقم البناء $appBuildNumber',style:Theme.of(context).textTheme.bodyMedium),
   ]))),
   const SizedBox(height:18),
   const Text('ما الجديد؟',style:TextStyle(fontSize:18,fontWeight:FontWeight.bold)),
   const SizedBox(height:10),
   for(final note in releaseNotes)ListTile(contentPadding:EdgeInsets.zero,leading:const Icon(Icons.check_circle_outline,color:Color(0xFFD8B66F)),title:Text(note)),
   const SizedBox(height:18),
   FilledButton.icon(onPressed:()=>openLink(context,releaseApkUrl),icon:const Icon(Icons.download),label:const Text('تنزيل أحدث إصدار')),
   OutlinedButton.icon(onPressed:()=>openLink(context,releasePageUrl),icon:const Icon(Icons.open_in_new),label:const Text('صفحة الإصدار والتفاصيل')),
  ]),
 );
}

class GlobalSearchPage extends StatefulWidget {
 final String initialQuery;const GlobalSearchPage({super.key,this.initialQuery=''});
 @override State<GlobalSearchPage> createState()=>_GlobalSearchPageState();
}
class _GlobalSearchPageState extends State<GlobalSearchPage>{
 final controller=TextEditingController();final results=<({HadithBook book,Hadith hadith})>[];
 bool searching=false,searched=false;String? selectedBook;
 String norm(String s)=>normalizeSearchQuery(s);
 @override void initState(){super.initState();controller.text=widget.initialQuery;}
 int relevance(HadithBook book, Hadith hadith, String q) {
  final number = norm(hadith.number);
  final text = norm(hadith.text);
  final chapter = norm(hadith.chapter);
  final searchText = norm(hadith.searchText);
  if (number == q) return 1000;
  if (text == q || searchText.trim() == q) return 900;
  if (text.startsWith(q)) return 700;
  if (text.contains(q)) return 600;
  if (chapter.contains(q)) return 400;
  if (searchText.contains(q)) return 300;
  return 0;
 }
 Future<void> searchAll() async {
  final q=norm(controller.text);
  if(q.isEmpty||searching)return;
  FocusManager.instance.primaryFocus?.unfocus();
  setState((){searching=true;searched=true;results.clear();});
  final targets=selectedBook==null?books:books.where((b)=>b.id==selectedBook).toList();
  final ranked=<({HadithBook book,Hadith hadith, int score})>[];
  for(final book in targets){
   try{
    if(!await BookStorage.isDownloaded(book))continue;
    final parsed=parseCollection(await BookStorage.read(book,BookStorage.filename(book)));
    for(final h in parsed){
     final score=relevance(book,h,q);
     if(score>0)ranked.add((book:book,hadith:h,score:score));
    }
   }catch(_){}
   if(mounted)setState((){});
  }
  ranked.sort((a,b){
   final byScore=b.score.compareTo(a.score);
   if(byScore!=0)return byScore;
   final byBook=a.book.name.compareTo(b.book.name);
   return byBook!=0?byBook:a.hadith.number.compareTo(b.hadith.number);
  });
  if(mounted){
   results.addAll(ranked.take(100).map((r)=>(book:r.book,hadith:r.hadith)));
   final prefs=await SharedPreferences.getInstance();
   final recent=prefs.getStringList('recent_hadith_searches')??[];
   recent.remove(q);recent.insert(0,q);
   await prefs.setStringList('recent_hadith_searches',recent.take(8).toList());
   setState(()=>searching=false);
  }
 }
 @override void dispose(){controller.dispose();super.dispose();}
 @override Widget build(BuildContext context){
  return Scaffold(appBar:AppBar(title:const Text('البحث في الأحاديث')),body:Column(children:[
   Padding(padding:const EdgeInsets.fromLTRB(12,12,12,6),child:TextField(controller:controller,onSubmitted:(_)=>searchAll(),textInputAction:TextInputAction.search,decoration:InputDecoration(hintText:'كلمة أو عبارة أو رقم حديث',prefixIcon:const Icon(Icons.search),suffixIcon:IconButton(tooltip:'مسح البحث',icon:const Icon(Icons.close),onPressed:()=>setState((){controller.clear();searched=false;results.clear();})),border:OutlineInputBorder(borderRadius:BorderRadius.circular(14))))),
   Padding(padding:const EdgeInsets.symmetric(horizontal:12),child:Row(children:[const Text('نطاق البحث: '),Expanded(child:DropdownButton<String?>(isExpanded:true,value:selectedBook,hint:const Text('كل الكتب المتاحة'),items:[const DropdownMenuItem<String?>(value:null,child:Text('كل الكتب المتاحة')),for(final book in books)DropdownMenuItem<String?>(value:book.id,child:Text(book.name))],onChanged:(v)=>setState(()=>selectedBook=v))),IconButton(onPressed:searching?null:searchAll,tooltip:'ابدأ البحث',icon:const Icon(Icons.search))])),
   Padding(padding:const EdgeInsets.fromLTRB(14,0,14,8),child:Align(alignment:Alignment.centerRight,child:Text('يبحث دون إنترنت في النسخة العادية المدمجة للكتب السبعة عشر.',style:Theme.of(context).textTheme.bodySmall))),
   if(searching)const LinearProgressIndicator(),
   Expanded(child:!searched?FutureBuilder<SharedPreferences>(future:SharedPreferences.getInstance(),builder:(context,s){final recent=s.data?.getStringList('recent_hadith_searches')??[];if(recent.isEmpty)return const Center(child:Text('اكتب كلمة أو رقم حديث لبدء البحث.'));return ListView(padding:const EdgeInsets.all(16),children:[const Text('عمليات البحث الأخيرة',style:TextStyle(fontWeight:FontWeight.bold)),const SizedBox(height:8),for(final q in recent)ListTile(dense:true,leading:const Icon(Icons.history),title:Text(q),onTap:(){controller.text=q;searchAll();})]);}):searching&&results.isEmpty?const Center(child:Text('جارٍ البحث في الكتب المتاحة...')):results.isEmpty?const Center(child:Text('لا توجد نتائج مطابقة في الكتب المتاحة.')):ListView(children:results.map((r)=>HadithTile(book:r.book,hadith:r.hadith,highlightQuery:controller.text)).toList())),
   if(results.length>=100)const Padding(padding:EdgeInsets.all(8),child:Text('عُرضت أول 100 نتيجة. حدّد كتابًا أو استخدم عبارة أدق.')),
  ]));
 }
}
class ReadingHistoryPage extends StatefulWidget {
 const ReadingHistoryPage({super.key});
 @override State<ReadingHistoryPage> createState()=>_ReadingHistoryPageState();
}
class _ReadingHistoryPageState extends State<ReadingHistoryPage> {
 List<({HadithBook book,Hadith hadith})> entries=[];
 bool loading=true;
 @override void initState(){super.initState();load();}
 Future<void> load() async {
  final prefs=await SharedPreferences.getInstance();
  final ids=prefs.getStringList('reading_history')??[];
  final found=<({HadithBook book,Hadith hadith})>[];
  for(final id in ids){
   final parts=id.split(':');if(parts.length!=2)continue;
   final index=books.indexWhere((b)=>b.id==parts.first);if(index<0)continue;
   final book=books[index];
   try{
    if(!await BookStorage.isDownloaded(book))continue;
    final parsed=parseCollection(await BookStorage.read(book,BookStorage.filename(book)));
    final at=parsed.indexWhere((h)=>h.number==parts[1]);
    if(at>=0)found.add((book:book,hadith:parsed[at]));
   }catch(_){}
  }
  if(mounted)setState(()=>entries=found);
  if(mounted)setState(()=>loading=false);
 }
 Future<void> clear() async {
  final prefs=await SharedPreferences.getInstance();
  await prefs.remove('reading_history');
  if(mounted)setState(()=>entries=[]);
 }
 @override Widget build(BuildContext context)=>Scaffold(
  appBar:AppBar(title:const Text('سجل القراءة'),actions:[IconButton(tooltip:'مسح السجل',onPressed:entries.isEmpty?null:()=>showDialog<void>(context:context,builder:(ctx)=>AlertDialog(title:const Text('مسح سجل القراءة؟'),content:const Text('سيُمسح سجل الأحاديث التي فتحتها من هذا الجهاز.'),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('إلغاء')),FilledButton(onPressed:(){Navigator.pop(ctx);clear();},child:const Text('مسح'))])),icon:const Icon(Icons.delete_outline))]),
  body:loading?const Center(child:CircularProgressIndicator()):entries.isEmpty?const Center(child:Text('لا يوجد سجل قراءة بعد.')):ListView(children:entries.map((e)=>HadithTile(book:e.book,hadith:e.hadith)).toList()),
 );
}

class FavoritesPage extends StatefulWidget {const FavoritesPage({super.key});@override State<FavoritesPage> createState()=>_FavoritesPageState();}
class _FavoritesPageState extends State<FavoritesPage>{
 List<({HadithBook book,Hadith hadith})> saved=[];bool loading=true;String category='الكل';
 @override void initState(){super.initState();loadSaved();}
 Future<void> loadSaved() async {
  final prefs=await SharedPreferences.getInstance();final ids=prefs.getStringList('favorites')??[];
  final found=<({HadithBook book,Hadith hadith})>[];
  for(final id in ids){final parts=id.split(':');if(parts.length!=2)continue;final b=books.firstWhere((x)=>x.id==parts.first,orElse:()=>books.first);
   try{
    if(!await BookStorage.isDownloaded(b))continue;
    final parsed=parseCollection(await BookStorage.read(b,BookStorage.filename(b)));
    final matches=parsed.where((h)=>h.number==parts[1]);
    if(matches.isNotEmpty)found.add((book:b,hadith:matches.first));
   }catch(_){}
  }
  if(mounted)setState(() { saved=found; loading=false; });
 }
 @override Widget build(BuildContext context){
  final categories=['الكل','الصحاح','السنن','المسانيد','الموطآت','المتون المختارة'];
  final visible=saved.where((x)=>category=='الكل'||x.book.category==category).toList();
  return Scaffold(appBar:AppBar(title:const Text('الأحاديث المفضلة')),body:loading?const Center(child:CircularProgressIndicator()):saved.isEmpty?const Center(child:Text('لا توجد أحاديث محفوظة بعد.')):Column(children:[
   SizedBox(height:52,child:ListView(scrollDirection:Axis.horizontal,padding:const EdgeInsets.symmetric(horizontal:12),children:[for(final item in categories)Padding(padding:const EdgeInsetsDirectional.only(end:8),child:ChoiceChip(label:Text(item),selected:category==item,onSelected:(_)=>setState(()=>category=item)))])),
   Padding(padding:const EdgeInsets.symmetric(horizontal:16,vertical:4),child:Align(alignment:AlignmentDirectional.centerStart,child:Text('${visible.length} حديث محفوظ',style:Theme.of(context).textTheme.bodySmall))),
   Expanded(child:visible.isEmpty?const Center(child:Text('لا توجد محفوظات في هذا التصنيف.')):ListView(children:visible.map((x)=>HadithTile(book:x.book,hadith:x.hadith)).toList())),
  ]));
 }
}
