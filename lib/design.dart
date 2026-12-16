import 'dart:math' as math;
import 'package:flutter/material.dart';

const ink = Color(0xff162d29);
const muted = Color(0xff60716b);
const green = Color(0xff176b55);
const paper = Color(0xfff4f5f1);
const line = Color(0xffe0e6df);
const lime = Color(0xffd9ecab);

ThemeData coworkTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: green, surface: Colors.white);
  final base = ThemeData(useMaterial3: true, colorScheme: scheme, scaffoldBackgroundColor: paper);
  return base.copyWith(
    textTheme: base.textTheme.apply(bodyColor: ink, displayColor: ink),
    appBarTheme: const AppBarTheme(backgroundColor: Colors.white, foregroundColor: ink, surfaceTintColor: Colors.transparent, elevation: 0),
    cardTheme: CardThemeData(color: Colors.white, surfaceTintColor: Colors.transparent, elevation: 0, margin: const EdgeInsets.only(bottom: 12), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: const BorderSide(color: line))),
    inputDecorationTheme: InputDecorationTheme(filled: true, fillColor: const Color(0xfffafbf9), contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 17), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: line)), enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: line))),
    filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(backgroundColor: green, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 21, vertical: 17), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), textStyle: const TextStyle(fontWeight: FontWeight.w700))),
    outlinedButtonTheme: OutlinedButtonThemeData(style: OutlinedButton.styleFrom(foregroundColor: green, padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16), side: const BorderSide(color: line), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)))),
  );
}

class Brand extends StatelessWidget {
  const Brand({super.key});
  @override Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
    Container(width: 38, height: 38, decoration: BoxDecoration(color: green, borderRadius: BorderRadius.circular(12)), child: const Icon(Icons.space_dashboard_outlined, color: Colors.white, size: 22)),
    const SizedBox(width: 10), const Text('CoworkRoom', style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800, letterSpacing: -0.8)),
  ]);
}

class Panel extends StatelessWidget {
  final Widget child; final EdgeInsets padding;
  const Panel({super.key, required this.child, this.padding = const EdgeInsets.all(20)});
  @override Widget build(BuildContext context) => Container(padding: padding, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: line)), child: child);
}

class Pill extends StatelessWidget {
  final String text; final IconData? icon; final Color color; final Color background;
  const Pill(this.text, {super.key, this.icon, this.color=green, this.background=const Color(0xffe7f1e7)});
  @override Widget build(BuildContext context) => Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7), decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(40)), child: Row(mainAxisSize: MainAxisSize.min, children: [if(icon!=null)...[Icon(icon,size:14,color:color),const SizedBox(width:5)], Flexible(child: Text(text,style:TextStyle(fontSize:12,fontWeight:FontWeight.w700,color:color)))]));
}

class SectionTitle extends StatelessWidget {
  final String title, subtitle; final Widget? action;
  const SectionTitle(this.title, this.subtitle, {super.key,this.action});
  @override Widget build(BuildContext context) => Wrap(alignment: WrapAlignment.spaceBetween, crossAxisAlignment: WrapCrossAlignment.center, runSpacing: 10, spacing: 20, children:[Column(crossAxisAlignment:CrossAxisAlignment.start,mainAxisSize:MainAxisSize.min,children:[Text(title,style:const TextStyle(fontSize:25,fontWeight:FontWeight.w800,letterSpacing:-.7)),const SizedBox(height:5),Text(subtitle,style:const TextStyle(color:muted))]),if(action!=null)action!]);
}

