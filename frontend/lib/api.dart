import 'dart:convert';
import 'package:http/http.dart' as http;
class Api {
  static const base=String.fromEnvironment('API_URL',defaultValue:'http://localhost:8081');
  String? token;
  Future<dynamic> call(String path,{String method='GET',Map<String,dynamic>? body}) async {
    final r=http.Request(method,Uri.parse('$base$path'));
    r.headers['Content-Type']='application/json';
    if(token!=null) r.headers['Authorization']='Bearer $token';
    if(body!=null) r.body=jsonEncode(body);
    final response=await http.Response.fromStream(await r.send().timeout(const Duration(seconds:70))).timeout(const Duration(seconds:20));
    final data=jsonDecode(utf8.decode(response.bodyBytes));
    if(response.statusCode>=400) throw Exception(data is Map?data['message']??'Ошибка ${response.statusCode}':'Ошибка ${response.statusCode}');
    return data;
  }
}
