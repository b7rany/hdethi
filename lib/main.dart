// ignore_for_file: deprecated_member_use

import 'dart:io';
import 'package:csv/csv.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() => runApp(const HadithiApp());

class HadithBook {
  final String id, name, author, plainFile, vocalFile;
  const HadithBook(this.id, this.name, this.author, this.plainFile, this.vocalFile);
}

const books = <HadithBook>[
  HadithBook('bukhari','صحيح البخاري','الإمام محمد بن إسماعيل البخاري','sahih_al-bukhari_ahadith.utf8.csv','sahih_al-bukhari_ahadith_mushakkala_mufassala.utf8.csv'),
  HadithBook('muslim','صحيح مسلم','الإمام مسلم بن الحجاج','sahih_muslim_ahadith.utf8.csv','sahih_muslim_ahadith_mushakkala_mufassala.utf8.csv'),
  HadithBook('abu_dawud','سنن أبي داود','الإمام أبو داود السجستاني','sunan_abu-dawud_ahadith.utf8.csv','sunan_abu-dawud_ahadith_mushakkala_mufassala.utf8.csv'),
  HadithBook('tirmidhi','جامع الترمذي','الإمام محمد بن عيسى الترمذي','sunan_al-tirmidhi_ahadith.utf8.csv','sunan_al-tirmidhi_ahadith_mushakkala_mufassala.utf8.csv'),
  HadithBook('nasai','سنن النسائي','الإمام أحمد بن شعيب النسائي','sunan_al-nasai_ahadith.utf8.csv','sunan_al-nasai_ahadith_mushakkala_mufassala.utf8.csv'),
  HadithBook('ibn_majah','سنن ابن ماجه','الإمام محمد بن يزيد ابن ماجه','sunan_ibn-maja_ahadith.utf8.csv','sunan_ibn-maja_ahadith_mushakkala_mufassala.utf8.csv'),
  HadithBook('muwatta_malik','موطأ الإمام مالك','الإمام مالك بن أنس','maliks_muwataa_ahadith.utf8.csv','maliks_muwataa_ahadith_mushakkala_mufassala.utf8.csv'),
  HadithBook('musnad_ahmad','مسند الإمام أحمد','الإمام أحمد بن حنبل','musnad_ahmad_ibn-hanbal_ahadith.utf8.csv','musnad_ahmad_ibn-hanbal_ahadith_mushakkala.utf8.csv'),
  HadithBook('darimi','سنن الدارمي','الإمام عبد الله الدارمي','sunan_al-darimi_ahadith.utf8.csv','sunan_al-darimi_ahadith_mushakkala_mufassala.utf8.csv'),
];

class Hadith {
  final String number, text, explanation, searchText;
  const Hadith(this.number,this.text,[this.explanation='', this.searchText='']);
}


class BookStorage {
 static bool isBundled(String id)=>id=='bukhari'||id=='muslim';
 static Future<Directory> bookDir(String id) async {final root=await getApplicationDocumentsDirectory();final dir=Directory('${root.path}/hadithi_books/$id');if(!await dir.exists())await dir.create(recursive:true);return dir;}
 static Future<bool> isDownloaded(HadithBook book) async {if(isBundled(book.id))return true;final d=await bookDir(book.id);return await File('${d.path}/${book.plainFile}').exists()&&await File('${d.path}/${book.vocalFile}').exists();}
 static Future<String> read(HadithBook book,String filename) async {if(isBundled(book.id))return rootBundle.loadString('data/raw/${book.id}/$filename');final d=await bookDir(book.id);final file=File('${d.path}/$filename');if(!await file.exists())throw StateError('الكتاب غير منزّل');return file.readAsString();}
 static Future<void> delete(HadithBook book) async {if(isBundled(book.id))return;final d=await bookDir(book.id);if(await d.exists())await d.delete(recursive:true);}
 static Future<void> download(HadithBook book,{required void Function(double) onProgress}) async {
  if(isBundled(book.id))return;
  final d=await bookDir(book.id);
  final base='https://raw.githubusercontent.com/b7rany/hdethi/main/data/raw/${book.id}/';
  final names=[book.plainFile,book.vocalFile];
  try {
   for(var i=0;i<names.length;i++){
    final client=http.Client();
    final target=File('${d.path}/${names[i]}');
    final part=File('${d.path}/${names[i]}.part');
    try {
     if(await part.exists())await part.delete();
     final request=http.Request('GET',Uri.parse(base+Uri.encodeComponent(names[i])));
     request.headers['User-Agent']='Hadithi-Android';
     final response=await client.send(request).timeout(const Duration(seconds:90));
     if(response.statusCode!=200){await response.stream.drain<void>();throw HttpException('HTTP ${response.statusCode} for ${names[i]}');}
     final total=response.contentLength??0;
     if(total<=0)throw const HttpException('ملف التنزيل فارغ أو حجمه غير معروف');
     var received=0;
     final out=part.openWrite();
     try {
      await for(final chunk in response.stream.timeout(const Duration(seconds:120))){
       out.add(chunk);received+=chunk.length;
       onProgress((i+received/total)/names.length);
      }
      await out.flush();await out.close();
      if(received!=total)throw HttpException('حجم الملف المستلم غير مطابق: ${names[i]}');
      if(await target.exists())await target.delete();
      await part.rename(target.path);
     } catch(_){
      await out.close();
      if(await part.exists())await part.delete();
      rethrow;
     }
    } finally {client.close();}
   }
   onProgress(1);
  } catch(_){
   for(final name in names){
    final part=File('${d.path}/$name.part');
    if(await part.exists())await part.delete();
   }
   rethrow;
  }
 }
}

