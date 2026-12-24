#!/usr/bin/env bash
# Деплой проекта shvirtd-example-python на виртуальную машину
set -euo pipefail

REPO_URL="https://github.com/DinarSN/shvirtd-example-python.git"
PROJECT_DIR="$HOME/shvirtd-example-python"

# 1. Забираем свежий код проекта
if [ -d "$PROJECT_DIR" ]; then
  cd "$PROJECT_DIR"
  git pull
else
  git clone "$REPO_URL" "$PROJECT_DIR"
  cd "$PROJECT_DIR"
fi

# 2. Поднимаем стек
docker compose -f compose.yaml -f proxy.yaml up -d --build

# 3. Проверяем, что всё поднялось
docker compose ps
