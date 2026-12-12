//! Lazy, in-memory postings for the English texts shipped with the reader.
use crate::functions::{SharedBible, read_corpus};
use crate::signals::{SearchVerses, VerseSearchHit, VerseSearchResults};
use haqor_core::bible::Bible;
use rinf::{DartSignal, RustSignal, debug_print};
use std::collections::{HashMap, HashSet};

fn normalize(word: &str) -> String {
    let lower = word.to_ascii_lowercase();
    match lower.as_str() {
        "thou" | "thee" | "ye" => "you",
        "thy" => "your",
        "thine" => "yours",
        "hath" | "hast" => "has",
        "doth" | "dost" => "does",
        "art" => "are",
        "shalt" => "shall",
        "wilt" => "will",
        "saith" => "says",
        "lord" | "yahweh" | "yhwh" => "lord",
        "charity" => "love",
        "whosoever" => "whoever",
        "unto" => "to",
        _ => return lower,
    }
    .to_owned()
}

fn words(text: &str) -> impl Iterator<Item = String> + '_ {
    text.split(|c: char| !c.is_ascii_alphabetic())
        .filter(|w| !w.is_empty())
        .map(normalize)
}

// ASCII tokens only. Allow one insertion, deletion, substitution or adjacent swap.
fn near(a: &str, b: &str) -> bool {
    if a.len().abs_diff(b.len()) > 1 || a.len().max(b.len()) < 5 {
        return false;
    }
    let (a, b) = if a.len() >= b.len() {
        (a.as_bytes(), b.as_bytes())
    } else {
        (b.as_bytes(), a.as_bytes())
    };
    let Some(i) = a.iter().zip(b).position(|(x, y)| x != y) else {
        return true;
    };
    if a.len() != b.len() {
        return a[i + 1..] == b[i..];
    }
    a[i + 1..] == b[i + 1..]
        || (i + 1 < a.len() && a[i] == b[i + 1] && a[i + 1] == b[i] && a[i + 2..] == b[i + 2..])
}

#[derive(Default)]
struct Index {
    rows: Vec<VerseSearchHit>,
    postings: HashMap<String, Vec<(u32, u16)>>,
}

impl Index {
    fn build(bible: &Bible) -> anyhow::Result<Self> {
        let mut index = Self::default();
        for book in 1..=66 {
            for chapter in 1..=bible.chapter_count(book)? {
                for greek in [false, true] {
                    if greek && book < 40 {
                        continue;
                    }
                    let verses = if greek {
                        bible.greek_chapter_translation(book, chapter)?
                    } else {
                        bible.chapter_translation(book, chapter)?
                    };
                    for (verse, spans) in verses {
                        let text: String = spans.into_iter().map(|s| s.text).collect();
                        for (pos, word) in words(&text).enumerate() {
                            index
                                .postings
                                .entry(word)
                                .or_default()
                                .push((index.rows.len() as u32, pos as u16));
                        }
                        index.rows.push(VerseSearchHit {
                            book,
                            chapter,
                            verse,
                            text,
                            greek,
                        });
                    }
                }
            }
        }
        anyhow::ensure!(!index.rows.is_empty(), "Missing translations");
        Ok(index)
    }