final ValueNotifier<ThemeMode> appThemeMode=ValueNotifier(ThemeMode.dark);
final ValueNotifier<double> readingFontSize=ValueNotifier(21);
ThemeData buildHadithiTheme(Brightness b)=>ThemeData(useMaterial3:true,brightness:b,scaffoldBackgroundColor:b==Brightness.dark?const Color(0xFF0D211B):const Color(0xFFF6F1E5),colorScheme:ColorScheme.fromSeed(seedColor:const Color(0xFFC9A45C),brightness:b),appBarTheme:AppBarTheme(backgroundColor:b==Brightness.dark?const Color(0xFF102A22):const Color(0xFFE9DFC9),foregroundColor:b==Brightness.dark?const Color(0xFFF4EBD8):const Color(0xFF263B30)),cardTheme:CardThemeData(color:b==Brightness.dark?const Color(0xFF17362B):const Color(0xFFFFFCF5),elevation:0,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(18))),fontFamily:'sans-serif');
class HadithiApp extends StatefulWidget {
 const HadithiApp({super.key});
 @override State<HadithiApp> createState()=>_HadithiAppState();
}
class _HadithiAppState extends State<HadithiApp>{
 @override void initState(){super.initState();SharedPreferences.getInstance().then((p){appThemeMode.value=p.getBool('dark_mode')==false?ThemeMode.light:ThemeMode.dark;readingFontSize.value=p.getDouble('reading_font_size')??21;});}
 @override Widget build(BuildContext context)=>ValueListenableBuilder<ThemeMode>(valueListenable:appThemeMode,builder:(context,mode,_)=>MaterialApp(debugShowCheckedModeBanner:false,title:'حديثي',locale:const Locale('ar'),theme:buildHadithiTheme(Brightness.light),darkTheme:buildHadithiTheme(Brightness.dark),themeMode:mode,supportedLocales:const [Locale('ar'),Locale('en')],localizationsDelegates:GlobalMaterialLocalizations.delegates,builder:(context,child)=>Directionality(textDirection:Localizations.localeOf(context).languageCode=='ar'?TextDirection.rtl:TextDirection.ltr,child:child??const SizedBox.shrink()),home:const HomePage()));
}

