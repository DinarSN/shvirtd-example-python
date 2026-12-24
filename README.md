# 05-virt-04-docker-in-practice

Homework on Docker: FastAPI app, MySQL database, two proxies (nginx and haproxy), launched via Docker Compose.

## Stack composition

| Service | Description |
|---|---|
| web | FastAPI application (image built locally), writes each request to the DB |
| db | MySQL 8.0, table `requests`, accepts connections only from the internal network |
| reverse-proxy | nginx, proxies web over the internal network (8080/tcp) |
| ingress-proxy | haproxy, the only entry point from outside: 8090 -> 8080 |

## Launch

```bash
docker compose -f compose.yaml -f proxy.yaml up -d --build
```

## Verification

```bash
curl http://localhost:8090/
# TIME: ..., IP: 127.0.0.1
```

DB record (client IP is captured via the X-Forwarded-For header):

```bash
docker compose exec db mysql -uroot -p"$MYSQL_ROOT_PASSWORD" -e "SELECT * FROM requests;"
```

docker inspect dumps of the db and web containers: `shots/05-inspect-db.json` and `shots/05-inspect-web.json`.

### Stack screenshots

![Docker Compose version](shots/00-compose-version.png)

![Image build and stack up](shots/01-build.png)

![docker compose ps](shots/02-compose-ps.png)

![curl through port 8090](shots/03-curl-8090.png)

![DB records](shots/04-db-record.png)

## Task 6 — extracting the terraform binary with dive and docker save

Steps:

```bash
docker pull hashicorp/terraform:latest
```

The binary layer was located with `dive hashicorp/terraform:latest` — layer `COPY dist/linux/amd64/terraform /bin/terraform` (130 MB). The build-arg `PRODUCT_VERSION=1.17.3` is visible in the layer details.

The image was saved and unpacked:

```bash
cd ~/tf
docker save hashicorp/terraform:latest -o terraform-image.tar
tar -xf terraform-image.tar
cat manifest.json
```

The last entry of the Layers list in manifest.json (the topmost layer, the one with the COPY) was taken, and the binary was unpacked from it:

```bash
tar -xf blobs/sha256/801d78587f4bfbcf7626ec0e99b9630ed53863ebf77ebfb40cbddeb3ebd54bbf bin/terraform
chmod +x bin/terraform
./bin/terraform version
# Terraform v1.17.3 on linux_amd64
```

Checksum of the extracted binary:

```bash
sha256sum ~/tf/bin/terraform > shots/terraform.sha256
```

The binary itself is not included in the repository: 123 MB exceeds the GitHub 100 MB limit. A local copy is stored in `~/tf/bin/terraform`.

### Task 6 screenshots

![dive layer with terraform binary](shots/06-dive-layer.png)

![docker save and unpack](shots/07-docker-save-unpack.png)

![terraform version](shots/08-terraform-version.png)

![terraform checksum](shots/09-terraform-sha256.png)

## Submission commands

```bash
git add shots/ README.md
git commit -m "docs: task6 snapshots, checksum, README section"
git push
```