// Local vector illustration: no external image service or runtime requests.
class RoomArt extends StatelessWidget {
  final int variant; final double height;
  const RoomArt({super.key,this.variant=0,this.height=180});
  @override Widget build(BuildContext context) => ClipRRect(borderRadius:BorderRadius.circular(15),child:SizedBox(height:height,width:double.infinity,child:CustomPaint(painter:_RoomPainter(variant%3))));
}
class _RoomPainter extends CustomPainter {
  final int variant; _RoomPainter(this.variant);
  @override void paint(Canvas canvas, Size size) {
    canvas.save(); canvas.scale(size.width/360,size.height/210);
    final palettes = [
      [const Color(0xffdce6d4),const Color(0xffb9cbb7),const Color(0xff7f9e88),const Color(0xffa66d47)],
      [const Color(0xffe8dfcd),const Color(0xffd9c4a5),const Color(0xffa58c6d),const Color(0xff46685d)],
      [const Color(0xffd7e3e5),const Color(0xffabc3c9),const Color(0xff73939e),const Color(0xff8d604c)],
    ]; final p=palettes[variant];
    final brush=Paint()..isAntiAlias=true;
    void rect(double x,double y,double w,double h,Color c,{double r=0}) {brush.color=c;canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x,y,w,h),Radius.circular(r)),brush);}
    void poly(List<Offset> points,Color c){brush.color=c; final path=Path()..moveTo(points.first.dx,points.first.dy);for(final pt in points.skip(1)){path.lineTo(pt.dx,pt.dy);}path.close();canvas.drawPath(path,brush);}
    void oval(double x,double y,double w,double h,Color c){brush.color=c;canvas.drawOval(Rect.fromLTWH(x,y,w,h),brush);}
    void stroke(double x,double y,double x2,double y2,Color c,[double width=1]){brush.color=c;brush.strokeWidth=width;brush.strokeCap=StrokeCap.round;canvas.drawLine(Offset(x,y),Offset(x2,y2),brush);}
    rect(0,0,360,210,p[0]); poly([const Offset(0,140),const Offset(360,140),const Offset(360,210),const Offset(0,210)],p[1]);
    poly([const Offset(275,0),const Offset(360,0),const Offset(360,210),const Offset(275,140)],p[2].withValues(alpha:.35));
    rect(20,14,127,105,const Color(0xfff9faf3),r:4);rect(25,19,117,95,const Color(0xffbcd6cc),r:2);
    poly([const Offset(25,101),const Offset(62,62),const Offset(95,100),const Offset(142,58),const Offset(142,114),const Offset(25,114)],const Color(0xff8fb3a0));
    for(final x in [64.0,104.0])rect(x,19,3,95,const Color(0xfff9faf3));rect(25,66,117,3,const Color(0xfff9faf3));
    rect(181,28,75,49,ink,r:3);rect(185,32,67,41,const Color(0xffeff4e9),r:2);rect(193,43,31,3,p[2],r:2);rect(193,51,47,3,p[1],r:2);rect(193,59,38,3,p[1],r:2);
    for(final x in [118.0,224.0]){stroke(x,0,x,26,ink);oval(x-15,24,30,11,ink);oval(x-11,30,22,4,const Color(0xfff8e5af));}
    for(final x in [88.0,139.0,190.0,241.0]){rect(x,100,25,30,p[2],r:7);stroke(x+5,124,x+5,148,ink,2);stroke(x+21,124,x+21,148,ink,2);}
    oval(57,157,251,37,const Color(0xff33483c).withValues(alpha:.12));
    for(final x in [86.0,261.0]){stroke(x,145,x-7,185,ink,4);stroke(x+7,145,x+12,185,ink,4);}
    poly([const Offset(99,118),const Offset(251,118),const Offset(298,149),const Offset(58,149)],p[3]);poly([const Offset(58,149),const Offset(298,149),const Offset(298,156),const Offset(58,156)],p[3].withValues(alpha:.9));
    for(final x in [101.0,160.0,219.0]){rect(x,153,36,28,p[2],r:8);rect(x+3,174,30,10,ink,r:3);stroke(x+5,183,x+3,196,ink,2);stroke(x+30,183,x+33,196,ink,2);}
    poly([const Offset(148,127),const Offset(179,127),const Offset(185,139),const Offset(142,139)],const Color(0xfff5f7f4));rect(200,130,13,8,ink,r:2);
    rect(313,148,25,31,p[3],r:4);for(int i=0;i<7;i++){final a=(i-3)*.37;final x=325+math.sin(a)*30;final y=143-math.cos(a)*35;stroke(325,153,x,y,green,2);oval(x-7,y-5,14,10,const Color(0xff4e8063));}
    canvas.restore();
  }
  @override bool shouldRepaint(covariant _RoomPainter oldDelegate)=>oldDelegate.variant!=variant;
}

