#!/bin/bash
# 다시듣기 자료 2차 조사: KBS 주소 형식, SBS·MBC 목록 형식과 파일 접근
UA="Mozilla/5.0 (Linux; Android 14) AppleWebKit/537.36 Chrome/126.0 Mobile Safari/537.36"
g(){ curl -sS -L -m 25 -A "$UA" ${2:+-e "$2"} "$1"; }
h(){ echo "--- HEAD $1"; curl -sS -I -L -m 20 -A "$UA" "$1" 2>&1 | grep -iE "^HTTP|content-type|content-length|location" | head -6; }
echo "=== KBS podcast api"
for q in "" "&program_code=R2014-0355" "&page=1&page_size=3" "&program_code=R2014-0355&page=1&page_size=3" "&sort_option=new&page=1&page_size=3"; do
  for ep in contents/podcast podcast podcast/list podcast/program podcast/episode contents/podcast/list contents/aod contents/radio; do
    R=$(g "https://static.api.kbs.co.kr/mediafactory/v1/$ep?rtype=json$q" "https://kong.kbs.co.kr/"); [ ${#R} -gt 2 ] && echo "[$ep $q] ${#R}b: $(echo "$R" | head -c 600 | tr '\n' ' ')"
  done
done
echo "=== KBS kong js endpoints"
g "https://kong.kbs.co.kr/" > /tmp/kong.html
grep -oE '(src|href)="[^"]+\.js[^"]*"' /tmp/kong.html | head -20
for js in $(grep -oE 'src="[^"]+\.js[^"]*"' /tmp/kong.html | sed 's/src="//;s/"$//' | head -12); do
  case "$js" in http*) u="$js";; //*) u="https:$js";; /*) u="https://kong.kbs.co.kr$js";; *) u="https://kong.kbs.co.kr/$js";; esac
  g "$u" > /tmp/j.js; echo "js $u $(wc -c </tmp/j.js)b"
  grep -oE '(https?:)?//[a-z0-9.]*kbs\.co\.kr/[A-Za-z0-9/_.-]*(api|v1)[A-Za-z0-9/_.?=&{}$-]*' /tmp/j.js | sort -u | head -40
  grep -oE '"/?(mediafactory|landing|api)/[A-Za-z0-9/_.?=&-]+"' /tmp/j.js | sort -u | head -40
done
echo "=== SBS feed head"
curl -sS -m 25 -A "$UA" -r 0-9000 "https://wizard2.sbs.co.kr/w3/podcast/V0000328482.xml" | tr '\n' ' ' | sed 's/<item>/\n<item>/g' | sed -n '2,4p' | cut -c1-900
for id in 22000014184 V22000014184 V2000010839 22000017324; do R=$(curl -sS -m 25 -A "$UA" -r 0-3000 "https://wizard2.sbs.co.kr/w3/podcast/$id.xml"); echo "[sbs $id] ${#R}b items=$(echo "$R" | grep -o '<item>' | wc -l) $(echo "$R" | grep -o '<title>[^<]*' | head -2 | tr '\n' ' ')"; done
E1=$(curl -sS -m 25 -A "$UA" -r 0-9000 "https://wizard2.sbs.co.kr/w3/podcast/V0000328482.xml" | grep -oE 'https?://podcastdown[^"<]+' | head -1); echo "enc $E1"; h "$E1"; h "$(echo "$E1" | sed 's/^http:/https:/')"
echo "=== MBC feed item"
g "https://minicast.imbc.com/PodCast/pod.aspx?code=1000588100000100000" | tr '\n' ' ' | sed 's/<item>/\n<item>/g' | sed -n '2,3p' | cut -c1-900
h "https://podcastfile.imbc.com/cgi-bin/podcast.fcgi/podcast/moviemusic/MOVIEMUSIC_20261206.mp3"
