package com.linglearn.app.overlay;

import static org.junit.Assert.assertEquals;
import static org.junit.Assert.assertFalse;
import static org.junit.Assert.assertNull;
import static org.junit.Assert.assertTrue;

import java.util.Arrays;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.concurrent.atomic.AtomicInteger;

import org.junit.Test;

/** تست JVM برای ترجمه‌ی چندزبانه با «یک» درخواستِ AI (شرط ۴). بدونِ اندروید: Store و Ai ساختگی‌اند. */
public class LiveTranslatorMultiTest {

    private static final String TEXT = "Where is the train station near here";
    private static final List<String> LANGS = Arrays.asList("fa", "ar", "ru");
    private static final String FA = "ایستگاه قطار نزدیک اینجا کجاست";
    private static final String AR = "أين محطة القطار القريبة من هنا";
    private static final String RU = "Где находится ближайший вокзал";

    /** Aiِ ساختگی: تعدادِ فراخوانی‌ها را می‌شمارد. */
    private static final class FakeAi implements LiveTranslator.Ai {
        final AtomicInteger multi = new AtomicInteger(), single = new AtomicInteger();
        final String multiReply;
        FakeAi(String multiReply) { this.multiReply = multiReply; }

        @Override public String translate(String text, String tgt) {
            single.incrementAndGet();
            switch (tgt) { case "fa": return FA; case "ar": return AR; default: return RU; }
        }
        @Override public String verify(String text, String tgt, String draft) { return "OK"; }
        @Override public String translateMulti(String text, List<String> langs) {
            multi.incrementAndGet();
            return multiReply;
        }
    }

    private static final class FakeStore implements LiveTranslator.Store {
        final Map<String, String> cache = new HashMap<>();
        final AtomicInteger sharedGets = new AtomicInteger();
        private static String k(String s, String t, String x) { return s + ">" + t + "|" + x; }
        @Override public String cacheGet(String s, String t, String x) { return cache.get(k(s, t, x)); }
        @Override public void cachePut(String s, String t, String x, String r) { cache.put(k(s, t, x), r); }
        @Override public void cacheRemove(String s, String t, String x) { cache.remove(k(s, t, x)); }
        @Override public String sharedGet(String x, String s, String t) { sharedGets.incrementAndGet(); return null; }
        @Override public void sharedPut(String x, String s, String t, String r) { }
    }

    private static String json() {
        return "{\"fa\":\"" + FA + "\",\"ar\":\"" + AR + "\",\"ru\":\"" + RU + "\"}";
    }

    @Test public void threeLanguages_oneAiCall() {
        FakeAi ai = new FakeAi("```json\n" + json() + "\n```");
        FakeStore st = new FakeStore();
        LiveTranslator.Multi m = LiveTranslator.translateAiMulti(st, TEXT, "en", LANGS, ai);
        assertEquals(1, ai.multi.get());
        assertEquals(0, ai.single.get());
        assertEquals(FA, m.out.get("fa"));
        assertEquals(AR, m.out.get("ar"));
        assertEquals(RU, m.out.get("ru"));
        assertEquals(FA, st.cache.get("en>fa|" + TEXT));            // نتیجه‌ی معتبر کش می‌شود
    }

    @Test public void brokenJson_oneMultiThenThreeSingles() {
        FakeAi ai = new FakeAi("{ this is not json");
        LiveTranslator.Multi m = LiveTranslator.translateAiMulti(new FakeStore(), TEXT, "en", LANGS, ai);
        assertEquals(1, ai.multi.get());
        assertEquals(3, ai.single.get());
        assertEquals(3, m.out.size());
    }

    @Test public void partialJson_onlyMissingLanguageFallsBack() {
        FakeAi ai = new FakeAi("{\"fa\":\"" + FA + "\",\"ar\":\"\",\"ru\":\"" + RU + "\"}");   // ar خالی = نامعتبر
        LiveTranslator.Multi m = LiveTranslator.translateAiMulti(new FakeStore(), TEXT, "en", LANGS, ai);
        assertEquals(1, ai.multi.get());
        assertEquals(1, ai.single.get());
        assertEquals(AR, m.out.get("ar"));
    }

    @Test public void allCached_zeroCalls() {
        FakeAi ai = new FakeAi(json());
        FakeStore st = new FakeStore();
        st.cachePut("en", "fa", TEXT, FA);
        st.cachePut("en", "ar", TEXT, AR);
        st.cachePut("en", "ru", TEXT, RU);
        LiveTranslator.Multi m = LiveTranslator.translateAiMulti(st, TEXT, "en", LANGS, ai);
        assertEquals(0, ai.multi.get());
        assertEquals(0, ai.single.get());
        assertEquals(0, st.sharedGets.get());
        assertEquals(3, m.out.size());
    }

    @Test public void oneLanguageLeft_usesSinglePath() {
        FakeAi ai = new FakeAi(json());
        FakeStore st = new FakeStore();
        st.cachePut("en", "fa", TEXT, FA);
        st.cachePut("en", "ar", TEXT, AR);
        LiveTranslator.Multi m = LiveTranslator.translateAiMulti(st, TEXT, "en", LANGS, ai);
        assertEquals(0, ai.multi.get());
        assertEquals(1, ai.single.get());
        assertEquals(RU, m.out.get("ru"));
    }

    @Test public void parseMulti_rejectsBadValues() {
        // ru: ترجمه نشده (همان متنِ مبدأ)؛ fa: نشتِ «فکر کردن»؛ ar سالم
        String raw = "{\"fa\":\"Let me think about the user wants me to translate\",\"ar\":\"" + AR + "\",\"ru\":\"" + TEXT + "\"}";
        Map<String, String> r = LiveTranslator.parseMulti(raw, LANGS, TEXT, "en");
        assertEquals(1, r.size());
        assertEquals(AR, r.get("ar"));
        assertFalse(r.containsKey("fa"));
        assertNull(r.get("ru"));
        assertTrue(LiveTranslator.parseMulti(null, LANGS, TEXT, "en").isEmpty());
        assertTrue(LiveTranslator.parseMulti("no json here", LANGS, TEXT, "en").isEmpty());
    }
}
