# shvirtd-example-python — итоговая работа по Docker

Проект поднимает веб-стек из четырёх сервисов: FastAPI-приложение пишет каждый входящий запрос в базу MySQL, а трафик проходит через два прокси — nginx (ingress) и haproxy (reverse proxy).

## Архитектура

```
клиент
   |
   v  :8090
[ ingress-proxy: nginx ]      -- принимает трафик извне
   |
   v  :8080
[ reverse-proxy: haproxy ]    -- балансировка на бэкенд
   |
   v  :5000
[ web: FastAPI (uvicorn) ]
   |
   v  :3306
[ db: MySQL 8 ]
```

- **ingress-proxy** (nginx) — слушает 8090, проксирует на haproxy;
- **reverse-proxy** (haproxy 2.4) — слушает 8080, балансирует на web через docker DNS;
- **web** (FastAPI/uvicorn) — приложение на Python 3.12, пишет время и IP каждого запроса в БД;
- **db** (MySQL 8) — база `server_db`, таблица `requests`, пользователь `app`.

## Как запустить

```bash
git clone https://github.com/DinarSN/shvirtd-example-python
cd shvirtd-example-python

# переменные окружения
cp .env.example .env   # при необходимости отредактируйте

# сборка и запуск
docker compose -f compose.yaml up -d --build

# проверка
curl http://127.0.0.1:8090
# ответ: "TIME: <дата-время>, IP: <адрес клиента>"
```

Внешняя проверка с другой машины:

```bash
curl http://<IP_ВМ>:8090
# "TIME: 2026-12-24 20:03:47, IP: 91.245.43.181"
```

Проверка записи в БД:

```bash
docker compose exec db sh -c 'mysql -uapp -p$MYSQL_PASSWORD $MYSQL_DATABASE -e "SELECT * FROM requests"'
```

## Проверка снимками

Снимки работы стека лежат в папке [shots/](shots/):

| Файл | Что показывает |
|------|----------------|
| `shots/00-compose-version.png` | версия Docker Compose (v5.8.1) |
| `shots/01-build.png` | сборка образа web и подъём всех четырёх контейнеров |
| `shots/03-compose-ps.png` | статус контейнеров: все Up, порты и образы |
| `shots/03-curl-8090.png` | живой ответ приложения на 8090 |
| `shots/03-db-record.png` | записи в таблице requests: время и IP каждого запроса |
| `shots/04-inspect-db.json` | полный дамп `docker inspect` контейнера db |
| `shots/04-inspect-web.json` | полный дамп `docker inspect` контейнера web |

В дампах inspect видно: web работает под командой `uvicorn main:app --host 0.0.0.0 --port 5000`, db — под `docker-entrypoint.sh` с процессом `mysqld`, оба контейнера в статусе `running`.

## Что было сломано и как чинилось

| Проблема | Причина | Решение |
|----------|---------|---------|
| Ошибка include cycle | `proxy.yaml` подключал сам себя через `include:` | лишний `include:` убран, остался только `compose.yaml` |
| Дубль флага в deploy.sh | дважды передавался `-f proxy.yaml` | в скрипте оставлен единственный `-f compose.yaml` |
| `Access denied` в MySQL | том базы инициализировался раньше новых переменных окружения | том переинициализирован, пользователь `app` создан заново |
| 503 от haproxy | конфиг содержал прибитый IP бэкенда и без резолверов; при старте раньше web имя не резолвилось | `server web web:5000 check` + секция `resolvers` с docker DNS (127.0.0.11:53), `init-addr libc,none` |
| Ошибка `missing port specification` | haproxy 2.4 требует порт в адресе nameserver | `nameserver local-dns 127.0.0.11:53` |
| 502 от nginx | контейнер haproxy падал на старте из-за ошибки в конфиге и бесконечно рестартовал | исчез сам после исправления конфига |

## Структура проекта

```
compose.yaml          -- описание всех четырёх сервисов
Dockerfile.python     -- образ web (python:3.12-slim)
haproxy/reverse/haproxy.cfg -- конфиг haproxy с резолверами docker
.env / .env.example   -- переменные окружения (пароли не в репозитории)
shots/                -- снимки проверки работы
```

## Выводы

Стек развёрнут через Docker Compose и проверен насквозь: запрос проходит nginx -> haproxy -> FastAPI и попадает в MySQL. Каждый этап отладки задокументирован снимками в `shots/`.
