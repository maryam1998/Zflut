// لغات رایگانِ داخل اپ، مستقیم از همان فایل‌های assets (بدون کپی داده؛ wrangler موقع deploy باندل می‌کند).
import words from "../assets/data/words.json";
import daily from "../assets/data/daily_words.json";
import slang from "../assets/data/slang_words.json";
import vocab from "../assets/data/vocab_in_use_words.json";

export const FREE_WORDS = JSON.stringify(
  Object.entries({ words, daily_words: daily, slang_words: slang, vocab_in_use_words: vocab })
    .flatMap(([list, a]) => a.map((w) => ({ ...w, list }))),
);
