//! Handler for the words of a run of chapters, counted by root (see
//! `haqor_core::chapter_words`).

use rinf::{DartSignal, RustSignal, debug_print};

use crate::functions::{SharedBible, lock};
use crate::signals::{ChapterLemmaEntry, ChapterWordEntry, ChapterWords, GetChapterWords};

pub async fn get_chapter_words(bible: SharedBible) {
    let receiver = GetChapterWords::get_dart_signal_receiver();
    while let Some(signal_pack) = receiver.recv().await {
        let req = signal_pack.message;
        debug_print!("{:?}", req);
        let words = lock(&bible)
            .chapter_words(req.book, req.chapter..=req.last_chapter, req.greek)
            .unwrap_or_else(|e| {
                debug_print!("get_chapter_words error: {:?}", e);
                Vec::new()
            });
        ChapterWords {
            request_id: req.request_id,
            words: words
                .into_iter()
                .map(|w| ChapterWordEntry {
                    kind: w.kind.as_str().to_string(),
                    label: w.label,
                    root: w.root,
                    count: w.count,
                    lemmas: w
                        .lemmas
                        .into_iter()
                        .map(|l| ChapterLemmaEntry {
                            lemma: l.lemma,
                            gloss: l.gloss,
                            count: l.count,
                        })
                        .collect(),
                    chapter: w.chapter,
                    verse: w.verse,
                    position: w.position,
                    surface: w.surface,
                })
                .collect(),
        }
        .send_signal_to_dart();
    }
}
