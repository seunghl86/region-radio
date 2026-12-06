package kr.regionradio

import android.util.Xml
import org.xmlpull.v1.XmlPullParser
import java.net.HttpURLConnection
import java.net.URL

/** 다시듣기 한 편 */
data class Episode(val title: String, val date: String, val duration: String, val url: String)

/**
 * 방송사가 공개한 팟캐스트 목록에서 다시듣기 회차를 읽는다.
 * 목록이 수천 편인 프로그램도 있어 앞쪽(최신) 일부만 읽고 끊는다.
 */
object Podcast {
    const val SBS_PREFIX = "sbs:"
    private val MONTHS = listOf("Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec")

    /** 네트워크 호출이므로 백그라운드 스레드에서 부른다. */
    fun load(feed: String, max: Int = 40): List<Episode> {
        val out = ArrayList<Episode>()
        var conn: HttpURLConnection? = null
        try {
            var address = feed
            if (feed.startsWith(SBS_PREFIX)) {
                // SBS: 프로그램 코드 → 프로그램 정보의 다시보기 번호 → 팟캐스트 목록 주소
                val body = StreamResolver.get(
                    "https://static.apis.sbs.co.kr/program-api/1.0/menu/" + feed.removePrefix(SBS_PREFIX),
                    "https://www.sbs.co.kr/"
                )
                val vod = org.json.JSONObject(body).getJSONObject("program").optString("vodid").trim()
                if (vod.isEmpty()) return out
                address = "https://wizard2.sbs.co.kr/w3/podcast/$vod.xml"
            }
            conn = URL(address).openConnection() as HttpURLConnection
            conn.connectTimeout = 8000
            conn.readTimeout = 10000
            conn.setRequestProperty("User-Agent", "Mozilla/5.0 (Linux; Android 14) AppleWebKit/537.36 Chrome/126.0 Mobile Safari/537.36")
            val parser = Xml.newPullParser()
            parser.setInput(conn.inputStream, null)
            var inItem = false
            var title = ""
            var date = ""
            var duration = ""
            var url = ""
            var event = parser.eventType
            while (event != XmlPullParser.END_DOCUMENT && out.size < max) {
                if (event == XmlPullParser.START_TAG) {
                    val name = parser.name
                    if (name == "item") {
                        inItem = true
                        title = ""; date = ""; duration = ""; url = ""
                    } else if (inItem) {
                        when (name) {
                            "title" -> { val t = parser.nextText().trim(); if (title.isEmpty()) title = t }
                            "pubDate" -> date = shortDate(parser.nextText().trim())
                            "duration" -> duration = parser.nextText().trim()
                            "enclosure" -> url = parser.getAttributeValue(null, "url") ?: ""
                        }
                    }
                } else if (event == XmlPullParser.END_TAG && parser.name == "item") {
                    inItem = false
                    if (url.startsWith("http")) {
                        out.add(Episode(title, date, duration, url.replaceFirst("http://", "https://")))
                    }
                }
                event = parser.next()
            }
        } catch (e: Exception) {
            // 읽은 데까지만 돌려준다
        } finally {
            try {
                conn?.disconnect()
            } catch (e: Exception) {
            }
        }
        return out
    }

    /** "Sat, 05 Dec 2026 21:33:57 +0900" → "12/05" */
    private fun shortDate(s: String): String {
        val p = s.split(" ").filter { it.isNotEmpty() }
        if (p.size >= 3) {
            val m = MONTHS.indexOf(p[2]) + 1
            val d = p[1].toIntOrNull()
            if (m > 0 && d != null) return String.format(java.util.Locale.US, "%02d/%02d", m, d)
        }
        return ""
    }
}
