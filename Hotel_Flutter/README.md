# Hotel Management System — Flutter client

Отдельное приложение для Flutter Web, Windows и Android. Работает с существующим Laravel API `/api/v1`, не создаёт собственную базу и не заменяет React. Исходный backend не изменён. Дизайн изумрудный, золотой и кремовый, интерфейс на русском, суммы в KZT.

## Flutter Web (рекомендуется на учебном ПК)

Существующий Docker-сервер должен работать. Открыть PowerShell в этой папке:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\setup_web.ps1
flutter test
flutter run -d chrome --web-hostname localhost --web-port 5173
```

Скрипт создаёт web runner во временной папке и копирует только web-файлы, не перезаписывая тесты или Dart-код. Адрес API: `http://localhost:8080`. Вход: существующий аккаунт. Не менять `.env` работающего сервера. Браузерные cookies могут быть общими с React.

## Подготовка нативных платформ

Установить актуальный стабильный Flutter SDK: https://docs.flutter.dev/install. Для Android нужен Android SDK (Android Studio), для Windows — Visual Studio с Desktop development with C++. Проверить `flutter doctor`.

Распаковать архив в `Downloads\Hotel_Flutter`. В PowerShell:

```powershell
cd "$HOME\Downloads\Hotel_Flutter"
powershell -NoProfile -ExecutionPolicy Bypass -File .\setup.ps1
flutter analyze
flutter test
```

Скрипт создаёт стандартные Android и Windows runner-файлы через установленный Flutter SDK, не заменяя исходники Dart. В архиве runner-файлы не сгенерированы заранее. HTTP в Android manifest включён только для debug.

## Запуск серверной части

Если сервер уже работает, не повторять инициализацию и не менять .env. В другом PowerShell:

```powershell
cd "$HOME\Downloads\HotelManagementSystem"
docker compose -p hotel-redesign up -d --no-build --wait
docker compose -p hotel-redesign restart nginx
curl.exe -i http://localhost:8080/api/v1/health
```

Если `up --wait` завершится ошибкой только из-за Nginx, проверить `docker compose -p hotel-redesign ps -a`. Если backend здоров, перезапустить Nginx и повторить проверку API. Если имя рабочего проекта другое, проверить `docker compose ls` и использовать его. Не запускать `init.ps1` заново, не выполнять `down -v`.

## Windows

```powershell
cd "$HOME\Downloads\Hotel_Flutter"
flutter run -d windows
```

Адрес входа: `http://localhost:8080`. Использовать существующий аккаунт гостиницы. Логин и пароль те же, что в веб-приложении. Сессия хранится только в оперативной памяти; после закрытия приложения нужно войти заново.

## Android

Для эмулятора Android Studio: `flutter devices`, затем `flutter run -d <ID_ЭМУЛЯТОРА>`. Адрес по умолчанию `http://10.0.2.2:8080`. Если эмулятор не достаёт до Docker на Windows, попробовать USB/ADB reverse.

Для реального телефона включить отладку USB и подключить кабель, подтвердить разрешение. Выполнить:

```powershell
adb devices
adb reverse tcp:8080 tcp:8080
flutter devices
flutter run -d <ID_ТЕЛЕФОНА> --dart-define=HOTEL_API=http://127.0.0.1:8080
```

Если adb отсутствует в PATH, использовать adb.exe из Android SDK platform-tools. В приложении указать `http://127.0.0.1:8080`. Docker публикует порт на loopback Windows, поэтому LAN-доступ по IP компьютера по умолчанию не предусмотрен. Для удалённого подключения нужен HTTPS и соответствующая настройка SANCTUM_STATEFUL_DOMAINS и сессионных cookies на сервере; это не входит в текущую работу. Не открывать учебный backend в интернет.

APK для локальной разработки:

```powershell
flutter build apk --debug
```

Файл: `build\app\outputs\flutter-apk\app-debug.apk`. Для подключения по USB по-прежнему нужен `adb reverse` и работающий API. Release-публикация не настроена.

## Функции

- Вход, регистрация гостя, выход, профиль, проверка здоровья API.
- Навигация по правам из `/me`, на узком экране Drawer, на широком — боковая панель.
- Номера, категории, этажи, услуги, гости, пользователи: списки, создание/редактирование по правам, удаление там, где разрешено существующим API. Поиск номеров и гостей по Enter, фильтры статусов, пагинация.
- Бронирования: создание, подтверждение, отмена, неявка, заселение и выезд; счёт и платежи, начисление услуги, возврат, исключение задолженности по правам.
- Уборка: создание, назначение, переходы статусов.
- Календарь с выбором диапазона, цветами и буквенными обозначениями, горизонтальной прокруткой; отчёты с KPI, загрузкой, заездами и выездами.
- Сессионная авторизация Sanctum: получение CSRF cookie, X-XSRF-TOKEN, cookies сессии и обновление при login. Для локальной разработки отправляется Origin/Referer localhost с портом API, согласно текущему SANCTUM_STATEFUL_DOMAINS. Нет токенов и паролей в исходниках.

## Ограничения и проверка

Flutter и Dart SDK в среде создания отсутствовали. Поэтому не выполнены flutter analyze, flutter test, сборка APK, запуск UI и интеграционные тесты на реальном Laravel. Проверены маршруты, поля и права статически по приложенному проекту; скобки и строки исходников проверены простым лексическим сканером, не компилятором. Тесты в `test/` подготовлены для локального запуска, а не заявлены как пройденные. Это исходники первой версии, не готовый проверенный бинарный файл.

Отложены: печать счёта, экспорт CSV/XLSX и скачивание файла, часть расширенных фильтров (этаж/категория), история финансовых операций, восстановление сессии после закрытия. Платежи отражают существующую локальную реализацию Laravel, не подключают реальный платёжный шлюз. Не повторять платеж после неизвестного результата без проверки счёта. Веб-клиент использует отдельную реализацию API с браузерными cookies. На компьютере пользователя до упаковки прошли 7 тестов и запустился Chrome debug; вход в реальный API не подтверждён. Этот объединённый архив заново не компилировался.
