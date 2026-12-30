//! Writes the word counts the word cloud page (web/wordcloud) draws from: one
//! JSON file for each book and text, as `haqor_core::chapter_words` counts them.
//!
//! Usage: word_counts <directory holding haqor.db> <output directory>
//!
//! `<book>.json` is the Hebrew or, in the New Testament, the Peshitta, and
//! `<book>g.json` the Greek. Each holds
//!
//! - `words`: `[kind, label]`, kind being `root`, `name` or `small`;
//! - `lemmas`: `[word, lemma, gloss]`, word being an index into `words`;
//! - `chapters`: for each chapter, `[lemma, count, lemma, count, …]`.

use std::collections::HashMap;
use std::path::Path;

use anyhow::{Context, Result, ensure};
use haqor_core::bible::Bible;
use haqor_core::chapter_words::ChapterLemma;
use serde_json::{Value, json};

const BOOKS: u8 = 66;
const FIRST_NT_BOOK: u8 = 40;

fn main() -> Result<()> {
    let mut args = std::env::args().skip(1);
    let data = args.next().context("no database directory given")?;
    let out = args.next().context("no output directory given")?;
    let out = Path::new(&out);
    let bible = Bible::open(&data).with_context(|| format!("opening haqor.db in {data}"))?;
    std::fs::create_dir_all(out)?;
    for book in 1..=BOOKS {
        write_book(&bible, book, false, &out.join(format!("{book}.json")))?;
        if book >= FIRST_NT_BOOK {
            write_book(&bible, book, true, &out.join(format!("{book}g.json")))?;
        }
    }
    Ok(())
}

fn write_book(bible: &Bible, book: u8, greek: bool, path: &Path) -> Result<()> {
    let counts = book_counts(bible, book, greek)?;
    std::fs::write(path, counts.to_string()).with_context(|| format!("writing {path:?}"))
}

fn book_counts(bible: &Bible, book: u8, greek: bool) -> Result<Value> {
    let last = bible.chapter_count(book)?;
    // The core gives a Greek word's gloss as the first of the chapters asked
    // for has it, so a chapter's may not be the book's.
    let key = |lemma: &ChapterLemma| {
        let gloss = if greek { "" } else { &lemma.gloss };
        (lemma.lemma.clone(), gloss.to_string())
    };
    // The words are the whole book's, as the core tells them apart. Roots,
    // names and small words can all be spelled alike (אֵת, the object marker
    // and "with"), so a chapter's word is the book's of the same kind that has
    // all its dictionary words, and of several the one filed under its root.
    // A few Peshitta words have no dictionary word, only a root, which need not
    // be the one the book files them under: those stand by themselves.
    let mut whole = bible.chapter_words(book, 1..=last, greek)?;
    let mut lemmas = Vec::new();
    let mut lemma_at = Vec::new();
    let mut words_with: HashMap<_, Vec<usize>> = HashMap::new();
    for (w, word) in whole.iter().enumerate() {
        let mut at = HashMap::new();
        for lemma in &word.lemmas {
            at.entry(key(lemma)).or_insert(lemmas.len());
            words_with
                .entry((word.kind, key(lemma)))
                .or_default()
                .push(w);
            lemmas.push(json!([w, lemma.lemma, lemma.gloss]));
        }
        lemma_at.push(at);
    }
    let mut chapters = Vec::new();
    for chapter in 1..=last {
        let mut counts = Vec::new();
        for word in bible.chapter_words(book, chapter..=chapter, greek)? {
            let keys: Vec<_> = word.lemmas.iter().map(key).collect();
            let named = word.lemmas.iter().any(|l| !l.lemma.is_empty());
            let found = words_with
                .get(&(word.kind, keys[0].clone()))
                .into_iter()
                .flatten()
                .copied()
                .filter(|w| keys.iter().all(|k| lemma_at[*w].contains_key(k)))
                .max_by_key(|w| (whole[*w].root == word.root, std::cmp::Reverse(*w)))
                .filter(|w| named || whole[*w].root == word.root);
            let w = match found {
                Some(w) => w,
                None => {
                    ensure!(!named, "{word:?} is not among book {book}'s words");
                    let w = whole.len();
                    lemma_at.push(HashMap::from([(keys[0].clone(), lemmas.len())]));
                    words_with
                        .entry((word.kind, keys[0].clone()))
                        .or_default()
                        .push(w);
                    lemmas.push(json!([w, "", ""]));
                    whole.push(word.clone());
                    w
                }
            };
            for (key, lemma) in keys.iter().zip(&word.lemmas) {
                counts.push(json!(lemma_at[w][key]));
                counts.push(json!(lemma.count));
            }
        }
        // An empty cloud would look like a fault of the page's.
        ensure!(
            !counts.is_empty(),
            "no words counted in book {book} chapter {chapter} (greek: {greek})"
        );
        chapters.push(counts);
    }
    let words: Vec<_> = whole
        .iter()
        .map(|w| json!([w.kind.as_str(), w.label]))
        .collect();
    Ok(json!({"words": words, "lemmas": lemmas, "chapters": chapters}))
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::collections::BTreeMap;

    /// The page adds chapters up itself: a whole book must come to what the
    /// core makes of it at once. Words nothing on the page tells apart (the
    /// Hebrew and the Aramaic מָה) are taken together.
    #[test]
    fn chapters_add_up_to_the_book() {
        let data = Path::new(env!("CARGO_MANIFEST_DIR")).join("../../assets/db");
        if !data.join("haqor.db").exists() {
            eprintln!("skipping: haqor.db not found");
            return;
        }
        let bible = Bible::open(&data).unwrap();
        let texts = (1..=BOOKS)
            .map(|book| (book, false))
            .chain((FIRST_NT_BOOK..=BOOKS).map(|book| (book, true)));
        for (book, greek) in texts {
            let last = bible.chapter_count(book).unwrap();
            let mut expected = BTreeMap::new();
            for word in bible.chapter_words(book, 1..=last, greek).unwrap() {
                let lemma = &word.lemmas[0];
                let seen = json!([word.kind.as_str(), word.label, lemma.lemma, lemma.gloss]);
                *expected.entry(seen.to_string()).or_insert(0) += u64::from(word.count);
            }
            let counts = book_counts(&bible, book, greek).unwrap();
            let mut seen = HashMap::new();
            for lemma in counts["lemmas"].as_array().unwrap() {
                let w = lemma[0].as_u64().unwrap();
                let word = &counts["words"][w as usize];
                seen.entry(w)
                    .or_insert_with(|| json!([word[0], word[1], lemma[1], lemma[2]]).to_string());
            }
            let mut added = BTreeMap::new();
            for chapter in counts["chapters"].as_array().unwrap() {
                for pair in chapter.as_array().unwrap().chunks(2) {
                    let lemma = &counts["lemmas"][pair[0].as_u64().unwrap() as usize];
                    let word = seen[&lemma[0].as_u64().unwrap()].clone();
                    *added.entry(word).or_insert(0) += pair[1].as_u64().unwrap();
                }
            }
            let total = |counts: &BTreeMap<_, u64>| counts.values().sum::<u64>();
            let text = format!("book {book}, greek: {greek}");
            assert_eq!(total(&added), total(&expected), "{text}");
            // The words that stand by themselves are taken from their root.
            let mut apart = 0;
            for (word, n) in &expected {
                let got = added.get(word).copied().unwrap_or(0);
                assert!(got <= *n, "{text}: {word} is {got}, not {n}");
                apart += n - got;
            }
            assert!(apart <= 5, "{text}: {apart} words stand apart");
        }
    }
}
