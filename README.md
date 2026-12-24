# 05-virt-04-docker-in-practice

Домашнее задание по Docker: приложение на FastAPI, база MySQL, два прокси (nginx и haproxy), запуск через Docker Compose.

## Состав стека

- **web** — приложение на FastAPI (образ собирается локально), пишет запросы в БД;
- **db** — MySQL 8.0, таблица `requests`, принимает подключения только из внутренней сети;
- **reverse-proxy** — nginx, проксирует web по внутренней сети (8080/tcp);
- **ingress-proxy** — haproxy, единственная точка входа извне: 8090 -> 8080.

## Запуск

```bash
cd ~/shvirtd-example-python
docker compose -f compose.yaml -f proxy.yaml up -d --build
```

## Проверка

```bash
curl http://localhost:8090/
# TIME: ..., IP: 127.0.0.1
```

Запись в БД (IP клиента фиксируется через заголовок `X-Forwarded-For`):

```bash
docker compose exec db mysql -uroot -p"$MYSQL_ROOT_PASSWORD" -e "SELECT * FROM requests;"
```

Дампы `docker inspect` контейнеров db и web — в `shots/05-inspect-db.json` и `shots/05-inspect-web.json`.

## Задача 6 — извлечение бинарника terraform через dive и docker save

Ход работы:

```bash
docker pull hashicorp/terraform:latest
```

Слой с бинарником найден через `dive hashicorp/terraform:latest` — слой `COPY dist/linux/amd64/terraform /bin/terraform` (130 МБ). В переменных сборки слоя видна версия `PRODUCT_VERSION=1.17.3`.

Образ сохранён и распакован:

```bash
cd ~/tf
docker save hashicorp/terraform:latest -o terraform-image.tar
tar -xf terraform-image.tar
cat manifest.json
```

Из `manifest.json` взят последний слой списка `Layers` (верхний слой, тот самый, с COPY), и из него распакован бинарник:

```bash
tar -xf blobs/sha256/801d78587f4bfbcf7626ec0e99b9630ed53863ebf77ebfb40cbddeb3ebd54bbf bin/terraform
chmod +x bin/terraform
./bin/terraform version
# Terraform v1.17.3 on linux_amd64
```

Контрольная сумма извлечённого бинарника:

```bash
sha256sum ~/tf/bin/terraform > ~/virtd-homeworks/05-virt-04-docker-in-practice/shots/terraform.sha256
```

Сам бинарник в репозиторий не включён: 123 МБ превышают лимит GitHub в 100 МБ. Копия хранится локально в `~/tf/bin/terraform`.

## Приложения: снимки

**Основной стек:**

- `00-compose-version.png` — версия Docker Compose (v5.8.1)
- `01-build.png` — сборка образа web и запуск стека (`docker compose up -d`), первый успешный curl
- `02-compose-ps.png` — статус контейнеров: db, ingress-proxy, reverse-proxy, web — все Up
- `03-curl-8090.png` — ответ приложения `TIME: ..., IP: 127.0.0.1` через порт 8090
- `04-db-record.png` — записи в таблице `requests` (MySQL), IP фиксируется через X-Forwarded-For
- `05-inspect-db.json`, `05-inspect-web.json` — дампы `docker inspect` контейнеров db и web

**Задача 6 — извлечение бинарника terraform через dive и docker save:**

- `06-dive-layer.png` — в dive найден слой `COPY dist/linux/amd64/terraform /bin/terraform` (130 МБ), файл виден в дереве слоёв
- `07-docker-save-unpack.png` — образ сохранён (`docker save -o terraform-image.tar`) и распакован; из `manifest.json` взят последний слой списка `Layers` (`blobs/sha256/801d78...`) и из него извлечён `bin/terraform`
- `08-terraform-version.png` — извлечённый бинарник запускается: `Terraform v1.17.3 on linux_amd64` (совпадает с `PRODUCT_VERSION=1.17.3` из переменных сборки в dive)
- `09-terraform-sha256.png` — контрольная сумма извлечённого бинарника (файл `terraform.sha256`)

## Команды для сдачи

```bash
cd ~/virtd-homeworks/05-virt-04-docker-in-practice
git add shots/ README.md
git commit -m "docs: task6 snapshots, checksum, README section"
git push
```