class HomePage extends StatefulWidget {
 const HomePage({super.key});
 @override State<HomePage> createState()=>_HomePageState();
}
class _HomePageState extends State<HomePage>{
 final search=TextEditingController();bool listMode=false;
 @override void dispose(){search.dispose();super.dispose();}
 @override Widget build(BuildContext context){
  final q=search.text.trim();
  final visible=books.where((b)=>b.name.contains(q)||b.author.contains(q)).toList();
  return Scaffold(
   appBar:AppBar(title:const Text('حديثي',style:TextStyle(fontWeight:FontWeight.bold)),centerTitle:true,leadingWidth:104,
    leading:Directionality(textDirection:TextDirection.rtl,child:Row(mainAxisSize:MainAxisSize.min,children:[IconButton(tooltip:'المفضلة',icon:const Icon(Icons.bookmark),onPressed:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>const FavoritesPage()))),IconButton(tooltip:'بحث في الأحاديث',icon:const Icon(Icons.manage_search),onPressed:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>const GlobalSearchPage())))])),
    actions:[Directionality(textDirection:TextDirection.ltr,child:Row(mainAxisSize:MainAxisSize.min,children:[IconButton(tooltip:'الإعدادات',icon:const Icon(Icons.settings),onPressed:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>const SettingsPage()))),IconButton(tooltip:listMode?'عرض شبكي':'عرض قائمة',icon:Icon(listMode?Icons.grid_view:Icons.view_list),onPressed:()=>setState(()=>listMode=!listMode))]))]),
   body:Column(children:[
    Expanded(child:ListView(padding:const EdgeInsets.fromLTRB(14,4,14,18),children:[
     Container(padding:const EdgeInsets.all(20),decoration:BoxDecoration(gradient:const LinearGradient(colors:[Color(0xFF1E4938),Color(0xFF102A22)]),borderRadius:BorderRadius.circular(22),border:Border.all(color:const Color(0xFFB99755).withOpacity(.45))),child:const Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text('السنة النبوية بين يديك',style:TextStyle(fontSize:21,fontWeight:FontWeight.bold,color:Color(0xFFF4EBD8))),SizedBox(height:8),Text('البخاري ومسلم مدمجان، وبقية الكتب تُنزّل لحفظها والقراءة دون اتصال.',style:TextStyle(color:Color(0xFFE0D2B5),height:1.6))])),
     const SizedBox(height:18),Row(children:[const Expanded(child:Text('كتب الحديث التسعة',style:TextStyle(fontSize:19,fontWeight:FontWeight.bold))),Text('${visible.length} كتب',style:TextStyle(color:Theme.of(context).colorScheme.secondary))]),
     const SizedBox(height:10),
     if(visible.isEmpty)const Padding(padding:EdgeInsets.all(24),child:Center(child:Text('لا توجد كتب مطابقة للبحث.')))
     else if(listMode) ...visible.map((b)=>Padding(padding:const EdgeInsets.only(bottom:8),child:_BookListTile(book:b)))
     else ...[for(var i=0;i<visible.length;i+=3)Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Expanded(child:_BookCard(book:visible[i])),const SizedBox(width:7),
      Expanded(child:i+1<visible.length?_BookCard(book:visible[i+1]):const SizedBox()),const SizedBox(width:7),
      Expanded(child:i+2<visible.length?_BookCard(book:visible[i+2]):const SizedBox()),
     ])],
     const SizedBox(height:14),
     FutureBuilder<SharedPreferences>(future:SharedPreferences.getInstance(),builder:(context,s){final id=s.data?.getString('last_hadith_id');final bid=s.data?.getString('last_book_id');if(id==null||bid==null)return const SizedBox.shrink();final b=books.firstWhere((x)=>x.id==bid,orElse:()=>books.first);return Card(child:ListTile(leading:const Icon(Icons.history,color:Color(0xFFD8B66F)),title:const Text('متابعة القراءة'),subtitle:Text('${b.name} • الحديث رقم $id'),onTap:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>BookPage(book:b,initialHadithId:id)))));}),
     const Center(child:Text('إعداد وبرمجة طارق البحراني',style:TextStyle(color:Color(0xFF82988C),fontSize:12))),
    ])),
   ]));
 }
}
class _BookListTile extends StatelessWidget{
 final HadithBook book;const _BookListTile({required this.book});
 @override Widget build(BuildContext context)=>Card(child:ListTile(leading:const Icon(Icons.menu_book_rounded,color:Color(0xFFD8B66F),size:32),title:Text(book.name,style:const TextStyle(fontWeight:FontWeight.bold)),subtitle:Text(book.author),trailing:FutureBuilder<bool>(future:BookStorage.isDownloaded(book),builder:(context,s)=>Icon(BookStorage.isBundled(book.id)?Icons.offline_pin:s.data==true?Icons.check_circle:Icons.download,color:const Color(0xFFD8B66F))),onTap:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>BookStorage.isBundled(book.id)?BookPage(book:book):DownloadBookPage(book:book)))));
}

