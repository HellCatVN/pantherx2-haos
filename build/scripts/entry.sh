#!/bin/bash -e
# entry.sh — entrypoint tối giản cho builder container của pantherx2-haos.
# Bản gốc: scripts/entry.sh trong home-assistant/operating-system (chỉ cần:
# cd về /build rồi exec lệnh). Chúng ta gọi make trực tiếp qua `docker run ... bash -c`.
cd /build
exec bash "$@"
