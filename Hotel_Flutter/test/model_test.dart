import 'package:flutter_test/flutter_test.dart';
import 'package:hotel_flutter/model.dart';
import 'package:hotel_flutter/api.dart';
void main(){
  test('permission gate',(){expect(can({'roles':['guest'],'permissions':['rooms.view']},'rooms.view'),true);expect(can({'roles':['guest'],'permissions':[]},'users.manage'),false);expect(can({'roles':['super_admin']},'users.manage'),true);});
  test('pagination and resource shapes',(){expect(rowsOf({'data':[{'id':1}]}).single['id'],1);expect(rowsOf([{'id':2}]).single['id'],2);});
  test('calendar checkout excluded and maintenance takes priority',(){final room={'status':'available','bookings':[{'check_in':'2026-12-07','check_out':'2026-12-09'}]};expect(roomCell(room,'2026-12-07'),'booked');expect(roomCell(room,'2026-12-09'),'free');expect(roomCell({...room,'status':'maintenance'},'2026-12-07'),'blocked');});
  test('money exact decimal display',(){expect(money('12345.60'),'12 345,60 ₸');});
  test('remote HTTP rejected',(){expect(()=>HotelApi('http://192.168.1.10:8080'),throwsFormatException);});
}