class _BookCard extends StatelessWidget {
  final HadithBook book;
  const _BookCard({required this.book});
  @override
  Widget build(BuildContext context) => Card(child: InkWell(
    borderRadius: BorderRadius.circular(18),
    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => BookStorage.isBundled(book.id)?BookPage(book:book):DownloadBookPage(book:book))),
    child: Padding(padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 14),
      child: Column(children: [
        const Icon(Icons.menu_book_rounded, size: 34, color: Color(0xFFD8B66F)),
        const SizedBox(height: 10),
        Text(book.name, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFFF4EBD8))),
        const SizedBox(height: 5),
        Text(book.author, textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: Color(0xFFB8C9BE))),
        const SizedBox(height:6),
        FutureBuilder<bool>(future:BookStorage.isDownloaded(book),builder:(context,s){final ready=s.data==true;final bundled=BookStorage.isBundled(book.id);return Row(mainAxisAlignment:MainAxisAlignment.center,children:[Icon(bundled?Icons.offline_pin:ready?Icons.check_circle:Icons.download,size:13,color:bundled||ready?Colors.green:const Color(0xFFD8B66F)),const SizedBox(width:3),Flexible(child:Text(bundled?'مدمج':ready?'تم التنزيل':'تنزيل',maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(fontSize:10,color:Color(0xFFB8C9BE))))]);}),
      ])),
  ));
}


class DownloadBookPage extends StatefulWidget {
 final HadithBook book;const DownloadBookPage({super.key,required this.book});
 @override State<DownloadBookPage> createState()=>_DownloadBookPageState();
}
class _DownloadBookPageState extends State<DownloadBookPage>{
 bool checking=true,downloading=false,downloaded=false;double progress=0;String? error;
 @override void initState(){super.initState();check();}
 Future<void> check() async {final ok=await BookStorage.isDownloaded(widget.book);if(mounted)setState(() { downloaded=ok; checking=false; });}
 Future<void> start() async {setState(() { downloading=true; error=null; progress=0; });try{await BookStorage.download(widget.book,onProgress:(v){if(mounted)setState(() { progress=v; });});if(mounted)setState(() { downloaded=true; downloading=false; });}catch(e){if(mounted)setState(() { downloading=false; error='تعذر إكمال التنزيل. تحقق من الاتصال وحاول مجددًا.'; });}}
 Future<void> remove() async {await BookStorage.delete(widget.book);if(mounted)setState(() { downloaded=false; });}
 @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:Text(widget.book.name)),body:Center(child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:440),child:Padding(padding:const EdgeInsets.all(22),child:Column(mainAxisSize:MainAxisSize.min,children:[
  const Icon(Icons.menu_book_rounded,size:76,color:Color(0xFFD8B66F)),const SizedBox(height:16),Text(widget.book.name,style:const TextStyle(fontSize:22,fontWeight:FontWeight.bold)),const SizedBox(height:8),Text(widget.book.author),
  const SizedBox(height:20),Text('حجم ملفات الكتاب: ${_bookSize(widget.book.id)} MB'),
  const SizedBox(height:18),
  if(checking)const CircularProgressIndicator()
  else if(downloading)...[LinearProgressIndicator(value:progress),const SizedBox(height:10),Text('جارٍ التنزيل ${(progress*100).toStringAsFixed(0)}%')]
  else if(downloaded)...[const Icon(Icons.check_circle,color:Colors.green,size:30),const Text('الكتاب محفوظ على جهازك ويمكن قراءته دون إنترنت.'),const SizedBox(height:12),FilledButton.icon(onPressed:()=>Navigator.pushReplacement(context,MaterialPageRoute(builder:(_)=>BookPage(book:widget.book))),icon:const Icon(Icons.menu_book),label:const Text('فتح الكتاب')),TextButton(onPressed:remove,child:const Text('حذف النسخة المحفوظة'))]
  else FilledButton.icon(onPressed:start,icon:const Icon(Icons.download),label:const Text('تنزيل الكتاب وحفظه دون إنترنت')),
  if(error!=null)Padding(padding:const EdgeInsets.only(top:12),child:Text(error!,style:const TextStyle(color:Colors.red)))
 ])))));
}
double _bookSize(String id)=>const {'abu_dawud':26.61,'tirmidhi':31.71,'nasai':12.07,'ibn_majah':10.14,'muwatta_malik':12.91,'musnad_ahmad':43.24,'darimi':4.47}[id]??0;

