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
                            end_verse: verse,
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

    fn search(&self, query: &str, max_verses: u8) -> Vec<VerseSearchHit> {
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
                        score.values.push((i, 0.));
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
                    let best = &mut score.values.last_mut().unwrap().1;
                    *best = best.max(value);
                }
            }
        }
        // Extend only across consecutive verses of the same translation.
        // Count each query term once, even if it appears in several verses.
        let mut ranked = Vec::new();
        for (start, first) in self.rows.iter().enumerate() {
            if scores[start].values.is_empty() {
                continue;
            }
            let mut best = [0f32; 32];
            let mut count = 0;
            let mut points = 0.;
            for (offset, row) in self.rows[start..]
                .iter()
                .take(max_verses.clamp(1, 5) as usize)
                .enumerate()
            {
                if (row.book, row.chapter, row.greek) != (first.book, first.chapter, first.greek)
                    || first.verse.checked_add(offset as u8) != Some(row.verse)
                {
                    break;
                }
                let before = count;
                for &(term, value) in &scores[start + offset].values {
                    if best[term] == 0. {
                        count += 1;
                    }
                    if value > best[term] {
                        points += value - best[term];
                        best[term] = value;
                    }
                }
                if count > before && count >= terms.len().clamp(1, 2) && points >= total * 0.4 {
                    // Prefer compact passages when coverage is comparable.
                    ranked.push((points / (1. + 0.08 * offset as f32), start, start + offset));
                }
            }
        }
        ranked.sort_by(|a, b| b.0.total_cmp(&a.0));
        let mut seen = HashSet::new();
        let mut hits = Vec::new();
        for (_, start, end) in ranked {
            let range = &self.rows[start..=end];
            let key = |r: &VerseSearchHit| (r.book, r.chapter, r.verse);
            if range.iter().any(|r| seen.contains(&key(r))) {
                continue;
            }
            seen.extend(range.iter().map(key));
            let r = &self.rows[start];
            hits.push(VerseSearchHit {
                book: r.book,
                chapter: r.chapter,
                verse: r.verse,
                end_verse: self.rows[end].verse,
                text: range
                    .iter()
                    .map(|r| r.text.trim())
                    .collect::<Vec<_>>()
                    .join(" "),
                greek: r.greek,
            });
            if hits.len() == 50 {
                break;
            }
        }
        hits
    }
}

#[derive(Default, Clone)]
struct Score {
    values: Vec<(usize, f32)>,
    term: usize,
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
            let matches = index.search(&req.query, req.max_verses);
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
        assert!(index.search("...", 1).is_empty());
        let hits = index.search("sheperd green pastures", 2);
        let r = &hits[0];
        assert_eq!((r.book, r.chapter, r.verse, r.end_verse), (27, 23, 1, 2));
        assert!(r.text.to_lowercase().contains("shepherd"));
        assert!(r.text.to_lowercase().contains("pastures"));
        for (query, expected) in [
            ("sheperd green pastures", (27, 23, 2)),
            ("thy word lamp feet", (27, 119, 105)),
            ("god loved world whoever", (43, 3, 16)),
            ("new heaven new earth", (66, 21, 1)),
        ] {
            let hits = index.search(query, 1);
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
