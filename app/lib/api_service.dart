import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
class ApiService {
 static const baseUrl=String.fromEnvironment('API_BASE_URL',defaultValue:'http://10.0.2.2:8000');
 static Future<String?> get token async=>(await SharedPreferences.getInstance()).getString('mp_token');
 static Future<void> save(String t) async=>(await SharedPreferences.getInstance()).setString('mp_token',t);
 static Future<void> logout() async=>(await SharedPreferences.getInstance()).remove('mp_token');
 static Future<dynamic> request(String path,{String method='GET',Map<String,dynamic>? body,bool auth=true}) async {
  final h={'Content-Type':'application/json'};final t=await token;if(auth&&t!=null)h['Authorization']='Bearer $t';
  final u=Uri.parse('$baseUrl$path');late http.Response r;
  if(method=='POST')r=await http.post(u,headers:h,body:jsonEncode(body??{}));else r=await http.get(u,headers:h);
  final d=r.body.isEmpty?{}:jsonDecode(r.body);if(r.statusCode<200||r.statusCode>=300)throw Exception(d['detail']??'خطای سرور');return d;
 }
 static Future<dynamic> login(String u,String p) async {
  final d=await request('/auth/login',method:'POST',auth:false,body:{'username':u,'password':p});await save(d['access_token']);return d;
 }
}
