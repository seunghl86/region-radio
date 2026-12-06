#!/bin/bash
# 다시듣기 파일이 실제로 받아지는지 확인
UA="Mozilla/5.0 (Linux; Android 14) AppleWebKit/537.36 Chrome/126.0 Mobile Safari/537.36"
for u in "https://podcastfile.imbc.com/cgi-bin/podcast.fcgi/podcast/musiccamp/MUSICCAMP_20261204.mp3" "https://podcastdown.sbs.co.kr/powerfm/2026/12/POWER-V0000328482-20261205(14-00)-1796474036410.MP3?vod_id=V0000328482&podcast_id=P0000016991"; do
  echo "=== GET $u"; curl -sS -L -m 30 -A "$UA" -r 0-200000 -o /tmp/a.bin -D - "$u" | grep -iE "^HTTP|content-type|content-range|location" | head -8; ls -l /tmp/a.bin | awk '{print $5" bytes"}'; file /tmp/a.bin | cut -c1-120
done
