//! Handlers for the chapter question review page (haqor-core
//! `chapter_quiz`, `data/GAMES.md`). A source checkout permits checked edits
//! and sign-off; a phone reads the bundled database and records approvals or
//! notes in synced progress, as the lexicon review does.

use std::collections::HashMap;
use std::path::PathBuf;
use std::time::{SystemTime, UNIX_EPOCH};

use haqor_core::bible::Bible;
use haqor_core::chapter_quiz::{self, ChapterQuestion};
use haqor_core::lexicon_review::LexiconReviewRecord;
use rinf::{DartSignal, RustSignal, debug_print};

use crate::functions::{SharedBible, lock};
use crate::haqor_lexicon::{chrono_day, verse};
use crate::signals::{
    ChapterQuestionSaveStatus, GetQuestionReview, HaqorLexiconVerse, QuestionReview,
    ReviewQuestionText, SaveChapterQuestion,
};

/// What the review records call a chapter question.
const KIND: &str = "question";

/// The games directory questions are reviewed in: `HAQOR_GAMES_DIR`, else
/// the sibling haqor-core checkout's. Never on the web.
fn review_dir() -> Option<PathBuf> {
    #[cfg(not(target_arch = "wasm32"))]
    {
        use crate::haqor_lexicon::sibling_data_dir;
        std::env::var_os("HAQOR_GAMES_DIR")
            .filter(|dir| !dir.is_empty())
            .map(PathBuf::from)
            .or_else(|| {
                std::env::current_dir()
                    .ok()
                    .and_then(|cwd| sibling_data_dir(&cwd, "games"))
                    .filter(|dir| dir.is_dir())
            })
            .or_else(|| {
                std::env::current_exe()
                    .ok()
                    .and_then(|exe| sibling_data_dir(&exe, "games"))
                    .filter(|dir| dir.is_dir())
            })
    }
    #[cfg(target_arch = "wasm32")]
    {
        None
    }
}

/// The text of the verses a question cites, each chapter's read once.
struct Verses<'a> {
    bible: &'a Bible,
    cache: HashMap<(u8, u8, u8), (String, String, String)>,
}

impl Verses<'_> {
    fn of(&mut self, refs: &[String]) -> Vec<HaqorLexiconVerse> {
        let mut out = Vec::new();
        for reference in refs {
            let Some((book, chapter, first, last)) = chapter_quiz::parse_span(reference) else {
                continue;
            };
            for v in first..=last {
                let (original, english, peshitta) = self
                    .cache
                    .entry((book, chapter, v))
                    .or_insert_with(|| verse(self.bible, book, chapter, v))
                    .clone();
                let name = reference.split('.').next().unwrap_or_default();
                out.push(HaqorLexiconVerse {
                    reference: format!("{name}.{chapter}.{v}"),
                    book,
                    chapter,
                    verse: v,
                    original,
                    english,
                    peshitta,
                });
            }
        }
        out
    }
}

fn question_text(
    verses: &mut Verses,
    book_name: String,
    book: u8,
    chapter: u8,
    question: &ChapterQuestion,
) -> ReviewQuestionText {
    ReviewQuestionText {
        book_name,
        book,
        chapter,
        json: question.source(),
        verses: verses.of(&question.refs),
        source_hash: String::new(),
        approved_on: String::new(),
        notes: Vec::new(),
    }
}

/// From the checkout: editable.
fn from_dir(bible: &Bible, dir: &std::path::Path) -> anyhow::Result<Vec<ReviewQuestionText>> {
    let mut verses = Verses {
        bible,
        cache: HashMap::new(),
    };
    let mut out = Vec::new();
    for (_, file) in chapter_quiz::read_chapters(dir)? {
        let Some((book, _, _)) =
            haqor_core::haqor_lexicon::parse_reference(&format!("{}.1.1", file.book))
        else {
            continue;
        };
        for q in &file.questions {
            out.push(question_text(
                &mut verses,
                file.book.clone(),
                book,
                file.chapter,
                q,
            ));
        }
    }
    Ok(out)
}