class BookPage extends StatefulWidget {
  final HadithBook book; final String? initialHadithId;
  const BookPage({super.key,required this.book,this.initialHadithId});
  @override State<BookPage> createState()=>_BookPageState();
}
class _BookPageState extends State<BookPage> {
  final search=TextEditingController();
  List<Hadith> items=[];
  bool loading=true, failed=false;
  @override void initState(){super.initState();load();}
  @override void dispose(){search.dispose();super.dispose();}
  String get folder=>'data/raw/${widget.book.id}/';
  Future<void> load() async {
    try {
      final vocal=await BookStorage.read(widget.book,widget.book.vocalFile);
      final plain=await BookStorage.read(widget.book,widget.book.plainFile);
      final v=const CsvToListConverter(shouldParseNumbers:false,eol:'\n').convert(vocal);
      final p=const CsvToListConverter(shouldParseNumbers:false,eol:'\n').convert(plain);
      final plainById=<String,String>{for(final row in p) if(row.length>1) row[0].toString():row[1].toString()};
      final parsed=<Hadith>[];
      for(final row in v){if(row.length>=2){final id=row[0].toString();parsed.add(Hadith(id,row[1].toString(),row.length>2?row[2].toString():'',plainById[id]??row[1].toString()));}}
      if(!mounted)return;
      setState(()=>items=parsed);
      final target=widget.initialHadithId;if(target!=null){final at=parsed.indexWhere((h)=>h.number==target);if(at>=0)WidgetsBinding.instance.addPostFrameCallback((_){if(mounted)Navigator.push(context,MaterialPageRoute(builder:(_)=>HadithPage(book:widget.book,hadith:parsed[at])));});}
    } catch(_){if(mounted)setState(()=>failed=true);}
    if(mounted)setState(()=>loading=false);
  }
  String normalize(String s)=>s.replaceAll(RegExp(r'[\u064B-\u065F\u0670\u0640]'),'').replaceAll(RegExp(r'[^\u0621-\u064A0-9 ]'),'').replaceAll(RegExp(r'\s+'),' ').trim();
  @override Widget build(BuildContext context){
    final q=normalize(search.text);
    final visible=q.isEmpty?items:items.where((h)=>normalize(h.searchText).contains(q)||h.number==q).toList();
    return Scaffold(appBar:AppBar(title:Text(widget.book.name)),body:Column(children:[
      Padding(padding:const EdgeInsets.all(12),child:TextField(controller:search,onChanged:(_)=>setState((){}),decoration:InputDecoration(hintText:'ابحث في أحاديث ${widget.book.name}',prefixIcon:const Icon(Icons.search),filled:true,fillColor:const Color(0xFF17362B),border:OutlineInputBorder(borderRadius:BorderRadius.circular(16),borderSide:BorderSide.none)))),
      Expanded(child:loading?const Center(child:CircularProgressIndicator()):failed?const Center(child:Text('تعذر فتح بيانات هذا الكتاب.')):ListView.builder(itemCount:visible.length,itemBuilder:(context,index){final h=visible[index];return HadithTile(book:widget.book,hadith:h);})),
      if(!loading&&!failed)Padding(padding:const EdgeInsets.all(8),child:Text('${visible.length} حديث',style:const TextStyle(color:Color(0xFFB8C9BE)))),
    ]));
  }
}

class HadithTile extends StatelessWidget {
  final HadithBook book; final Hadith hadith;
  const HadithTile({super.key,required this.book,required this.hadith});
  @override Widget build(BuildContext context)=>Card(margin:const EdgeInsets.fromLTRB(12,4,12,8),child:InkWell(borderRadius:BorderRadius.circular(18),onTap:() async {final p=await SharedPreferences.getInstance();await p.setString('last_book_id',book.id);await p.setString('last_hadith_id',hadith.number);if(context.mounted)Navigator.push(context,MaterialPageRoute(builder:(_)=>HadithPage(book:book,hadith:hadith)));},child:Padding(padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    Row(children:[Text('حديث رقم ${hadith.number}',style:const TextStyle(color:Color(0xFFD8B66F),fontWeight:FontWeight.bold)),const Spacer(),const Icon(Icons.open_in_new,size:16,color:Color(0xFFB8C9BE))]),
    const SizedBox(height:10),Text(hadith.text,maxLines:4,overflow:TextOverflow.ellipsis,style:const TextStyle(fontSize:17,height:1.9,color:Color(0xFFF4EBD8))),
  ]))));
}

