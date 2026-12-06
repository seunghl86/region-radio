#!/bin/bash
# SBS 프로그램별 팟캐스트 주소를 찾는 방법 조사
UA="Mozilla/5.0 (Linux; Android 14) AppleWebKit/537.36 Chrome/126.0 Mobile Safari/537.36"
g(){ curl -sS -L -m 25 -A "$UA" -e "https://www.sbs.co.kr/" "$1"; }
for pc in ten 0chulpowerfm lovegame afterclub cultwoshow wendy0s; do
  g "https://static.apis.sbs.co.kr/program-api/1.0/menu/$pc" > /tmp/m.json
  python3 - "$pc" <<'P'
import json,sys,re
t=open('/tmp/m.json').read()
try: d=json.loads(t)
except Exception as e: print(sys.argv[1],'ERR',t[:200]); sys.exit()
p=d.get('program',{})
print('##',sys.argv[1],'|',p.get('title'),'| programid',p.get('programid'),'| full',p.get('fullprogramid'),'| vodid',p.get('vodid'))
print('   keys:',list(d.keys()), '| program keys with pod:',{k:v for k,v in p.items() if 'pod' in k.lower() or 'aod' in k.lower() or 'rss' in k.lower()})
for m in re.findall(r'[^"]*(?:podcast|rss|aod)[^"]*',t,flags=re.I)[:12]: print('   hit:',m[:200])
open('/tmp/ids','w').write(' '.join(x for x in {p.get('vodid') or '',p.get('programid') or '',(p.get('fullprogramid') or '').split('_')[-1]} if x))
P
  for id in $(cat /tmp/ids); do R=$(curl -sS -m 25 -A "$UA" -r 0-4000 "https://wizard2.sbs.co.kr/w3/podcast/$id.xml"); echo "   feed $id: ${#R}b items=$(echo "$R" | grep -o '<item>' | wc -l) $(echo "$R" | grep -o '<title>[^<]*' | sed -n '1p;3p' | tr '\n' ' ' | cut -c1-120)"; done
done