/// From the bundled database, with this phone's approvals and notes.
fn from_bundle(bible: &Bible) -> anyhow::Result<Vec<ReviewQuestionText>> {
    let records: Vec<LexiconReviewRecord> = bible
        .lexicon_reviews()?
        .into_iter()
        .filter(|r| r.entry_kind == KIND)
        .collect();
    let mut verses = Verses {
        bible,
        cache: HashMap::new(),
    };
    let mut out = Vec::new();
    for source in bible.chapter_question_sources(None)? {
        let Ok(question) = serde_json::from_str::<ChapterQuestion>(&source.json) else {
            continue;
        };
        let hash = question.source_hash();
        let mut text = question_text(
            &mut verses,
            source.book_name,
            source.book,
            source.chapter,
            &question,
        );
        text.approved_on = records
            .iter()
            .find(|r| r.approved && r.entry_id == source.key && r.source_hash == hash)
            .map(|r| chrono_day(r.updated_epoch))
            .unwrap_or_default();
        text.notes = records
            .iter()
            .filter(|r| !r.approved && r.entry_id == source.key)
            .map(|r| {
                if r.source_hash == hash {
                    r.note.clone()
                } else {
                    format!("(on an earlier version) {}", r.note)
                }
            })
            .collect();
        text.source_hash = hash;
        out.push(text);
    }
    Ok(out)
}

pub async fn get_question_review(bible: SharedBible) {
    let receiver = GetQuestionReview::get_dart_signal_receiver();
    while let Some(signal_pack) = receiver.recv().await {
        let request_id = signal_pack.message.request_id;
        let dir = review_dir();
        let read = {
            let bible = lock(&bible);
            match &dir {
                Some(dir) => from_dir(&bible, dir),
                None => from_bundle(&bible),
            }
        };
        let (questions, error) = match read {
            Ok(questions) => (questions, String::new()),
            Err(error) => {
                debug_print!("get_question_review error: {error:?}");
                (Vec::new(), format!("{error:#}"))
            }
        };
        QuestionReview {
            request_id,
            editable: dir.is_some(),
            dir: dir
                .map(|path| path.display().to_string())
                .unwrap_or_else(|| "bundled database".into()),
            error,
            questions,
        }
        .send_signal_to_dart();
    }
}

/// A phone's approval of, or note on, the bundled question `key` as it was
/// shown (`source_hash`).
fn save_phone_review(
    bible: &Bible,
    key: &str,
    source_hash: &str,
    note: &str,
    approved: bool,
) -> anyhow::Result<String> {
    let source = bible
        .chapter_question_sources(Some(key))?
        .into_iter()
        .next()
        .ok_or_else(|| anyhow::anyhow!("{key} is not in the bundled questions"))?;
    let question: ChapterQuestion = serde_json::from_str(&source.json)?;
    anyhow::ensure!(
        question.source_hash() == source_hash,
        "This question changed since it was opened; reload before reviewing"
    );
    anyhow::ensure!(
        approved || !note.trim().is_empty(),
        "A review note needs some text"
    );
    let now = SystemTime::now().duration_since(UNIX_EPOCH)?;
    let existing = bible.lexicon_reviews()?;
    let this_version = |r: &&LexiconReviewRecord| {
        r.entry_kind == KIND && r.entry_id == key && r.source_hash == source_hash
    };
    if approved {
        anyhow::ensure!(
            !existing.iter().filter(this_version).any(|r| !r.approved),
            "This version has open review notes; resolve them before approving"
        );
    } else if let Some(mut approval) = existing
        .into_iter()
        .find(|r| r.approved && this_version(&r))
    {
        // A note withdraws this phone's approval of the same version.
        approval.deleted = true;
        approval.updated_epoch = (now.as_secs() as i64).max(approval.updated_epoch + 1);
        bible.save_lexicon_review(&approval)?;
    }
    let record = LexiconReviewRecord {
        id: if approved {
            format!("approval:{KIND}:{key}")
        } else {
            format!("note:{KIND}:{key}:{}", now.as_nanos())
        },
        entry_id: key.to_string(),
        entry_kind: KIND.to_string(),
        source_hash: source_hash.to_string(),
        target_kind: "entry".into(),
        target_key: String::new(),
        note: if approved {
            String::new()
        } else {
            note.trim().to_string()
        },
        approved,
        created_epoch: now.as_secs() as i64,
        updated_epoch: now.as_secs() as i64,
        handled: false,
        deleted: false,
    };
    bible.save_lexicon_review(&record)?;
    Ok(if approved {
        "Approval saved; it will sync with your progress".into()
    } else {
        "Review note saved; it will sync with your progress".into()
    })
}