class HadithPage extends StatelessWidget {
  final HadithBook book; final Hadith hadith;
  const HadithPage({super.key,required this.book,required this.hadith});
  Future<void> toggleFavorite(BuildContext context) async {
    final prefs=await SharedPreferences.getInstance();final key='favorites';final values=prefs.getStringList(key)??[];final id='$book.id:${hadith.number}';
    if(values.contains(id)){values.remove(id);}else{values.add(id);}await prefs.setStringList(key,values);
    if(context.mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('تم تحديث المفضلة')));
  }
  @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:Text('${book.name} • ${hadith.number}'),actions:[IconButton(icon:const Icon(Icons.bookmark_add_outlined),onPressed:()=>toggleFavorite(context)),IconButton(icon:const Icon(Icons.copy),onPressed:()=>Clipboard.setData(ClipboardData(text:hadith.text)))]),body:ListView(padding:const EdgeInsets.all(20),children:[
    Text(book.name,style:const TextStyle(color:Color(0xFFD8B66F),fontWeight:FontWeight.bold)),
    const SizedBox(height:18),ValueListenableBuilder<double>(valueListenable:readingFontSize,builder:(context,size,_)=>Text(hadith.text,style:TextStyle(fontSize:size,height:2.1,color:Theme.of(context).brightness==Brightness.dark?const Color(0xFFF4EBD8):const Color(0xFF263B30)))),
    if(hadith.explanation.isNotEmpty)...[const SizedBox(height:28),const Divider(color:Color(0xFF476454)),const Text('الشرح الوارد في المصدر',style:TextStyle(fontSize:18,fontWeight:FontWeight.bold,color:Color(0xFFD8B66F))),const SizedBox(height:10),ValueListenableBuilder<double>(valueListenable:readingFontSize,builder:(context,size,_)=>Text(hadith.explanation,style:TextStyle(fontSize:size-2,height:1.9,color:Theme.of(context).brightness==Brightness.dark?const Color(0xFFE0D2B5):const Color(0xFF39483E))))],
    const SizedBox(height:24),const Text('تنبيه: الشرح المعروض هو النص المرفق مع قاعدة البيانات، وليس حكمًا حديثيًا مستقلًا.',style:TextStyle(color:Color(0xFFB8C9BE),height:1.6)),
  ]));
}

class SettingsPage extends StatelessWidget {
 const SettingsPage({super.key});
 Future<void> saveMode(bool dark) async {appThemeMode.value=dark?ThemeMode.dark:ThemeMode.light;final p=await SharedPreferences.getInstance();await p.setBool('dark_mode',dark);}
 Future<void> saveFont(double size) async {readingFontSize.value=size;final p=await SharedPreferences.getInstance();await p.setDouble('reading_font_size',size);}
 @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('الإعدادات')),body:ListView(padding:const EdgeInsets.all(18),children:[
  ValueListenableBuilder<ThemeMode>(valueListenable:appThemeMode,builder:(context,mode,_)=>SwitchListTile(title:const Text('الوضع الليلي'),subtitle:const Text('التبديل بين المظهر الداكن والنهاري'),value:mode==ThemeMode.dark,onChanged:saveMode)),
  const Divider(),const ListTile(title:Text('حجم خط القراءة'),subtitle:Text('تحكم بحجم نص الحديث والشرح')),
  ValueListenableBuilder<double>(valueListenable:readingFontSize,builder:(context,size,_)=>Column(children:[Slider(min:16,max:32,divisions:8,value:size,onChanged:saveFont),Text('معاينة حجم الخط',style:TextStyle(fontSize:size))])),
  const Divider(),const ListTile(leading:Icon(Icons.offline_pin),title:Text('العمل دون إنترنت'),subtitle:Text('البخاري ومسلم مدمجان. نزّل بقية الكتب مرة واحدة لحفظها على جهازك.')),
  const ListTile(leading:Icon(Icons.info_outline),title:Text('مصدر البيانات'),subtitle:Text('Open-Hadith-Data مع الاحتفاظ بنسبة المصدر والترخيص.')),
 ]));
}

