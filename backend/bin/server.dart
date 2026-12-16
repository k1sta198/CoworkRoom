import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:bcrypt/bcrypt.dart';
import 'package:crypto/crypto.dart';
import 'package:postgres/postgres.dart';
import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart' as io;
import 'package:shelf_router/shelf_router.dart';

late final Pool db;
class ApiError implements Exception {
  final int status;
  final String message;
  ApiError(this.status, this.message);
}
Response json(Object? data, [int status = 200]) => Response(status, body: jsonEncode(data, toEncodable: (v) => v is DateTime ? v.toUtc().toIso8601String() : v.toString()), headers: {'content-type': 'application/json; charset=utf-8', 'cache-control': 'no-store'});
Future<Map<String,dynamic>> body(Request r) async {
  try {
    final bytes = <int>[];
    await for (final chunk in r.read()) {
      bytes.addAll(chunk);
      if (bytes.length > 16384) throw ApiError(413, 'Слишком большой запрос');
    }
    return Map<String,dynamic>.from(jsonDecode(utf8.decode(bytes)) as Map);
  } on ApiError { rethrow; } catch (_) { throw ApiError(400, 'Некорректный JSON'); }
}
String field(Map b, String k, {int min=1, int max=200}) {
  final v=b[k];
  if(v is! String || v.trim().length < min || v.trim().length > max) throw ApiError(400, 'Некорректное поле: $k');
  return v.trim();
}
String password(Map b) {
  final p=b['password'];
  if(p is! String || p.length<8 || utf8.encode(p).length>72) throw ApiError(400,'Пароль: от 8 символов, не более 72 байт');
  return p;
}
int idOf(dynamic v) { final n=int.tryParse('$v'); if(n==null || n<1) throw ApiError(400,'Некорректный ID'); return n; }
Future<Result> q(String sql,[Map<String,dynamic> p=const {}]) => db.execute(Sql.named(sql),parameters:p);
List<Map<String,dynamic>> rows(Result r) => r.map((x)=>x.toColumnMap()).toList();
String hashToken(String token)=>sha256.convert(utf8.encode(token)).toString();
String tokenOf(Request r) {
  final h=r.headers['authorization']??'';
  if(!h.startsWith('Bearer ') || h.length>200) throw ApiError(401,'Войдите в аккаунт');
  return h.substring(7);
}
Future<Map<String,dynamic>> auth(Request r,{List<String>? roles}) async {
  final data=rows(await q('SELECT u.id,u.name,u.email,u.role,u.status FROM users u JOIN sessions s ON s.user_id=u.id WHERE s.token_hash=@token AND s.expires_at>now()',{'token':hashToken(tokenOf(r))}));
  if(data.isEmpty) throw ApiError(401,'Сессия истекла. Войдите снова');
  final u=data.first;
  if(u['status']!='active') throw ApiError(403,'Аккаунт не активирован или заблокирован');
  if(roles!=null && !roles.contains(u['role'])) throw ApiError(403,'Недостаточно прав');
  return u;
}
const admins=['admin','super_admin'];
const roomCols='id,name,capacity,description,active';
const bookingCols='b.id,b.room_id,r.name AS room,b.user_id,u.name AS user_name,b.starts_at,b.ends_at,b.purpose,b.status';
final attempts=<String,List<DateTime>>{};
void limit(Request r) {
  final now=DateTime.now();
  attempts.removeWhere((_,v)=>v.isEmpty || now.difference(v.last).inMinutes>=1);
  // Общий лимит для учебного сервера; reverse proxy не считается доверенным по умолчанию.
  final list=attempts.putIfAbsent('auth',()=>[]);
  list.removeWhere((v)=>now.difference(v).inSeconds>=60);
  if(list.length>=30) throw ApiError(429,'Слишком много запросов. Повторите через минуту');
  list.add(now);
}
Future<void> init() async {
  for(final sql in [
    '''CREATE TABLE IF NOT EXISTS users(id serial PRIMARY KEY,name text NOT NULL,email text UNIQUE NOT NULL,password_hash text NOT NULL,role text NOT NULL DEFAULT 'user' CHECK(role IN ('user','admin','super_admin')),status text NOT NULL DEFAULT 'pending' CHECK(status IN ('pending','active','blocked')),created_at timestamptz NOT NULL DEFAULT now())''',
    '''CREATE TABLE IF NOT EXISTS rooms(id serial PRIMARY KEY,name text UNIQUE NOT NULL,capacity integer NOT NULL CHECK(capacity BETWEEN 1 AND 200),description text NOT NULL,active boolean NOT NULL DEFAULT true)''',
    '''CREATE TABLE IF NOT EXISTS sessions(token_hash text PRIMARY KEY,user_id integer NOT NULL REFERENCES users(id) ON DELETE CASCADE,expires_at timestamptz NOT NULL)''',
    '''CREATE TABLE IF NOT EXISTS bookings(id serial PRIMARY KEY,room_id integer NOT NULL REFERENCES rooms(id),user_id integer NOT NULL REFERENCES users(id),starts_at timestamptz NOT NULL,ends_at timestamptz NOT NULL,purpose text NOT NULL,status text NOT NULL DEFAULT 'confirmed' CHECK(status IN ('confirmed','cancelled')),CHECK(ends_at>starts_at))''',
    'CREATE INDEX IF NOT EXISTS booking_room_time ON bookings(room_id,starts_at,ends_at)',
    'CREATE INDEX IF NOT EXISTS booking_user ON bookings(user_id)',
    'CREATE INDEX IF NOT EXISTS sessions_expiry ON sessions(expires_at)',
  ]) { await db.execute(sql); }
  final email=Platform.environment['SUPER_ADMIN_EMAIL']?.trim().toLowerCase();
  final pass=Platform.environment['SUPER_ADMIN_PASSWORD'];
  if(email==null || pass==null || pass.length<12 || utf8.encode(pass).length>72) throw StateError('Set SUPER_ADMIN_EMAIL and SUPER_ADMIN_PASSWORD (12+ characters, <=72 bytes)');
  // Не повышает привилегии существующей обычной учётной записи.
  await q("INSERT INTO users(name,email,password_hash,role,status) VALUES('Super Admin',@email,@hash,'super_admin','active') ON CONFLICT(email) DO NOTHING",{'email':email,'hash':BCrypt.hashpw(pass,BCrypt.gensalt(logRounds:12))});
  final root=rows(await q('SELECT role,status FROM users WHERE email=@email',{'email':email})).first;
  if(root['role']!='super_admin'||root['status']!='active') throw StateError('Bootstrap email already belongs to a non-active super admin');
  for(final r in [ ['Focus',4,'Экран, Wi-Fi, доска'],['Connect',8,'Проектор, конференц-связь'],['Summit',16,'Большой стол, видеоконференции'] ]) {
    await q('INSERT INTO rooms(name,capacity,description) VALUES(@name,@cap,@desc) ON CONFLICT(name) DO NOTHING',{'name':r[0],'cap':r[1],'desc':r[2]});
  }
}
DateTime instant(Map b,String key) {
  final s=field(b,key,max:50); final d=DateTime.tryParse(s);
  if(d==null || !s.endsWith('Z')) throw ApiError(400,'Передайте дату в UTC');
  return d.toUtc();
}
Future<void> main() async {
  final url=Platform.environment['DATABASE_URL'];
  if(url==null) throw StateError('DATABASE_URL is required');
  db=Pool.withUrl(url);
  await init();
  final router=Router();
  router.get('/health',(Request r) async { await db.execute('SELECT 1'); return json({'ok':true}); });
  router.get('/rooms/demo',(Request r) async => json(rows(await q('SELECT $roomCols FROM rooms WHERE active ORDER BY id'))));
  router.post('/auth/register',(Request r) async {
    limit(r); final b=await body(r); final email=field(b,'email').toLowerCase();
    if(!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) throw ApiError(400,'Некорректный email');
    final res=await q('INSERT INTO users(name,email,password_hash) VALUES(@name,@email,@hash) ON CONFLICT(email) DO NOTHING RETURNING id',{'name':field(b,'name',max:100),'email':email,'hash':BCrypt.hashpw(password(b),BCrypt.gensalt(logRounds:12))});
    if(res.isEmpty) throw ApiError(409,'Email уже зарегистрирован');
    return json({'message':'Регистрация отправлена на подтверждение'},201);
  });
  router.post('/auth/login',(Request r) async {
    limit(r); final b=await body(r); final p=password(b);
    final us=rows(await q('SELECT * FROM users WHERE email=@email',{'email':field(b,'email').toLowerCase()}));
    if(us.isEmpty || !BCrypt.checkpw(p,us.first['password_hash'] as String)) throw ApiError(401,'Неверный email или пароль');
    final u=us.first;
    if(u['status']!='active') throw ApiError(403,u['status']=='pending'?'Ожидается подтверждение регистрации':'Аккаунт заблокирован');
    final random=Random.secure(); final token=base64UrlEncode(List.generate(32,(_)=>random.nextInt(256)));
    await q('DELETE FROM sessions WHERE expires_at<=now()');
    await q("INSERT INTO sessions(token_hash,user_id,expires_at) VALUES(@token,@id,now()+interval '12 hours')",{'token':hashToken(token),'id':u['id']});
    return json({'token':token,'user':{'id':u['id'],'name':u['name'],'email':u['email'],'role':u['role'],'status':u['status']}});
  });
  router.get('/auth/me',(Request r) async=>json(await auth(r)));
  router.post('/auth/logout',(Request r) async {await q('DELETE FROM sessions WHERE token_hash=@token',{'token':hashToken(tokenOf(r))});return json({'ok':true});});
  router.get('/rooms',(Request r) async {await auth(r);return json(rows(await q('SELECT $roomCols FROM rooms WHERE active ORDER BY id')));});
  router.get('/rooms/<id>/schedule',(Request r,String id) async {
    await auth(r); return json(rows(await q("SELECT starts_at,ends_at FROM bookings WHERE room_id=@id AND status='confirmed' AND ends_at>now() ORDER BY starts_at",{'id':idOf(id)})));
  });
  router.get('/bookings/mine',(Request r) async {final u=await auth(r);return json(rows(await q('SELECT $bookingCols FROM bookings b JOIN rooms r ON r.id=b.room_id JOIN users u ON u.id=b.user_id WHERE b.user_id=@id ORDER BY b.starts_at DESC',{'id':u['id']})));});
  router.post('/bookings',(Request r) async {
    final u=await auth(r);final b=await body(r);final room=idOf(b['room_id']);final start=instant(b,'starts_at');final end=instant(b,'ends_at');final purpose=field(b,'purpose',max:300);
    if(start.isBefore(DateTime.now().toUtc()) || !end.isAfter(start) || end.difference(start)>const Duration(hours:24)) throw ApiError(400,'Выберите будущее время, длительность до 24 часов');
    final booking=await db.runTx((tx) async {
      final rr=await tx.execute(Sql.named('SELECT active FROM rooms WHERE id=@id FOR UPDATE'),parameters:{'id':room});
      if(rr.isEmpty || rr.first[0]!=true) throw ApiError(404,'Комната недоступна');
      final conflict=await tx.execute(Sql.named("SELECT id FROM bookings WHERE room_id=@id AND status='confirmed' AND starts_at<@end AND ends_at>@start"),parameters:{'id':room,'start':start,'end':end});
      if(conflict.isNotEmpty) throw ApiError(409,'Комната уже занята на это время');
      return await tx.execute(Sql.named('INSERT INTO bookings(room_id,user_id,starts_at,ends_at,purpose) VALUES(@room,@uid,@start,@end,@purpose) RETURNING id'),parameters:{'room':room,'uid':u['id'],'start':start,'end':end,'purpose':purpose});
    });
    return json({'id':booking.first[0]},201);
  });
  router.post('/bookings/<id>/cancel',(Request r,String id) async {
    final u=await auth(r); final res=await q("UPDATE bookings SET status='cancelled' WHERE id=@id AND status='confirmed' AND (user_id=@uid OR @admin) AND (starts_at>now() OR @admin) RETURNING id",{'id':idOf(id),'uid':u['id'],'admin':admins.contains(u['role'])});
    if(res.isEmpty) throw ApiError(404,'Бронирование недоступно для отмены');return json({'ok':true});
  });
  router.get('/admin/rooms',(Request r) async {await auth(r,roles:admins);return json(rows(await q('SELECT $roomCols FROM rooms ORDER BY id')));});
  Future<Response> saveRoom(Request r,[String? id]) async {
    await auth(r,roles:admins);final b=await body(r);final cap=idOf(b['capacity']);if(cap>200) throw ApiError(400,'Вместимость от 1 до 200');
    final p=<String,dynamic>{'name':field(b,'name',max:100),'capacity':cap,'description':field(b,'description',max:500),'active':b['active']!=false};
    try {
      final result=id==null?await q('INSERT INTO rooms(name,capacity,description,active) VALUES(@name,@capacity,@description,@active) RETURNING id',p):await q('UPDATE rooms SET name=@name,capacity=@capacity,description=@description,active=@active WHERE id=@id RETURNING id',{...p,'id':idOf(id)});
      if(result.isEmpty) throw ApiError(404,'Комната не найдена');return json({'id':result.first[0]},id==null?201:200);
    } on ServerException catch(e) {if(e.code=='23505') throw ApiError(409,'Название комнаты уже используется');rethrow;}
  }
  router.post('/admin/rooms',(Request r)=>saveRoom(r));
  router.put('/admin/rooms/<id>',(Request r,String id)=>saveRoom(r,id));
  router.get('/admin/bookings',(Request r) async {await auth(r,roles:admins);return json(rows(await q('SELECT $bookingCols FROM bookings b JOIN rooms r ON r.id=b.room_id JOIN users u ON u.id=b.user_id ORDER BY b.starts_at DESC')));});
  router.get('/super/users',(Request r) async {await auth(r,roles:['super_admin']);return json(rows(await q('SELECT id,name,email,role,status,created_at FROM users ORDER BY id')));});
  router.put('/super/users/<id>',(Request r,String id) async {
    await auth(r,roles:['super_admin']);final b=await body(r);final role=field(b,'role');final status=field(b,'status');
    if(!['user','admin'].contains(role)||!['pending','active','blocked'].contains(status)) throw ApiError(400,'Недопустимая роль или статус');
    final result=await db.runTx((tx) async {
      final result=await tx.execute(Sql.named("UPDATE users SET role=@role,status=@status WHERE id=@id AND role<>'super_admin' RETURNING id"),parameters:{'role':role,'status':status,'id':idOf(id)});
      if(result.isNotEmpty) await tx.execute(Sql.named('DELETE FROM sessions WHERE user_id=@id'),parameters:{'id':idOf(id)});
      return result;
    });
    if(result.isEmpty) throw ApiError(404,'Пользователь не найден или защищён');return json({'ok':true});
  });
  final origins=(Platform.environment['ALLOWED_ORIGINS']??'http://localhost:8080').split(',').map((s)=>s.trim()).toSet();
  final handler=(Request r) async {
    final origin=r.headers['origin']; final headers=<String,String>{'vary':'Origin','access-control-allow-methods':'GET,POST,PUT,OPTIONS','access-control-allow-headers':'Content-Type, Authorization'};
    if(origin!=null && origins.contains(origin)) headers['access-control-allow-origin']=origin;
    if(origin!=null&&!origins.contains(origin)) return json({'message':'Origin not allowed'},403).change(headers:headers);
    if(r.method=='OPTIONS') return Response(204,headers:headers);
    Response response;
    try {response=await router.call(r);if(response.statusCode==404&&!response.headers.containsKey('content-type')) response=json({'message':'Маршрут не найден'},404);} on ApiError catch(e){response=json({'message':e.message},e.status);} catch(e,st){stderr.writeln('$e\n$st');response=json({'message':'Ошибка сервера'},500);}
    return response.change(headers:headers);
  };
  final server=await io.serve(handler,InternetAddress.anyIPv4,int.parse(Platform.environment['PORT']??'8081'));
  print('CoworkRoom API: ${server.port}');
}
