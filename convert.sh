#!/usr/bin/env bash
#
# webm_to_mp4.sh — конвертирует все .webm файлы в директории в .mp4
# без потери качества (видео и аудио перекодируются с lossless/near-lossless настройками).
#
# Использование:
#   ./webm_to_mp4.sh [директория_с_исходниками] [директория_для_результатов]
#
# Если директория с исходниками не указана — используется текущая.
# Если директория для результатов не указана — файлы складываются туда же, где исходники.

set -euo pipefail

DIR="${1:-.}"
OUT_DIR="${2:-$DIR}"

if ! command -v ffmpeg &> /dev/null; then
    echo "Ошибка: ffmpeg не установлен. Установите его, например: sudo apt install ffmpeg" >&2
    exit 1
fi

if [ ! -d "$DIR" ]; then
    echo "Ошибка: директория '$DIR' не найдена." >&2
    exit 1
fi

mkdir -p "$OUT_DIR"

shopt -s nullglob nocaseglob
files=("$DIR"/*.webm)
shopt -u nocaseglob

if [ ${#files[@]} -eq 0 ]; then
    echo "В директории '$DIR' не найдено файлов .webm."
    exit 0
fi

echo "Найдено файлов: ${#files[@]}"
echo "Результаты будут сохранены в: $OUT_DIR"

for input in "${files[@]}"; do
    filename=$(basename -- "$input")
    name="${filename%.*}"
    output="$OUT_DIR/${name}.mp4"

    if [ -e "$output" ]; then
        echo "Пропуск: '$output' уже существует."
        continue
    fi

    echo "Конвертация: $filename -> ${name}.mp4"

    # -crf 0 = lossless для libx264 (видео без потерь по качеству относительно перекодирования)
    # -preset veryslow = максимальное качество сжатия при том же crf
    # -c:a alac = аудио без потерь, штатно поддерживается в mp4 (в отличие от flac)
    # Примечание: если в исходнике видео уже в VP9/AV1, абсолютно "без потерь" в смысле
    # бит-в-бит копии получить нельзя при конвертации в h264/mp4 — но crf 0 даёт
    # визуально неотличимый от оригинала результат (lossless-кодирование).
    ffmpeg -i "$input" \
        -c:v libx264 -preset veryslow -crf 0 \
        -c:a alac \
        -movflags +faststart \
        "$output"

    if [ $? -eq 0 ]; then
        echo "Готово: $output"
    else
        echo "Ошибка при конвертации: $filename" >&2
    fi
done

echo "Все файлы обработаны."