class GlobalSearchPage extends StatefulWidget {
 const GlobalSearchPage({super.key});
 @override State<GlobalSearchPage> createState()=>_GlobalSearchPageState();
}
class _GlobalSearchPageState extends State<GlobalSearchPage> {
 final controller=TextEditingController();
 final results=<({HadithBook book,Hadith hadith})>[];
 bool searching=false,searched=false;
 String norm(String s)=>s.replaceAll(RegExp(r'[\u064B-\u065F\u0670\u0640]'),'').replaceAll(RegExp(r'\s+'),' ').trim();
 Future<void> searchAll() async {
  final q=norm(controller.text); if(q.isEmpty)return;
  setState((){searching=true;searched=true;results.clear();});
  for(final b in books){
   try {
    if(!await BookStorage.isDownloaded(b))continue;
    final p=const CsvToListConverter(shouldParseNumbers:false,eol:'\n').convert(await BookStorage.read(b,b.plainFile));
    final v=const CsvToListConverter(shouldParseNumbers:false,eol:'\n').convert(await BookStorage.read(b,b.vocalFile));
    final plain=<String,String>{for(final row in p) if(row.length>1) row[0].toString():row[1].toString()};
    for(final row in v){if(row.length<2)continue; final id=row[0].toString(); final txt=row[1].toString(); final s=plain[id]??txt; if(id==q||norm(s).contains(q)){results.add((book:b,hadith:Hadith(id,txt,row.length>2?row[2].toString():'',s))); if(results.length>=100)break;}}
   } catch (_) {}
   if(results.length>=100)break;
   if(mounted)setState((){});
  }
  if(mounted)setState(()=>searching=false);
 }
 @override void dispose(){controller.dispose();super.dispose();}
 @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('البحث في الكتب التسعة')),body:Column(children:[
  Padding(padding:const EdgeInsets.all(12),child:TextField(controller:controller,onSubmitted:(_)=>searchAll(),decoration:InputDecoration(hintText:'ابحث بكلمة أو رقم حديث',prefixIcon:const Icon(Icons.search),suffixIcon:IconButton(icon:const Icon(Icons.arrow_forward),onPressed:searchAll),border:OutlineInputBorder(borderRadius:BorderRadius.circular(14))))),
  if(searching)const LinearProgressIndicator(),
  Expanded(child:!searched?const Center(child:Text('اكتب كلمة أو رقمًا للبحث في الكتب التسعة.')):searching&&results.isEmpty?const Center(child:Text('جارٍ البحث...')):results.isEmpty?const Center(child:Text('لا توجد نتائج.')):ListView(children:results.map((r)=>HadithTile(book:r.book,hadith:r.hadith)).toList())),
  if(results.length>=100)const Padding(padding:EdgeInsets.all(8),child:Text('أول 100 نتيجة'))
 ]));
}
class FavoritesPage extends StatefulWidget {const FavoritesPage({super.key});@override State<FavoritesPage> createState()=>_FavoritesPageState();}
class _FavoritesPageState extends State<FavoritesPage>{
 List<({HadithBook book,Hadith hadith})> saved=[];bool loading=true;
 @override void initState(){super.initState();loadSaved();}
 Future<void> loadSaved() async {
  final prefs=await SharedPreferences.getInstance();final ids=prefs.getStringList('favorites')??[];
  final found=<({HadithBook book,Hadith hadith})>[];
  for(final id in ids){final parts=id.split(':');if(parts.length!=2)continue;final b=books.firstWhere((x)=>x.id==parts.first,orElse:()=>books.first);
   try{
    if(!await BookStorage.isDownloaded(b))continue;
    final vocal=const CsvToListConverter(shouldParseNumbers:false,eol:'\n').convert(await BookStorage.read(b,b.vocalFile));
    final plain=const CsvToListConverter(shouldParseNumbers:false,eol:'\n').convert(await BookStorage.read(b,b.plainFile));
    final pmap=<String,String>{for(final r in plain)if(r.length>1)r[0].toString():r[1].toString()};
    for(final r in vocal){if(r.length>=2&&r[0].toString()==parts[1]){found.add((book:b,hadith:Hadith(parts[1],r[1].toString(),r.length>2?r[2].toString():'',pmap[parts[1]]??r[1].toString())));break;}}
   }catch(_){}
  }
  if(mounted)setState(() { saved=found; loading=false; });
 }
 @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('الأحاديث المفضلة')),body:loading?const Center(child:CircularProgressIndicator()):saved.isEmpty?const Center(child:Text('لا توجد أحاديث محفوظة بعد.')):ListView(children:saved.map((x)=>HadithTile(book:x.book,hadith:x.hadith)).toList()));
}
