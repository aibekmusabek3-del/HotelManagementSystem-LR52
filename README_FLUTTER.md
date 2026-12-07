# Hotel Management System + Flutter Web

В архиве оригинальные React, Laravel, MySQL/Docker и отдельная папка `Hotel_Flutter` (v1.1.1). Исходный .env с паролями не включён. Существующий .env и тома базы не удалять. Backend, React, nginx и docker-compose.yml не изменены.

## Если сайт уже запущен

Скопировать папку `Hotel_Flutter` в текущую папку проекта или отдельно. В PowerShell перейти в неё и выполнить:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\setup_web.ps1
flutter test
flutter run -d chrome --web-hostname localhost --web-port 5173
```

Адрес Flutter: http://localhost:5173. Адрес API: http://localhost:8080. Логин: super_admin@hotel.test, пароль существующей гостиничной системы.

## Если это новый компьютер

Для совершенно новой базы, только если нет существующего тома базы и файла .env, выполнить в корне `powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\init.ps1`, затем `docker compose -p hotel-redesign up -d --build`, проверить `docker compose -p hotel-redesign ps`, после готовности backend перезапустить nginx командой `docker compose -p hotel-redesign restart nginx`, проверить `curl.exe -i http://localhost:8080/api/v1/health`, затем выполнить `docker compose -p hotel-redesign exec -T backend php artisan db:seed --force` для новой демонстрационной базы. При переносе существующей базы необходимы исходные настройки и резервная копия. Не запускать init повторно поверх существующей базы. Не использовать down -v.

## Проверка

До упаковки пользователь сообщил: Flutter analyze — 0 ошибок, 0 предупреждений, 4 информационных замечания; flutter test — 7 пройденных тестов; Chrome debug — запущен. В архиве воспроизведены исходники, web-обновление, исправленный тест и зависимость flutter_lints. Точное состояние локальных файлов и lock-файл пользователя недоступны. Повторная компиляция объединённого архива и реальная авторизация не проверены. Flutter SDK, сгенерированные runner-файлы, кэши и база данных не включены. Для web runner используется setup_web.ps1.