class RoomTile extends StatelessWidget {
  final Map<String,dynamic> room;final int variant;final String action;final VoidCallback onTap;
  const RoomTile({super.key,required this.room,required this.variant,required this.action,required this.onTap});
  @override Widget build(BuildContext context)=>Panel(padding:const EdgeInsets.all(12),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[RoomArt(variant:variant),Padding(padding:const EdgeInsets.fromLTRB(7,14,7,6),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Pill('До ${room['capacity']} человек',icon:Icons.groups_outlined),const SizedBox(height:10),Text('${room['name']}',style:const TextStyle(fontSize:23,fontWeight:FontWeight.w800)),const SizedBox(height:5),Text('${room['description']}',style:const TextStyle(color:muted),maxLines:3,overflow:TextOverflow.ellipsis),const SizedBox(height:18),SizedBox(width:double.infinity,child:OutlinedButton(onPressed:onTap,child:Text(action))),]))]));
}

class RoomGrid extends StatefulWidget {
  final List<Map<String,dynamic>> items;final String action;final void Function(Map<String,dynamic>) onSelect;final bool filter;
  const RoomGrid({super.key,required this.items,required this.action,required this.onSelect,this.filter=true});
  @override State<RoomGrid> createState()=>_RoomGridState();
}
class _RoomGridState extends State<RoomGrid>{
  String query='';int capacity=0;
  @override Widget build(BuildContext context){final filtered=widget.items.where((r)=>('${r['name']} ${r['description']}'.toLowerCase().contains(query.toLowerCase()))&&((r['capacity'] as num)>=capacity)).toList();return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[if(widget.filter)...[Panel(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[TextField(onChanged:(v)=>setState(()=>query=v),decoration:const InputDecoration(hintText:'Поиск по названию или оборудованию',prefixIcon:Icon(Icons.search))),const SizedBox(height:12),Wrap(spacing:8,runSpacing:8,children:[for(final n in [0,4,8,12])ChoiceChip(label:Text(n==0?'Все комнаты':'От $n мест'),selected:capacity==n,onSelected:(_)=>setState(()=>capacity=n))])])),const SizedBox(height:16),Text('Найдено: ${filtered.length}',style:const TextStyle(color:muted)),const SizedBox(height:12)],if(filtered.isEmpty)const Panel(child:Text('По вашему запросу ничего не найдено.')) else LayoutBuilder(builder:(context,c){final cols=c.maxWidth>=860?3:c.maxWidth>=530?2:1;final width=(c.maxWidth-(cols-1)*16)/cols;return Wrap(spacing:16,runSpacing:16,children:[for(final r in filtered)SizedBox(width:width,child:RoomTile(room:r,variant:widget.items.indexOf(r),action:widget.action,onTap:()=>widget.onSelect(r)))]);})]);}
}

class Overview extends StatelessWidget {
  final List<(String,int,IconData)> stats;
  const Overview({super.key,required this.stats});
  @override Widget build(BuildContext context)=>LayoutBuilder(builder:(context,c){final cols=c.maxWidth>=650?3:c.maxWidth>=440?2:1;return Wrap(spacing:12,runSpacing:12,children:[for(final s in stats)SizedBox(width:(c.maxWidth-(cols-1)*12)/cols,child:Panel(child:Row(children:[Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(s.$1,style:const TextStyle(color:muted,fontSize:13)),const SizedBox(height:8),Text('${s.$2}',style:const TextStyle(fontSize:32,fontWeight:FontWeight.w800))])),Container(padding:const EdgeInsets.all(12),decoration:BoxDecoration(color:const Color(0xffe7f1e7),borderRadius:BorderRadius.circular(14)),child:Icon(s.$3,color:green))])))]);});
}