pub async fn save_chapter_question(bible: SharedBible) {
    let receiver = SaveChapterQuestion::get_dart_signal_receiver();
    while let Some(signal_pack) = receiver.recv().await {
        let save = signal_pack.message;
        let result = {
            let bible = lock(&bible);
            match save.action.as_str() {
                "approve" | "note" => save_phone_review(
                    &bible,
                    &save.key,
                    &save.source_hash,
                    &save.note,
                    save.action == "approve",
                ),
                "save" => match review_dir() {
                    None => Err(anyhow::anyhow!(
                        "No sibling haqor-core/data/games found; set HAQOR_GAMES_DIR"
                    )),
                    Some(dir) => bible
                        .text_verses()
                        .map_err(anyhow::Error::from)
                        .and_then(|verses| {
                            chapter_quiz::save_question(
                                &dir,
                                &save.book_name,
                                save.chapter,
                                &save.json,
                                &verses,
                            )
                        })
                        .map(|s| {
                            format!(
                                "Saved. The chapter questions check clean: {} questions in {} \
                                 chapters, {} signed off.",
                                s.questions, s.chapters, s.signed_off
                            )
                        }),
                },
                other => Err(anyhow::anyhow!("unknown action {other:?}")),
            }
        };
        let (success, message) = match result {
            Ok(message) => (true, message),
            Err(error) => (false, format!("{error:#}")),
        };
        ChapterQuestionSaveStatus {
            request_id: save.request_id,
            success,
            message,
        }
        .send_signal_to_dart();
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    /// The bundled questions read back with their verses, and a phone's
    /// approval is bound to the version shown: refused for another, refused
    /// while a note is open on it, then shown as approved.
    #[test]
    fn phone_review_of_bundled_questions() -> anyhow::Result<()> {
        let data =
            std::path::Path::new(env!("CARGO_MANIFEST_DIR")).join("../../../haqor-core/data");
        if !data.join("haqor.db").exists() {
            eprintln!("skipping: no haqor-core/data/haqor.db beside this checkout");
            return Ok(());
        }
        let bible = Bible::open(&data)?;
        bible.attach_progress_in_memory()?;
        let questions = from_bundle(&bible)?;
        let Some(first) = questions.first() else {
            eprintln!("skipping: haqor.db has no chapter questions");
            return Ok(());
        };
        assert!(!first.verses.is_empty() && !first.verses[0].english.is_empty());
        assert_eq!(first.source_hash.len(), 64);
        let key: String = serde_json::from_str::<ChapterQuestion>(&first.json)?.id;
        assert!(save_phone_review(&bible, &key, &"0".repeat(64), "", true).is_err());
        save_phone_review(&bible, &key, &first.source_hash, "Check verse 2", false)?;
        assert!(save_phone_review(&bible, &key, &first.source_hash, "", true).is_err());
        let noted = &from_bundle(&bible)?[0];
        assert_eq!(noted.notes, vec!["Check verse 2".to_string()]);
        assert!(noted.approved_on.is_empty());
        let second = &questions[1];
        let key: String = serde_json::from_str::<ChapterQuestion>(&second.json)?.id;
        save_phone_review(&bible, &key, &second.source_hash, "", true)?;
        assert!(!from_bundle(&bible)?[1].approved_on.is_empty());
        Ok(())
    }
}
