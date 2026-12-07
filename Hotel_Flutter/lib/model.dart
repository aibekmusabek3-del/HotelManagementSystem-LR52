import 'api.dart';
const roles = ['super_admin','admin','manager','receptionist','housekeeping','accountant','guest'];
const roomStatuses = ['available','occupied','cleaning','maintenance','out_of_service'];
const bookingStatuses = ['pending','confirmed','checked_in','checked_out','cancelled','no_show'];
const taskStatuses = ['pending','assigned','in_progress','completed','cancelled'];
const labels = <String,String>{'available':'Свободен','occupied':'Занят','cleaning':'Уборка','maintenance':'Обслуживание','out_of_service':'Выведен из эксплуатации','pending':'Ожидает','confirmed':'Подтверждено','checked_in':'Заселён','checked_out':'Выселен','cancelled':'Отменено','no_show':'Неявка','paid':'Оплачено','failed':'Ошибка','refunded':'Возвращено','partially_refunded':'Частичный возврат','assigned':'Назначено','in_progress':'В работе','completed':'Завершено','checkout_cleaning':'Уборка после выезда','scheduled_cleaning':'Плановая уборка','inspection':'Инспекция','repair':'Ремонт','low':'Низкий','normal':'Обычный','high':'Высокий','urgent':'Срочный','cash':'Наличные','card':'Карта','transfer':'Перевод','super_admin':'Супер-администратор','admin':'Администратор','manager':'Менеджер','receptionist':'Ресепшен','housekeeping':'Уборка','accountant':'Бухгалтер','guest':'Гость'};
String tr(dynamic x) => labels[x?.toString()] ?? x?.toString() ?? '—';
String nameOf(dynamic x) { final r = mapOf(x); return '${r['first_name'] ?? ''} ${r['last_name'] ?? ''}'.trim(); }
String money(dynamic x) { if (x == null) return '—'; final s = x.toString(); final parts = s.split('.'); final integer = parts.first.replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ' '); return '$integer,${parts.length > 1 ? parts[1].padRight(2,'0') : '00'} ₸'; }
String day([int offset = 0]) => isoDay(DateTime.now().add(Duration(days:offset)));
String isoDay(DateTime d) => '${d.year.toString().padLeft(4,'0')}-${d.month.toString().padLeft(2,'0')}-${d.day.toString().padLeft(2,'0')}';
String shortDate(dynamic value) { final d = DateTime.tryParse(value?.toString() ?? '')?.toLocal(); if (d == null) return value?.toString() ?? '—'; return '${d.day.toString().padLeft(2,'0')}.${d.month.toString().padLeft(2,'0')}.${d.year}'; }
String loginDate(dynamic value) { final d = DateTime.tryParse(value?.toString() ?? '')?.toLocal(); if (d == null) return '—'; const months=['января','февраля','марта','апреля','мая','июня','июля','августа','сентября','октября','ноября','декабря']; return '${d.day} ${months[d.month-1]} ${d.year}, ${d.hour.toString().padLeft(2,'0')}:${d.minute.toString().padLeft(2,'0')}'; }
bool can(RowData u, String p) => (u['roles'] is List && u['roles'].contains('super_admin')) || (u['permissions'] is List && u['permissions'].contains(p));
String datePart(dynamic value) { final s=value?.toString()??''; return s.length>=10?s.substring(0,10):s; }
String roomCell(RowData r, String d) { if (['maintenance','out_of_service'].contains(r['status'])) return 'blocked'; return rowsOf(r['bookings']).any((b) => datePart(b['check_in']).compareTo(d)<=0 && datePart(b['check_out']).compareTo(d)>0) ? 'booked' : 'free'; }