    fn search(&self, query: &str) -> Vec<VerseSearchHit> {
        let terms: Vec<_> = words(query).take(32).collect();
        let mut scores = vec![Score::default(); self.rows.len()];
        let mut total = 0.;
        for (i, term) in terms.iter().enumerate() {
            let frequency = self.postings.get(term).map_or(1, Vec::len);
            let weight = (self.rows.len() as f32 / frequency as f32)
                .ln()
                .clamp(1., 8.);
            total += weight;
            let stem = term.strip_suffix("eth").filter(|s| s.len() >= 3);
            for (word, locations) in &self.postings {
                let quality = if word == term {
                    1.
                } else if stem.is_some_and(|s| {
                    word == s
                        || word.strip_suffix('s') == Some(s)
                        || word.strip_suffix('e') == Some(s)
                }) || near(term, word)
                {
                    0.75
                } else {
                    continue;
                };
                for &(row, pos) in locations {
                    let score = &mut scores[row as usize];
                    if score.term != i + 1 {
                        score.previous = score.positions;
                        score.positions = 0;
                        score.term = i + 1;
                        score.best = 0.;
                        score.count += 1;
                    }
                    let bit = 1u128.checked_shl(pos.into()).unwrap_or(0);
                    let bonus = if score.previous & (bit >> 1) != 0 {
                        5.
                    } else if score.previous & ((bit >> 2) | (bit >> 3) | (bit >> 4)) != 0 {
                        3.
                    } else {
                        0.
                    };
                    score.positions |= bit;
                    let value = quality * (weight + bonus);
                    if value > score.best {
                        score.points += value - score.best;
                        score.best = value;
                    }
                }
            }
        }
        let mut ranked: Vec<_> = scores
            .into_iter()
            .zip(&self.rows)
            .filter(|(s, _)| s.count >= terms.len().clamp(1, 2) && s.points >= total * 0.4)
            .collect();
        ranked.sort_by(|(a, _), (b, _)| b.points.total_cmp(&a.points));
        let mut seen = HashSet::new();
        ranked
            .into_iter()
            .filter(|(_, r)| seen.insert((r.book, r.chapter, r.verse)))
            .take(50)
            .map(|(_, r)| VerseSearchHit {
                book: r.book,
                chapter: r.chapter,
                verse: r.verse,
                text: r.text.clone(),
                greek: r.greek,
            })
            .collect()
    }
}

#[derive(Default, Clone, Copy)]
struct Score {
    points: f32,
    count: usize,
    term: usize,
    best: f32,
    // Position masks reward nearby words in order, counting each query term once.
    previous: u128,
    positions: u128,
}

pub async fn search_verses(bible: SharedBible) {
    let receiver = SearchVerses::get_dart_signal_receiver();
    let mut index = None;
    while let Some(pack) = receiver.recv().await {
        let req = pack.message;
        let result = read_corpus(&bible, move |bible| -> anyhow::Result<_> {
            let index = match index {
                Some(index) => index,
                None => Index::build(bible)?,
            };
            let matches = index.search(&req.query);
            Ok((index, matches))
        })
        .await;
        index = None;
        let (matches, failed) = match result {
            Ok(Ok((built, hits))) => {
                index = Some(built);
                (hits, false)
            }
            Ok(Err(e)) => {
                debug_print!("Verse search failed: {e}");
                (vec![], true)
            }
            Err(e) => {
                debug_print!("Verse search stopped: {e}");
                (vec![], true)
            }
        };
        VerseSearchResults {
            request_id: req.request_id,
            matches,
            failed,
        }
        .send_signal_to_dart();
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn spelling_and_older_forms() {
        assert!(near("sheperd", "shepherd"));
        assert!(near("beleive", "believe"));
        assert!(!near("love", "live"));
        assert_eq!(normalize("THY"), "your");
        assert_eq!(normalize("whosoever"), "whoever");
    }

    #[test]
    fn bundled_verse_search() -> anyhow::Result<()> {
        let dir = std::path::Path::new(env!("CARGO_MANIFEST_DIR")).join("../../assets/db");
        if !dir.join("haqor.db").exists() {
            return Ok(());
        }
        let index = Index::build(&Bible::open(&dir)?)?;
        assert_eq!(
            index
                .rows
                .iter()
                .map(|r| r.book)
                .collect::<HashSet<_>>()
                .len(),
            66
        );
        assert!(index.search("...").is_empty());
        for (query, expected) in [
            ("sheperd green pastures", (27, 23, 2)),
            ("thy word lamp feet", (27, 119, 105)),
            ("god loved world whoever", (43, 3, 16)),
            ("new heaven new earth", (66, 21, 1)),
        ] {
            let hits = index.search(query);
            let r = &hits[0];
            assert_eq!((r.book, r.chapter, r.verse), expected);
            assert_eq!(
                hits.iter()
                    .map(|r| (r.book, r.chapter, r.verse))
                    .collect::<HashSet<_>>()
                    .len(),
                hits.len()
            );
        }
        Ok(())
    }
}
