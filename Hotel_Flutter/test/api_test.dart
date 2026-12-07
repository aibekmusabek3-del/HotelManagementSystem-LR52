import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:hotel_flutter/api.dart';
void main(){
  test('CSRF, session rotation and me on a local mock server',() async {
    final server=await HttpServer.bind(InternetAddress.loopbackIPv4,0);
    final api=HotelApi('http://127.0.0.1:${server.port}');
    final paths=<String>[];
    server.listen((req) async {
      paths.add(req.uri.path);
      final res=req.response;
      res.headers.contentType=ContentType.json;
      final origin=req.headers.value('origin');
      if(origin!='http://localhost:${server.port}'){res.statusCode=403;res.write('{}');await res.close();return;}
      if(req.uri.path=='/sanctum/csrf-cookie'){
        res.cookies.add(Cookie('XSRF-TOKEN','abc%3D')..path='/');res.cookies.add(Cookie('hotel_session','before')..path='/');res.statusCode=204;
      } else if(req.uri.path=='/api/v1/login'){
        final payload=jsonDecode(await utf8.decoder.bind(req).join());
        if(req.headers.value('x-xsrf-token')!='abc='||!req.cookies.any((c)=>c.name=='hotel_session'&&c.value=='before')||payload['email']!='guest@hotel.test'){res.statusCode=419;res.write('{}');}
        else {res.cookies.add(Cookie('hotel_session','after')..path='/');res.write('{"data":{"id":1}}');}
      } else if(req.uri.path=='/api/v1/me'){
        if(req.cookies.any((c)=>c.name=='hotel_session'&&c.value=='after')){res.write('{"data":{"id":1,"roles":["guest"]}}');}else{res.statusCode=401;res.write('{}');}
      } else {res.statusCode=404;res.write('{}');}
      await res.close();
    });
    try{final u=await api.authenticate({'email':'guest@hotel.test','password':'mock-only'});expect(u['id'],1);expect(paths,['/sanctum/csrf-cookie','/api/v1/login','/api/v1/me']);}finally{api.close();await server.close(force:true);}
  });
}
