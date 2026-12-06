#!/bin/bash
# 방송사별 다시듣기(팟캐스트) 자료가 열려 있는지 조사하는 점검용 스크립트
UA="Mozilla/5.0 (Linux; Android 14) AppleWebKit/537.36 Chrome/126.0 Mobile Safari/537.36"
g(){ curl -sS -L -m 25 -A "$UA" ${2:+-e "$2"} "$1"; }
D=$(TZ=Asia/Seoul date +%Y%m%d)
echo "=== MBC programs"
g "https://miniunit.imbc.com/Schedule?rtype=json" "http://mini.imbc.com/" > /tmp/mbc.json
python3 - <<'P'
import json
d=json.load(open('/tmp/mbc.json'))['Programs']
seen={}
for p in d:
    if p['Channel'] in('STFM','FM4U'): seen[(p['Channel'],p['ProgramTitle'])]=(p['BroadCastID'],p.get('PodCastURL'),p.get('HomePageUrl'))
print(len(seen),'programs; with PodCastURL:',sum(1 for v in seen.values() if v[1]))
for k,v in list(seen.items())[:60]: print(k[0],k[1],'|',v[0],'|',v[1])
open('/tmp/mbcids','w').write('\n'.join(v[0] for v in list(seen.values())[:4]))
P
for id in $(cat /tmp/mbcids); do for u in "https://minicast.imbc.com/PodCast/pod.aspx?code=$id" "http://minicast.imbc.com/PodCast/pod.aspx?code=$id"; do
  R=$(g "$u"); echo "--- $u : $(echo "$R" | wc -c) bytes, enclosures $(echo "$R" | grep -o '<enclosure' | wc -l)"; echo "$R" | head -c 500 | tr '\n' ' '; echo; echo "$R" | grep -o '<enclosure[^>]*>' | head -2
done; done
echo "=== SBS power schedule fields"
g "https://static.cloud.sbs.co.kr/schedule/${D:0:4}/$((10#${D:4:2}))/$((10#${D:6:2}))/Power.json" > /tmp/sbs.json
python3 - <<'P'
import json
for p in json.load(open('/tmp/sbs.json')): print(p['title'],'|',p.get('programcode'),'|',p.get('programId'),'|',p.get('vod_url'),'|',p.get('homepage_url'))
P
for u in "https://programs.sbs.co.kr/radio/cultwoshow/aods/58279" "https://programs.sbs.co.kr/radio/cultwoshow/main" "https://static.apis.sbs.co.kr/program-api/1.0/menu/cultwoshow" "https://wizard2.sbs.co.kr/w3/podcast/V0000328482.xml" "https://static.apis.sbs.co.kr/play-api/1.0/onair/channel/S07"; do
  R=$(g "$u" "https://www.sbs.co.kr/"); echo "--- $u : $(echo "$R" | wc -c) bytes"; echo "$R" | head -c 700 | tr '\n' ' '; echo
  echo "$R" | grep -oE 'https?://[A-Za-z0-9./_?=&%-]*(api|podcast|rss|\.mp3|\.m4a|\.xml)[A-Za-z0-9./_?=&%-]*' | sort -u | head -15
done
echo "=== KBS schedule item fields"
g "https://static.api.kbs.co.kr/mediafactory/v1/schedule/weekly?rtype=json&local_station_code=00&channel_code=25&program_planned_date_from=$D&program_planned_date_to=$D" > /tmp/kbs.json
python3 - <<'P'
import json
s=json.load(open('/tmp/kbs.json'))[0]['schedules']
print({k:v for k,v in s[3].items() if v and ('url' in k or 'code' in k or 'id' in k or 'http' in str(v))})
for p in s[:25]: print(p['program_title'],'|',p['program_code'],'|',p.get('homepage_url'),'|',p.get('podcast_url') , '|', p.get('program_id'))
P
for u in "https://program.kbs.co.kr/2fm/radio/gayo/pc/index.html" "https://static.api.kbs.co.kr/mediafactory/v1/contents/podcast?rtype=json&channel_code=25" "https://pod.kbs.co.kr/" "https://static.api.kbs.co.kr/mediafactory/v1/podcast/list?rtype=json" "https://kong.kbs.co.kr/"; do
  R=$(g "$u" "https://www.kbs.co.kr/"); echo "--- $u : $(echo "$R" | wc -c) bytes"; echo "$R" | head -c 500 | tr '\n' ' '; echo
  echo "$R" | grep -oE 'https?://[A-Za-z0-9./_?=&%-]*(api|podcast|rss|\.mp3|\.m4a|\.xml)[A-Za-z0-9./_?=&%-]*' | sort -u | head -15
done
