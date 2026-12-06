#!/bin/bash
# 방송 주소별 실제 음질(코덱·비트레이트)을 재는 점검용 스크립트
sudo apt-get install -y -qq ffmpeg >/dev/null 2>&1
UA="Mozilla/5.0 (Linux; Android 14) AppleWebKit/537.36 Chrome/126.0 Mobile Safari/537.36"
m(){ # 이름, 주소, 리퍼러
  local n="$1" u="$2" r="$3"
  [ -z "$u" ] && { echo "## $n : 주소 없음"; return; }
  rm -f /tmp/o.mka
  local info=$(timeout 40 ffprobe -v error -user_agent "$UA" ${r:+-referer "$r"} -select_streams a -show_entries stream=codec_name,profile,sample_rate,channels,bit_rate -of csv=p=0 "$u" 2>&1 | tr '\n' ' ' | cut -c1-200)
  timeout 60 ffmpeg -v error -user_agent "$UA" ${r:+-referer "$r"} -t 15 -i "$u" -vn -map 0:a:0 -c:a copy -f matroska /tmp/o.mka 2>/dev/null
  local sz=$(stat -c %s /tmp/o.mka 2>/dev/null || echo 0)
  echo "## $n : [$info] 실측 $((sz*8/15/1000))kbps"
}
g(){ curl -sS -m 20 -A "$UA" ${2:+-e "$2"} "$1"; }
for c in 21 22 25; do
  J=$(g "https://cfpwwwapi.kbs.co.kr/api/v1/landing/live/channel_code/$c" "https://onair.kbs.co.kr/")
  echo "$J" | python3 -c "
import sys,json
for i,it in enumerate(json.load(sys.stdin).get('channel_item',[])): print('KBS$c item',i,it.get('media_type'),it.get('bitrate'),it.get('channel_id'),it.get('service_url','').split('?')[0])"
  n=$(echo "$J" | python3 -c "import sys,json;print(len(json.load(sys.stdin).get('channel_item',[])))")
  for i in $(seq 0 $((n-1))); do U=$(echo "$J" | python3 -c "import sys,json;print(json.load(sys.stdin)['channel_item'][$i]['service_url'])"); m "KBS$c-$i" "$U" "https://onair.kbs.co.kr/"; done
done
for ch in sfm mfm; do for ag in webapp android ios pc; do
  U=$(g "https://sminiplay.imbc.com/aacplay.ashx?agent=$ag&channel=$ch" "http://mini.imbc.com/" | tr -d '"\r\n'); echo "MBC $ch $ag -> ${U%%\?*}"; case "$U" in http*) m "MBC-$ch-$ag" "$U" "http://mini.imbc.com/";; esac
done; done
for p in powerpc/powerfm powerfm/powerfm lovepc/lovefm lovefm/lovefm; do
  U=$(g "https://apis.sbs.co.kr/play-api/1.0/livestream/$p?protocol=hls&ssl=Y" "https://www.sbs.co.kr/" | tr -d '"\r\n'); echo "SBS $p -> ${U%%\?*}"; case "$U" in http*) m "SBS-$p" "$U" "https://www.sbs.co.kr/";; esac
done
m TBS "https://cdnfm.tbs.seoul.kr/tbs/_definst_/tbs_fm_web_360.smil/playlist.m3u8"
m EBS "https://ebsonair.ebs.co.kr/fmradiofamilypc/familypc1m/playlist.m3u8"
m JAZZ-swiss-aac "https://stream.srg-ssr.ch/m/rsj/aacp_96"
m JAZZ-swiss-mp3 "https://stream.srg-ssr.ch/m/rsj/mp3_128"
m JAZZ-fip-hifi "https://icecast.radiofrance.fr/fipjazz-hifi.aac"
m JAZZ-fip-mid "https://icecast.radiofrance.fr/fipjazz-midfi.mp3"
m JAZZ-jazz24 "https://live.amperwave.net/direct/ppm-jazz24aac256-ibc1"
m JAZZ-kcsm "https://ice5.securenetsystems.net/KCSM"
m JAZZ-soma "https://ice1.somafm.com/sonicuniverse-256-mp3"
m JAZZ-wbgo "https://wbgo.streamguys1.com/wbgo128"
m JAZZ-tsf "https://tsfjazz.ice.infomaniak.ch/tsfjazz-high.mp3"
