use crate::signals::HaqorLexiconEntryText;
use crate::signals::{
    BdbSummary, BuildInfo, CalibrationProbe, ChapterText, ChapterTranslation, CrossReferenceEntry,
    CrossReferences, DictionaryEntry, FinishCalibration, GetBuildInfo, GetCalibrationProbe,
    GetChapter, GetChapterTranslation, GetCrossReferences, GetDictionaryEntry, GetNextStudyItem,
    GetOnboardingStatus, GetQuotations, GetSeenConcepts, GetStudyState, GetSyntaxTrees,
    GetThematicOverview, GetThematicReferences, GetTutorGlossOverrideStats, GetTutorSettings,
    GetTutorStats, GetVerseText, GetVerseTexts, GetWordInfo, GetWordOccurrences, GlyphCard,
    GrammarCard, IssueReportStatus, KetivEntry, LexemeSummary, LexiconEntryOverrideStatus,
    Occurrence, OccurrenceParse, OnboardingStatus, OptimizeTutorGlossOverrides, ProgressSyncStatus,
    QuotationEntry, Quotations, RequestFailed, ResetTutor, RootChoice, SaveIssueReport,
    SaveLexiconEntryOverride, SaveStudyState, SaveTutorGloss, SeenConcept, SeenConcepts,
    SetAlphabetKnown, SetTutorSettings, StudyItem, StudyState, SubmitMisreads, SubmitReview,
    SuffixCard, SyncProgress, SyntaxNodeEntry, SyntaxTrees, ThematicOverview,
    ThematicReferenceEntry, ThematicReferences, ThematicTarget, ThematicVerseEntry,
    TranslationSpanEntry, TranslationWordEntry, TutorGlossOverrideStats, TutorProgress,
    TutorSettings, TutorStats, VerseCard, VerseEntry, VerseRef, VerseSyntaxEntry, VerseText,
    VerseTextEntry, VerseTexts, VerseTranslationEntry, WordCard, WordInfo, WordOccurrence,
    WordOccurrences,
};
use crate::signals::{
    BibleEventEntry, BibleEvents, ChapterPeople, ChapterPersonEntry, ChapterPlaceEntry,
    ChapterPlaces, ChapterRelationEntry, ChapterVerseEntry, Encyclopedia, EncyclopediaEntry,
    GetBibleEvents, GetChapterPeople, GetChapterPlaces, GetEncyclopedia, GetJourneys,
    GetLineOfChrist, GetNameEntity, GetPeople, GetPlaces, JourneyEntry, JourneyStopEntry, Journeys,
    LineKinEntry, LineOfChrist, LinePersonEntry, NameEntityInfo, NameFormEntry, NameLinkEntry,
    NameOtherEntry, NameSummaryEntry, NameVerse, People, PersonListEntry, PlaceImageEntry,
    PlaceListEntry, PlaceLocationEntry, PlaceRegionEntry, Places, WordSenseEntry,
};
#[cfg(target_arch = "wasm32")]
use crate::signals::{FlushProgress, ProgressSnapshot};
use crate::signals::{
    GetGreekWord, GreekEquivalentEntry, GreekLexemeEntry, GreekOccurrenceEntry, GreekParseEntry,
    GreekWordInfo, SyriacEquivalentEntry,
};
use crate::sync_client;

use std::collections::HashSet;
use std::fs;
use std::path::{Path, PathBuf};
use std::sync::OnceLock;
#[cfg(any(target_arch = "wasm32", test))]
use std::sync::atomic::{AtomicBool, Ordering};
use std::sync::{Arc, Mutex, MutexGuard, PoisonError};
#[cfg(test)]
use std::time::Duration;
#[cfg(not(target_arch = "wasm32"))]
use std::time::{SystemTime, UNIX_EPOCH};

use haqor_core::bible::{
    BdbEntry, Bible, LexiconEntry, QuotationFilter, QuotationScope, RootRef, SedraLexemeSummary,
    ThematicFilter, inflected_gloss,
};
use haqor_core::tutor::{self, Grade, Track};
use rinf::{DartSignal, RustSignal, debug_print};
use std::fmt::Display;

/// One database connection is shared by all query handlers. The corpus is
/// read-only but the attached progress database is written by the tutor,
/// memorise and sync handlers, so a panic mid-write could in principle leave a
/// half-applied change. A transaction rolls back as the panic unwinds, so
/// the connection is still sound and keeps being used after a handler panic
/// (which [`crate::supervise`] recovers from).
pub type SharedBible = Arc<Mutex<Bible>>;

/// A second connection to the corpus alone, opened by [`crate::open_bible`] on
/// native. The corpus is immutable, so this is a cheap extra handle that shares
/// no lock with the main one, and heavy read-only queries run on it off the
/// runtime thread ([`read_corpus`]) instead of holding the main connection
/// against the reader and the tutor. It has no progress database attached, so
/// it is only for queries that do not depend on learner data.
static CORPUS_READER: OnceLock<SharedBible> = OnceLock::new();

/// Keep the corpus-only connection [`read_corpus`] runs heavy queries on.
pub(crate) fn set_corpus_reader(reader: Bible) {
    let _ = CORPUS_READER.set(Arc::new(Mutex::new(reader)));
}

/// Run a heavy, read-only corpus query without stalling the other handlers.
/// On native it goes to a blocking thread and the corpus-only connection, so
/// the runtime thread and the main connection stay free meanwhile. The browser
/// has no threads to hand it to and only the one connection, so the query runs
/// where it is, as it always did. An `Err` is a query that panicked.
pub(crate) async fn read_corpus<T: Send + 'static>(
    bible: &SharedBible,
    query: impl FnOnce(&Bible) -> T + Send + 'static,
) -> Result<T, String> {
    #[cfg(not(target_arch = "wasm32"))]
    if let Some(reader) = CORPUS_READER.get() {
        return run_blocking(reader.clone(), query).await;
    }
    Ok(query(&lock(bible)))
}

/// Run `query` on a blocking thread against what `handle` guards. A panic in it
/// is returned as an error and leaves the handle usable for the next query.
#[cfg(not(target_arch = "wasm32"))]
async fn run_blocking<H: Send + 'static, T: Send + 'static>(
    handle: Arc<Mutex<H>>,
    query: impl FnOnce(&H) -> T + Send + 'static,
) -> Result<T, String> {
    tokio::task::spawn_blocking(move || {
        query(&handle.lock().unwrap_or_else(PoisonError::into_inner))
    })
    .await
    .map_err(|e| format!("corpus query stopped unexpectedly: {e}"))
}

pub(crate) fn lock(bible: &SharedBible) -> MutexGuard<'_, Bible> {
    bible.lock().unwrap_or_else(PoisonError::into_inner)
}

/// Answer a request that failed with [`RequestFailed`], so the page waiting on
/// its reply can show the error and offer a retry. `key` is empty unless the
/// page can have several instances of `request` in flight.
pub(crate) fn send_failure(request: &str, key: impl Into<String>, error: impl Display) {
    debug_print!("{request} error: {error}");
    RequestFailed {
        request: request.to_string(),
        key: key.into(),
        message: error.to_string(),
    }
    .send_signal_to_dart();
}
/// Every lexicon's entries for a root family, as the Lexicon tab's lexemes:
/// the BDB entries and SEDRA lexemes given.
fn lexicon_rows(
    bible: &Bible,
    bdb: Vec<BdbEntry>,
    sedra: Vec<SedraLexemeSummary>,
) -> Vec<LexemeSummary> {
    bible
        .root_lexemes(bdb, sedra)
        .into_iter()
        .map(|l| LexemeSummary {
            headword: l.headword,
            pos_category: l.pos_category.to_string(),
            is_current: l.is_current,
            entries: l.entries.into_iter().map(lexicon_summary).collect(),
        })
        .collect()
}

/// Use the Haqor article when available. A spelling key absent from its
/// BDB list is not evidence of a missing word. Names, generated keys and
/// alternate spellings can all refer to words already in the dictionary.
fn word_lexicon(
    bible: &Bible,
    root: &str,
    word: &str,
    prefix: &str,
    sedra_root: Option<i64>,
    tree: Vec<BdbEntry>,
    sedra: Vec<SedraLexemeSummary>,
    context: Option<(u8, u8, u8, u32)>,
) -> (
    Vec<LexemeSummary>,
    Option<HaqorLexiconEntryText>,
    Option<u32>,
) {
    match crate::haqor_lexicon::word_entry_at(bible, root, word, prefix, sedra_root, context) {
        Some((entry, lexeme)) => (Vec::new(), Some(entry), lexeme),
        None => (lexicon_rows(bible, tree, sedra), None, None),
    }
}

fn lexicon_summary(e: LexiconEntry) -> BdbSummary {
    BdbSummary {
        pos_category: e.pos_category.to_string(),
        source: e.source.as_str().to_string(),
        headword: e.headword,
        gloss: e.gloss,
        content_json: e.content_json,
    }
}

/// Answer the previews of Abbott-Smith and Thayer links: one entry by its key,
/// its headword.
pub async fn get_dictionary_entry(bible: SharedBible) {
    let receiver = GetDictionaryEntry::get_dart_signal_receiver();
    while let Some(signal_pack) = receiver.recv().await {
        let req = signal_pack.message;
        let entry = lock(&bible)
            .greek_lexicon_entry(&req.source, &req.key)
            .unwrap_or_else(|e| {
                debug_print!(
                    "greek_lexicon_entry({:?}, {:?}) error: {e:?}",
                    req.source,
                    req.key
                );
                None
            });
        DictionaryEntry {
            request_id: req.request_id,
            found: entry.is_some(),
            entry: entry.map(greek_lexicon_summary),
        }
        .send_signal_to_dart();
    }
}

/// Browser SQLite lives in the WASM heap. Serialising all of it is the cost of
/// one save, so a learner write only marks the progress as changed, and
/// [`flush_progress`] sends Dart a snapshot of it when Dart asks (a timer there
/// and the page being hidden), so the host can persist it between PWA launches.
#[cfg(any(target_arch = "wasm32", test))]
static PROGRESS_DIRTY: AtomicBool = AtomicBool::new(false);

#[cfg(target_arch = "wasm32")]
pub(crate) fn persist_browser_progress(_: &Bible) {
    PROGRESS_DIRTY.store(true, Ordering::Release);
}

#[cfg(not(target_arch = "wasm32"))]
pub(crate) fn persist_browser_progress(_: &Bible) {}

/// Whether progress changed since the last call, clearing the mark.
#[cfg(any(target_arch = "wasm32", test))]
fn take_progress_dirty() -> bool {
    PROGRESS_DIRTY.swap(false, Ordering::AcqRel)
}

/// Send Dart a snapshot of the browser progress if it changed since the last.
#[cfg(target_arch = "wasm32")]
fn flush_browser_progress(bible: &SharedBible) {
    use rinf::RustSignalBinary;

    if !take_progress_dirty() {
        return;
    }
    // The snapshot is taken under the lock and sent after it is let go.
    let snapshot = lock(bible).progress_snapshot_bytes();
    match snapshot {
        Ok(snapshot) => ProgressSnapshot {}.send_signal_to_dart(snapshot),
        Err(error) => {
            // Stay marked, so the next request tries again.
            PROGRESS_DIRTY.store(true, Ordering::Release);
            debug_print!("could not snapshot browser progress: {error}");
        }
    }
}

/// Send Dart any changed browser progress when it asks: on a short timer of its
/// own while the page is open, and as the page is hidden.
#[cfg(target_arch = "wasm32")]
pub async fn flush_progress(bible: SharedBible) {
    let receiver = FlushProgress::get_dart_signal_receiver();
    while receiver.recv().await.is_some() {
        flush_browser_progress(&bible);
    }
}

/// What a sync brought back: the address that answered and the records Dart
/// keeps. `note` says what this server is too old to keep.
struct Synced {
    server_url: String,
    presiding_json: String,
    diary_json: String,
    programmes_json: String,
    note: String,
}

/// Merge this device's progress with the server.
fn sync_progress_blocking(
    bible: &SharedBible,
    data_dir: &Path,
    request: &SyncProgress,
) -> Result<Synced, String> {
    use crate::presiding::{DIARY, PRESIDING, prepare, received};
    if request.token.trim().is_empty() {
        return Err("Enter the sync token, or join with a link from the server.".to_string());
    }
    let pin = Some(request.cert_pin.as_str()).filter(|pin| !pin.trim().is_empty());
    let upload = data_dir.join(".progress-sync-upload.db");
    let download = data_dir.join(".progress-sync-download.db");
    let _ = fs::remove_file(&upload);
    let _ = fs::remove_file(&download);
    let result = (|| {
        lock(bible)
            .export_progress_snapshot(&upload)
            .map_err(|e| format!("Could not prepare progress for sync: {e}"))?;
        prepare(&upload, PRESIDING, &request.presiding_json)
            .map_err(|e| format!("Could not prepare Presiding for sync: {e}"))?;
        prepare(&upload, DIARY, &request.diary_json)
            .map_err(|e| format!("Could not prepare Meetings for sync: {e}"))?;
        let body =
            fs::read(&upload).map_err(|e| format!("Could not read progress snapshot: {e}"))?;
        debug_print!("progress sync: uploading {} bytes", body.len());
        let (merged, server_url) =
            sync_client::post_snapshot(&request.server_urls, pin, request.token.trim(), &body)?;
        debug_print!(
            "progress sync: received {} merged bytes from {server_url}",
            merged.len()
        );
        if !haqor_core::progress_sync::is_sqlite_snapshot(&merged) {
            return Err("Sync server returned an invalid progress snapshot.".to_string());
        }
        fs::write(&download, merged).map_err(|e| format!("Could not save synced progress: {e}"))?;
        let presiding = received(&download, PRESIDING, &request.presiding_json);
        let diary = received(&download, DIARY, &request.diary_json);
        let unmerged_issue_reports =
            haqor_core::progress_sync::unmerged_issue_report_count(&upload, &download)
                .map_err(|e| format!("Could not verify synced issue reports: {e}"))?;
        lock(bible)
            .merge_progress_snapshot(&download)
            .map_err(|e| format!("Could not merge synced progress: {e}"))?;
        if unmerged_issue_reports > 0 {
            return Err(format!(
                "Progress synced, but the server did not store {unmerged_issue_reports} issue \
                 report(s). Update and restart haqor-sync-server; the reports remain saved on \
                 this device."
            ));
        }
        // None of these holds up the rest of a sync: each stays on this device
        // until the server can take it.
        let mut note = String::new();
        let presiding_json = presiding.unwrap_or_else(|error| {
            debug_print!("progress sync: presiding: {error}");
            note = format!(" {error}");
            "{}".to_string()
        });
        let diary_json = diary.unwrap_or_else(|error| {
            debug_print!("progress sync: diary: {error}");
            if note.is_empty() {
                note = format!(" {error}");
            }
            String::new()
        });
        let programmes_json = sync_client::post_programmes(
            &server_url,
            pin,
            request.token.trim(),
            &request.programmes_json,
        )
        .unwrap_or_else(|error| {
            debug_print!("progress sync: programmes: {error}");
            if note.is_empty() {
                note = format!(" Ecclesia programmes were not synced: {error}.");
            }
            String::new()
        });
        Ok(Synced {
            server_url,
            presiding_json,
            diary_json,
            programmes_json,
            note,
        })
    })();
    let _ = fs::remove_file(&upload);
    let _ = fs::remove_file(&download);
    result
}

fn send_study_state(bible: &Bible) {
    match bible.study_state() {
        Ok(Some((workspaces_json, active_workspace_id, _))) => StudyState {
            found: true,
            workspaces_json,
            active_workspace_id: active_workspace_id.unwrap_or_default(),
        }
        .send_signal_to_dart(),
        Ok(None) => StudyState {
            found: false,
            workspaces_json: "[]".to_string(),
            active_workspace_id: String::new(),
        }
        .send_signal_to_dart(),
        Err(error) => send_failure("study_state", "", error),
    }
}

pub async fn get_study_state(bible: SharedBible) {
    let receiver = GetStudyState::get_dart_signal_receiver();
    while receiver.recv().await.is_some() {
        send_study_state(&lock(&bible));
    }
}

pub async fn save_study_state(bible: SharedBible) {
    let receiver = SaveStudyState::get_dart_signal_receiver();
    while let Some(signal_pack) = receiver.recv().await {
        let state = signal_pack.message;
        let bible_guard = lock(&bible);
        let active =
            (!state.active_workspace_id.is_empty()).then_some(state.active_workspace_id.as_str());
        if let Err(error) = bible_guard.set_study_state(&state.workspaces_json, active, now_epoch())
        {
            debug_print!("save_study_state error: {error:?}");
        } else {
            persist_browser_progress(&bible_guard);
        }
    }
}

/// Synchronise on startup and shortly after each answer. Requests are handled
/// serially so a burst of answers cannot copy a half-updated SQLite file.
pub async fn sync_progress(bible: SharedBible, data_dir: PathBuf) {
    let receiver = SyncProgress::get_dart_signal_receiver();
    while let Some(signal_pack) = receiver.recv().await {
        let request = signal_pack.message;
        debug_print!("progress sync: requested");
        let bible = bible.clone();
        let sync_bible = bible.clone();
        let data_dir = data_dir.clone();
        let result = tokio::task::spawn_blocking(move || {
            sync_progress_blocking(&sync_bible, &data_dir, &request)
        })
        .await
        .unwrap_or_else(|e| Err(format!("Sync task stopped unexpectedly: {e}")));
        match result {
            Ok(synced) => {
                debug_print!("progress sync: completed successfully");
                let bible = lock(&bible);
                send_study_state(&bible);
                crate::commentary::send_commentary_notes(&bible);
                crate::reading_plans::send_reading_plans(&bible);
                ProgressSyncStatus {
                    presiding_json: synced.presiding_json,
                    diary_json: synced.diary_json,
                    programmes_json: synced.programmes_json,
                    success: true,
                    message: format!(
                        "Study and progress synced via {}.{}",
                        synced.server_url, synced.note
                    ),
                    server_url: synced.server_url,
                }
                .send_signal_to_dart();
            }
            Err(message) => {
                debug_print!("progress sync: failed: {message}");
                ProgressSyncStatus {
                    presiding_json: String::new(),
                    diary_json: String::new(),
                    programmes_json: String::new(),
                    success: false,
                    message,
                    server_url: String::new(),
                }
                .send_signal_to_dart();
            }
        }
    }
}

/// Persist a mobile tutor correction. Dart schedules the normal snapshot sync
/// immediately afterwards; keeping this separate from the static overlay lets
/// corrections be reviewed before they reach the generated lexicon.
pub async fn save_tutor_gloss(bible: SharedBible) {
    let receiver = SaveTutorGloss::get_dart_signal_receiver();
    while let Some(signal_pack) = receiver.recv().await {
        let correction = signal_pack.message;
        let bible_guard = lock(&bible);
        if let Err(error) = bible_guard.set_tutor_gloss_override(
            &correction.surface,
            &correction.gloss,
            &correction.note,
            now_epoch(),
        ) {
            debug_print!("save_tutor_gloss error: {error:?}");
        } else {
            persist_browser_progress(&bible_guard);
        }
    }
}

/// Persist a mobile root/header correction for the word-info Lexicon panel.
pub async fn save_lexicon_entry_override(bible: SharedBible) {
    let receiver = SaveLexiconEntryOverride::get_dart_signal_receiver();
    while let Some(signal_pack) = receiver.recv().await {
        let correction = signal_pack.message;
        let save_result = {
            let bible_guard = lock(&bible);
            let result = bible_guard.set_lexicon_entry_override(
                &correction.surface,
                &correction.root,
                &correction.gloss,
                &correction.reader_gloss,
                now_epoch(),
            );
            if result.is_ok() {
                persist_browser_progress(&bible_guard);
            }
            result
        };
        match save_result {
            Ok(()) => {
                debug_print!("lexicon entry override saved: {}", correction.surface);
                LexiconEntryOverrideStatus {
                    surface: correction.surface,
                    success: true,
                    message: "Lexicon correction saved and queued for sync.".to_string(),
                }
                .send_signal_to_dart();
            }
            Err(error) => {
                debug_print!("save_lexicon_entry_override error: {error:?}");
                LexiconEntryOverrideStatus {
                    surface: correction.surface,
                    success: false,
                    message: "Could not save lexicon correction.".to_string(),
                }
                .send_signal_to_dart();
            }
        }
    }
}

/// Persist an admin bug report or idea and acknowledge the local write. Dart
/// schedules the ordinary snapshot sync only after this succeeds.
pub async fn save_issue_report(bible: SharedBible) {
    let receiver = SaveIssueReport::get_dart_signal_receiver();
    while let Some(signal_pack) = receiver.recv().await {
        let report = signal_pack.message;
        let now = now_epoch();
        let bible = lock(&bible);
        match bible.save_issue_report(
            &report.id,
            &report.report_type,
            &report.note,
            &report.context_json,
            now,
            now,
        ) {
            Ok(()) => {
                persist_browser_progress(&bible);
                debug_print!("issue report saved: {}", report.id);
                IssueReportStatus {
                    report_id: report.id,
                    success: true,
                    message: "Report saved and queued for sync.".to_string(),
                }
                .send_signal_to_dart();
            }
            Err(error) => {
                debug_print!("save_issue_report error: {error:?}");
                IssueReportStatus {
                    report_id: report.id,
                    success: false,
                    message: "Could not save report.".to_string(),
                }
                .send_signal_to_dart();
            }
        }
    }
}

fn send_tutor_gloss_override_stats(stats: tutor::GlossOverrideStats, removed: i64) {
    TutorGlossOverrideStats {
        total: stats.total,
        redundant: stats.redundant,
        removed,
        error: String::new(),
    }
    .send_signal_to_dart();
}

fn send_tutor_gloss_override_error(message: &str) {
    TutorGlossOverrideStats {
        total: 0,
        redundant: 0,
        removed: 0,
        error: message.to_string(),
    }
    .send_signal_to_dart();
}

pub async fn get_tutor_gloss_override_stats(bible: SharedBible) {
    let receiver = GetTutorGlossOverrideStats::get_dart_signal_receiver();
    while let Some(_pack) = receiver.recv().await {
        match lock(&bible).tutor_gloss_override_stats() {
            Ok(stats) => send_tutor_gloss_override_stats(stats, 0),
            Err(error) => {
                debug_print!("tutor_gloss_override_stats error: {error:?}");
                send_tutor_gloss_override_error("Could not inspect local overrides.");
            }
        }
    }
}

pub async fn optimize_tutor_gloss_overrides(bible: SharedBible) {
    let receiver = OptimizeTutorGlossOverrides::get_dart_signal_receiver();
    while let Some(_pack) = receiver.recv().await {
        let result = lock(&bible).optimize_tutor_gloss_overrides(now_epoch());
        match result {
            Ok(optimization) => {
                persist_browser_progress(&lock(&bible));
                send_tutor_gloss_override_stats(optimization.stats, optimization.removed)
            }
            Err(error) => {
                debug_print!("optimize_tutor_gloss_overrides error: {error:?}");
                send_tutor_gloss_override_error("Could not optimise local overrides.");
            }
        }
    }
}

pub async fn get_verse_text(bible: SharedBible) {
    let receiver = GetVerseText::get_dart_signal_receiver();
    while let Some(signal_pack) = receiver.recv().await {
        let verse_ref = signal_pack.message;
        debug_print!("{:?}", verse_ref);
        let bible = lock(&bible);
        let greek = verse_ref.greek && verse_ref.book >= 40 && !verse_ref.english_only;
        let syriac = verse_ref.syriac && verse_ref.book >= 40 && !verse_ref.english_only;
        // English-only keeps the per-word split alongside the joined text: the
        // caller needs to know which Hebrew word each piece of English came
        // from to highlight it.
        let result = if greek {
            bible
                .greek_chapter(verse_ref.book, verse_ref.chapter)
                .map_err(|e| e.to_string())
                .and_then(|verses| {
                    verses
                        .into_iter()
                        .find(|v| v.verse == verse_ref.verse)
                        .map(|v| (v.text(), Vec::new(), Vec::new()))
                        .ok_or_else(|| "no such verse in the Greek".to_string())
                })
        } else if verse_ref.english_only {
            bible
                .verse_gloss_words(verse_ref.book, verse_ref.chapter, verse_ref.verse)
                .map(|pairs| {
                    let (source_words, gloss_words): (Vec<String>, Vec<String>) =
                        pairs.into_iter().unzip();
                    (gloss_words.join(" "), gloss_words, source_words)
                })
                .map_err(|e| e.to_string())
        } else if syriac {
            bible
                .get_syriac(verse_ref.book, verse_ref.chapter, verse_ref.verse)
                .map(|text| (text, Vec::new(), Vec::new()))
                .map_err(|e| e.to_string())
        } else {
            bible
                .get(verse_ref.book, verse_ref.chapter, verse_ref.verse)
                .map(|text| (text, Vec::new(), Vec::new()))
                .map_err(|e| e.to_string())
        };
        match result {
            Ok((text, gloss_words, source_words)) => VerseText {
                book: verse_ref.book,
                chapter: verse_ref.chapter,
                verse: verse_ref.verse,
                english_only: verse_ref.english_only,
                greek,
                // Shown under the Hebrew letters alone, the Peshitta's included.
                translit: if verse_ref.english_only || greek || syriac {
                    String::new()
                } else {
                    bible
                        .verse_translit(verse_ref.book, verse_ref.chapter, verse_ref.verse)
                        .unwrap_or_default()
                },
                text,
                gloss_words,
                source_words,
            }
            .send_signal_to_dart(),
            Err(e) => send_failure(
                "verse_text",
                format!(
                    "{}:{}:{}",
                    verse_ref.book, verse_ref.chapter, verse_ref.verse
                ),
                e,
            ),
        }
    }
}

/// Batched counterpart of [`get_verse_text`], for callers that need a page of
/// verses at once (the Occurrences tab). A verse that cannot be read is simply
/// absent from the reply rather than failing the batch.
pub async fn get_verse_texts(bible: SharedBible) {
    let receiver = GetVerseTexts::get_dart_signal_receiver();
    while let Some(signal_pack) = receiver.recv().await {
        let req = signal_pack.message;
        debug_print!("{:?}", req);
        let bible = lock(&bible);
        // The translation is stored and parsed a chapter at a time, so read
        // each chapter the batch touches once.
        let mut chapters: std::collections::HashMap<
            (u8, u8),
            std::collections::HashMap<u8, Vec<TranslationSpanEntry>>,
        > = std::collections::HashMap::new();
        // The Greek, likewise, where the batch asks for it.
        let mut greek_chapters: std::collections::HashMap<
            (u8, u8),
            std::collections::HashMap<u8, haqor_core::greek::GreekVerse>,
        > = std::collections::HashMap::new();
        let verses = req
            .refs
            .iter()
            .filter_map(|r| {
                let greek = req.greek && r.book >= 40;
                let translation = if req.english_only {
                    chapters
                        .entry((r.book, r.chapter))
                        .or_insert_with(|| {
                            let spans = if greek {
                                bible.greek_chapter_translation(r.book, r.chapter)
                            } else {
                                bible.chapter_translation(r.book, r.chapter)
                            };
                            spans
                                .unwrap_or_default()
                                .into_iter()
                                .map(|(verse, spans)| (verse, translation_spans(spans)))
                                .collect()
                        })
                        .remove(&r.verse)
                        .unwrap_or_default()
                } else {
                    Vec::new()
                };
                let greek_verse = if greek {
                    greek_chapters
                        .entry((r.book, r.chapter))
                        .or_insert_with(|| {
                            bible
                                .greek_chapter(r.book, r.chapter)
                                .unwrap_or_default()
                                .into_iter()
                                .map(|verse| (verse.verse, verse))
                                .collect()
                        })
                        .remove(&r.verse)
                } else {
                    None
                };
                let (text, gloss_words, source_words) = if let Some(verse) = greek_verse {
                    let source_words: Vec<String> =
                        verse.words.iter().map(|w| w.text.clone()).collect();
                    if req.english_only {
                        let gloss_words: Vec<String> =
                            verse.words.iter().map(|w| w.english.clone()).collect();
                        (gloss_words.join(" "), gloss_words, source_words)
                    } else {
                        (verse.text(), Vec::new(), Vec::new())
                    }
                } else if greek {
                    return None;
                } else if req.english_only {
                    let pairs = bible.verse_gloss_words(r.book, r.chapter, r.verse).ok()?;
                    let (source_words, gloss_words): (Vec<String>, Vec<String>) =
                        pairs.into_iter().unzip();
                    (gloss_words.join(" "), gloss_words, source_words)
                } else if req.syriac {
                    (
                        bible.get_syriac(r.book, r.chapter, r.verse).ok()?,
                        Vec::new(),
                        Vec::new(),
                    )
                } else {
                    (
                        bible.get(r.book, r.chapter, r.verse).ok()?,
                        Vec::new(),
                        Vec::new(),
                    )
                };
                Some(VerseTextEntry {
                    book: r.book,
                    chapter: r.chapter,
                    verse: r.verse,
                    text,
                    gloss_words,
                    source_words,
                    translation,
                })
            })
            .collect();
        VerseTexts {
            request_id: req.request_id,
            english_only: req.english_only,
            verses,
        }
        .send_signal_to_dart();
    }
}

pub async fn get_chapter_text(bible: SharedBible) {
    let receiver = GetChapter::get_dart_signal_receiver();
    while let Some(signal_pack) = receiver.recv().await {
        let req = signal_pack.message;
        debug_print!("{:?}", req);
        let bible_guard = lock(&bible);
        if req.greek && req.book >= 40 {
            greek_chapter_text(&bible_guard, &req);
            continue;
        }
        match bible_guard.get_chapter(req.book, req.chapter, req.syriac) {
            Ok(raw) => {
                let metadata = bible_guard
                    .chapter_reader_metadata(
                        req.book,
                        req.chapter,
                        req.include_glosses,
                        req.include_morphology,
                        req.include_names,
                        req.include_roots,
                    )
                    .unwrap_or_default();
                let mut cross_references: std::collections::HashMap<u8, Vec<f32>> = bible_guard
                    .chapter_cross_reference_scores(req.book, req.chapter)
                    .map(|scores| scores.into_iter().collect())
                    .unwrap_or_default();
                let mut idioms = chapter_idiom_entries(&bible_guard, req.book, req.chapter);
                let verses = raw
                    .into_iter()
                    .map(|(verse, text)| {
                        let metadata = metadata.get(&verse);
                        VerseEntry {
                            verse,
                            text,
                            glosses: metadata
                                .map(|metadata| metadata.glosses.clone())
                                .unwrap_or_default(),
                            morphologies: metadata
                                .map(|metadata| metadata.morphologies.clone())
                                .unwrap_or_default(),
                            names: metadata
                                .map(|metadata| metadata.names.clone())
                                .unwrap_or_default(),
                            roots: metadata
                                .map(|metadata| metadata.roots.clone())
                                .unwrap_or_default(),
                            ketivs: metadata
                                .map(|metadata| {
                                    metadata
                                        .ketivs
                                        .iter()
                                        .map(|ketiv| KetivEntry {
                                            position: ketiv.position,
                                            span: ketiv.span,
                                            text: ketiv.text.clone(),
                                        })
                                        .collect()
                                })
                                .unwrap_or_default(),
                            cross_reference_scores: cross_references
                                .remove(&verse)
                                .unwrap_or_default(),
                            idioms: idioms.remove(&verse).unwrap_or_default(),
                        }
                    })
                    .collect();
                ChapterText {
                    book: req.book,
                    chapter: req.chapter,
                    syriac: req.syriac,
                    greek: false,
                    include_glosses: req.include_glosses,
                    include_morphology: req.include_morphology,
                    include_names: req.include_names,
                    include_roots: req.include_roots,
                    verses,
                }
                .send_signal_to_dart();
            }
            Err(e) => debug_print!("get_chapter_text error: {:?}", e),
        }
    }
}

/// A chapter's idioms as the reader marks them, by verse.
fn chapter_idiom_entries(
    bible: &haqor_core::bible::Bible,
    book: u8,
    chapter: u8,
) -> std::collections::HashMap<u8, Vec<crate::signals::VerseIdiomEntry>> {
    let mut by_verse: std::collections::HashMap<u8, Vec<_>> = std::collections::HashMap::new();
    for idiom in bible.chapter_idioms(book, chapter).unwrap_or_else(|e| {
        debug_print!("chapter_idioms error: {:?}", e);
        Vec::new()
    }) {
        let o = idiom.occurrence;
        by_verse
            .entry(o.verse.verse)
            .or_default()
            .push(crate::signals::VerseIdiomEntry {
                idiom_id: idiom.idiom_id,
                expression: idiom.expression,
                hebrew: o.hebrew,
                meaning: o.meaning,
                positions: o.positions.into_iter().map(u32::from).collect(),
            });
    }
    by_verse
}

/// A New Testament chapter in Greek, the TR, as [`get_chapter_text`] sends a
/// chapter: each word's English in context as its gloss, its grammar code as
/// its morphology, whether it names a person or place, and its dictionary
/// form as its root, which study highlights key on.
fn greek_chapter_text(bible: &haqor_core::bible::Bible, req: &GetChapter) {
    let verses = match bible.greek_chapter(req.book, req.chapter) {
        Ok(verses) => verses,
        Err(e) => {
            debug_print!("greek_chapter_text error: {:?}", e);
            return;
        }
    };
    let mut cross_references: std::collections::HashMap<u8, Vec<f32>> = bible
        .chapter_cross_reference_scores(req.book, req.chapter)
        .map(|scores| scores.into_iter().collect())
        .unwrap_or_default();
    let verses = verses
        .into_iter()
        .map(|verse| {
            let words = &verse.words;
            let text = verse.text();
            VerseEntry {
                verse: verse.verse,
                text,
                glosses: if req.include_glosses {
                    words.iter().map(|w| w.english.clone()).collect()
                } else {
                    Vec::new()
                },
                morphologies: if req.include_morphology {
                    words.iter().map(|w| w.grammar.clone()).collect()
                } else {
                    Vec::new()
                },
                names: if req.include_names {
                    words.iter().map(|w| w.name.is_some()).collect()
                } else {
                    Vec::new()
                },
                roots: if req.include_roots {
                    words.iter().map(|w| w.lemma.clone()).collect()
                } else {
                    Vec::new()
                },
                ketivs: Vec::new(),
                cross_reference_scores: cross_references.remove(&verse.verse).unwrap_or_default(),
                idioms: Vec::new(),
            }
        })
        .collect();
    ChapterText {
        book: req.book,
        chapter: req.chapter,
        syriac: false,
        greek: true,
        include_glosses: req.include_glosses,
        include_morphology: req.include_morphology,
        include_names: req.include_names,
        include_roots: req.include_roots,
        verses,
    }
    .send_signal_to_dart();
}

/// Strip characters that appear in verse text but not in the words table:
/// cantillation marks (U+0591–U+05AF), meteg (U+05BD), maqaf (U+05BE),
/// paseq (U+05C0), sof pasuq (U+05C3), and upper/lower dots (U+05C4–U+05C6).
fn strip_trope(word: &str) -> String {
    word.chars()
        .filter(|&c| {
            let cp = c as u32;
            !(0x0591..=0x05AF).contains(&cp)
                && cp != 0x05BD
                && cp != 0x05BE
                && cp != 0x05C0
                && cp != 0x05C3
                && cp != 0x05C4
                && cp != 0x05C5
                && cp != 0x05C6
        })
        .collect()
}

fn to_signal_occurrences(
    occurrences: Vec<haqor_core::bible::WordOccurrence>,
) -> Vec<WordOccurrence> {
    occurrences
        .into_iter()
        .map(|o| WordOccurrence {
            book: o.book,
            chapter: o.chapter,
            verse: o.verse,
        })
        .collect()
}

#[derive(Default)]
struct WordLabels {
    label: String,
    gloss: String,
    senses: std::collections::HashMap<String, String>,
}

impl WordLabels {
    fn collect_senses(&mut self, word: &serde_json::Value) {
        if let Some(stems) = word["stems"].as_array() {
            for stem in stems {
                self.collect_senses(stem);
            }
        }
        if let Some(senses) = word["senses"].as_array() {
            for sense in senses {
                if let (Some(id), Some(gloss)) = (sense["id"].as_str(), sense["gloss"].as_str()) {
                    if !id.is_empty() && !gloss.is_empty() {
                        self.senses.insert(id.to_owned(), gloss.to_owned());
                    }
                }
                self.collect_senses(sense);
            }
        }
    }
}

fn haqor_word_labels(bible: &Bible, article: &str, word_id: u32) -> Option<WordLabels> {
    for name in [false, true] {
        let Some(json) = bible.haqor_lexicon_review_entry(article, name).ok()? else {
            continue;
        };
        let entry: serde_json::Value = serde_json::from_str(&json).ok()?;
        if name {
            return Some(WordLabels {
                label: format!(
                    "{} · {}",
                    entry["name"].as_str()?,
                    entry["english"].as_str()?
                ),
                ..Default::default()
            });
        }
        let (_, word) = entry["words"]
            .as_array()?
            .iter()
            .enumerate()
            .find(|(i, w)| w["word_id"].as_u64().unwrap_or(*i as u64) == u64::from(word_id))?;
        let mut labels = WordLabels {
            label: ["lemma", "pos", "gloss"]
                .iter()
                .filter_map(|key| word[*key].as_str())
                .collect::<Vec<_>>()
                .join(" · "),
            gloss: word["gloss"]
                .as_str()
                .or_else(|| word["lemma"].as_str())
                .unwrap_or_default()
                .to_owned(),
            ..Default::default()
        };
        labels.collect_senses(word);
        return Some(labels);
    }
    None
}

fn to_signal_tokens(
    bible: &Bible,
    occurrences: Vec<haqor_core::bible::Occurrence>,
) -> Vec<Occurrence> {
    let mut labels = std::collections::HashMap::new();
    occurrences
        .into_iter()
        .map(|o| {
            let (haqor_word, haqor_label, sense, sense_label) = o
                .haqor_word
                .map(|(article, id)| {
                    let key = format!("{article}:{id}");
                    let word = labels.entry(key.clone()).or_insert_with(|| {
                        haqor_word_labels(bible, &article, id).unwrap_or_default()
                    });
                    let (sense, label) = o
                        .haqor_sense
                        .and_then(|sid| {
                            word.senses
                                .get(&sid)
                                .map(|gloss| (format!("{key}:{sid}"), gloss.clone()))
                        })
                        .unwrap_or_default();
                    (key, word.label.clone(), sense, label)
                })
                .unwrap_or_default();
            Occurrence {
                haqor_word,
                haqor_label,
                sense,
                sense_label,
                book: o.book,
                chapter: o.chapter,
                verse: o.verse,
                position: o.position,
                surface: o.surface,
                lexeme: o.lexeme,
                parse: OccurrenceParse {
                    part_of_speech: o.parse.part_of_speech,
                    stem: o.parse.stem,
                    stem_family: o.parse.stem_family,
                    tense: o.parse.tense,
                    person: o.parse.person,
                    gender: o.parse.gender,
                    number: o.parse.number,
                    state: o.parse.state,
                },
            }
        })
        .collect()
}

fn name_summary_entry(s: haqor_core::names::NameSummary) -> NameSummaryEntry {
    NameSummaryEntry {
        id: s.id,
        key: s.key,
        name: s.name,
        kind: s.kind.as_str().to_string(),
        description: s.description,
        origin: s.origin,
        occurrences: s.occurrences,
        new_testament_verses: s.new_testament_verses,
    }
}

fn bible_event_entry(e: haqor_core::names::BibleEvent) -> BibleEventEntry {
    BibleEventEntry {
        id: e.id,
        title: e.title,
        year: e.year,
        duration: e.duration,
        unit: e.unit,
        passages: e
            .passages
            .into_iter()
            .map(|p| ThematicTarget {
                book: p.first.book,
                chapter: p.first.chapter,
                verse: p.first.verse,
                last_chapter: p.last.chapter,
                last_verse: p.last.verse,
            })
            .collect(),
        people: e.people.into_iter().map(name_summary_entry).collect(),
        places: e.places.into_iter().map(name_summary_entry).collect(),
        note: e.note,
        estimated: e.estimated,
    }
}

fn place_location_entry(l: haqor_core::names::PlaceLocation) -> PlaceLocationEntry {
    use haqor_core::names::PlaceShape;
    let flat = |parts: &[Vec<[f64; 2]>]| -> Vec<Vec<f64>> {
        parts.iter().map(|part| part.concat()).collect()
    };
    let (area, line) = match &l.shape {
        Some(PlaceShape::Area(parts)) => (flat(parts), Vec::new()),
        Some(PlaceShape::Line(parts)) => (Vec::new(), flat(parts)),
        None => (Vec::new(), Vec::new()),
    };
    PlaceLocationEntry {
        latitude: l.latitude,
        longitude: l.longitude,
        confidence: l.confidence.map_or(-1, i32::from),
        kind: l.kind,
        label: l.label,
        area,
        line,
        estimated: l.estimated,
    }
}

fn place_image_entry(i: haqor_core::names::PlaceImage) -> PlaceImageEntry {
    PlaceImageEntry {
        location: i.location as u32,
        view: i.role == haqor_core::names::PlaceImageRole::View,
        thumbnail_url: i.thumbnail_url(500).unwrap_or_default(),
        large_url: i.thumbnail_url(1280).unwrap_or_default(),
        description: i.description,
        page_url: i.page_url,
        width: i.width,
        height: i.height,
        credit: i.credit,
        license: i.license,
        placeholder: i.placeholder,
    }
}

fn assigned_sense(bible: &Bible, req: &GetWordInfo) -> Option<WordSenseEntry> {
    let (article, id, sid) = bible
        .haqor_sense_at(req.book?, req.chapter?, req.verse?, req.position?)
        .ok()??;
    let mut word = haqor_word_labels(bible, &article, id)?;
    Some(WordSenseEntry {
        key: format!("{article}:{id}:{sid}"),
        gloss: word.gloss,
        meaning: word.senses.remove(&sid)?,
    })
}

/// The OT word a request is about: resolved at its place in the text when the
/// request names one, so a homograph takes the reading of that token, and by
/// its surface alone otherwise.
fn hebrew_word_in_context(
    bible: &Bible,
    word: &str,
    book: Option<u8>,
    chapter: Option<u8>,
    verse: Option<u8>,
    position: Option<u32>,
) -> Option<haqor_core::bible::HebrewWord> {
    match (book, chapter, verse, position) {
        (Some(book), Some(chapter), Some(verse), Some(position)) => {
            bible.hebrew_word_info_at(word, book, chapter, verse, position as usize)
        }
        _ => bible.hebrew_word_info(word),
    }
}

/// Every root the word can be read under, the resolved one first.
fn root_choices(bible: &Bible, word: &str, resolved: &str) -> Vec<RootChoice> {
    bible
        .hebrew_root_options(word, resolved)
        .unwrap_or_default()
        .into_iter()
        .map(|o| RootChoice {
            root: o.root,
            gloss: o.gloss,
            is_primary: o.is_primary,
        })
        .collect()
}

/// [`root_choices`] with the roots of the Haqor name entry `name` (a compound
/// name's every element) that are not among them yet, after them.
fn with_name_roots(
    mut roots: Vec<RootChoice>,
    name: Option<&crate::signals::HaqorLexiconNameText>,
) -> Vec<RootChoice> {
    for root in name.into_iter().flat_map(|n| &n.roots) {
        if !roots.iter().any(|r| r.root == root.root) {
            roots.push(RootChoice {
                root: root.root.clone(),
                gloss: root.gloss.clone(),
                is_primary: roots.is_empty(),
            });
        }
    }
    roots
}

/// The root a request reads the word under: the one it asked for when the word
/// can be read under it, else the `resolved` one. A stale or foreign root
/// would otherwise send the lexicon or the concordance after the wrong word.
fn selected_root(requested: Option<&str>, options: &[RootChoice], resolved: &str) -> String {
    requested
        .filter(|root| options.iter().any(|o| o.root == *root))
        .unwrap_or(resolved)
        .to_string()
}

/// The name article the review assigned to the word a request points at, in
/// either testament.
fn reviewed_name(bible: &Bible, req: &GetWordInfo) -> Option<crate::signals::HaqorLexiconNameText> {
    let (book, chapter, verse, position) = (req.book?, req.chapter?, req.verse?, req.position?);
    match bible.haqor_lexicon_name_at(book, chapter, verse, position) {
        Ok(found) => found.map(|(id, json)| crate::haqor_lexicon::name_text(bible, id, json)),
        Err(error) => {
            debug_print!("haqor_lexicon_name_at error: {error:?}");
            None
        }
    }
}

pub async fn get_word_info(bible: SharedBible) {
    let receiver = GetWordInfo::get_dart_signal_receiver();
    while let Some(signal_pack) = receiver.recv().await {
        let bible = lock(&bible);
        let req = signal_pack.message;
        debug_print!("{:?}", req);
        let lookup = strip_trope(&req.word);

        // A Lexicon cross-reference hands back the target's BDB entry id rather
        // than a surface word (root targets like בטח are never surface forms),
        // so resolve it straight to the target entry's root tree.
        if let Some(id) = req.bdb_id.as_deref().filter(|s| !s.is_empty()) {
            match bible.hebrew_bdb_by_id(id) {
                Ok(Some(entry)) => {
                    let mut tree = bible.hebrew_bdb_by_root(&entry.root).unwrap_or_default();
                    // A rootless entry (a particle) isn't reachable by root;
                    // show the target lexeme on its own.
                    if tree.is_empty() {
                        tree.push(BdbEntry {
                            headword: entry.headword.clone(),
                            root: entry.root.clone(),
                            gloss: entry.gloss.clone(),
                            pos: entry.pos.clone(),
                            is_root: entry.is_root,
                            key: entry.key.clone(),
                        });
                    }
                    let (lexicon, haqor_lexicon, haqor_lexicon_word) = word_lexicon(
                        &bible,
                        &entry.root,
                        &entry.headword,
                        "",
                        None,
                        tree,
                        Vec::new(),
                        None,
                    );
                    WordInfo {
                        request_id: req.request_id,
                        found: true,
                        word: entry.headword,
                        root: entry.root,
                        gloss: entry.gloss,
                        part_of_speech: None,
                        gender: None,
                        number: None,
                        prefix: None,
                        suffix: None,
                        vav_con: false,
                        lexemes: lexicon,
                        person: None,
                        state: None,
                        tense: None,
                        form: None,
                        roots: Vec::new(),
                        sense: None,
                        name: None,
                        haqor_lexicon,
                        haqor_lexicon_word,
                        haqor_name: None,
                        greek_equivalents: Vec::new(),
                    }
                    .send_signal_to_dart();
                }
                _ => {
                    debug_print!("get_word_info: no BDB entry for id {:?}", id);
                    WordInfo {
                        request_id: req.request_id,
                        found: false,
                        word: req.word.clone(),
                        root: String::new(),
                        gloss: String::new(),
                        part_of_speech: None,
                        gender: None,
                        number: None,
                        prefix: None,
                        suffix: None,
                        vav_con: false,
                        lexemes: Vec::new(),
                        person: None,
                        state: None,
                        tense: None,
                        form: None,
                        roots: Vec::new(),
                        sense: None,
                        name: None,
                        haqor_lexicon: None,
                        haqor_lexicon_word: None,
                        haqor_name: None,
                        greek_equivalents: Vec::new(),
                    }
                    .send_signal_to_dart();
                }
            }
            continue;
        }

        if req.syriac {
            // NT lexicon now comes from the full SEDRA database (roots,
            // lexemes, words, english) keyed directly on the displayed Hebrew
            // word, which is the same bijective transliteration SEDRA stores.
            // A word shown in Syriac script is read back into it first.
            let name = match (req.book, req.chapter, req.verse, req.position) {
                (Some(book), Some(chapter), Some(verse), Some(position)) => bible
                    .word_name(book, chapter, verse, position)
                    .ok()
                    .flatten()
                    .map(|entity| name_summary_entry(entity.summary)),
                _ => None,
            };
            // The name article the review gave this occurrence comes first: few
            // of the Peshitta's words are tagged with the person they name.
            let haqor_name = reviewed_name(&bible, &req).or_else(|| {
                name.as_ref().and_then(|entity| {
                    crate::haqor_lexicon::syriac_word_name(
                        &bible,
                        entity.id,
                        &haqor_core::transliterate::syriac_to_hebrew(&lookup),
                    )
                })
            });
            let words = bible
                .sedra_word_info(&haqor_core::transliterate::syriac_to_hebrew(&lookup))
                .unwrap_or_default();
            match words.first() {
                Some(first) => {
                    // The whole SEDRA root tree, the looked-up word's own lexeme
                    // flagged, as one lexicon of the family: it leads, with
                    // BDB's Hebrew cognates and Klein's and Jastrow's articles
                    // spelled like the root or any of its lexemes beside it.
                    // Syriac has the one ש, so a Hebrew shin root and sin root
                    // both answer to it.
                    let sedra = bible
                        .sedra_root_tree(first.key_root, first.key_lexeme)
                        .unwrap_or_default();
                    // Haqor's entry, where it has one, holds the Peshitta's words
                    // of the root beside the Hebrew.
                    let (lexicon, haqor_lexicon, haqor_lexicon_word) = word_lexicon(
                        &bible,
                        &first.root,
                        "",
                        "",
                        Some(first.key_root),
                        bible
                            .hebrew_bdb_by_syriac_root(&first.root)
                            .unwrap_or_default(),
                        sedra,
                        match (req.book, req.chapter, req.verse, req.position) {
                            (Some(book), Some(chapter), Some(verse), Some(position)) => {
                                Some((book, chapter, verse, position))
                            }
                            _ => None,
                        },
                    );
                    let gloss = first.meanings.first().cloned().unwrap_or_default();
                    WordInfo {
                        request_id: req.request_id,
                        found: true,
                        word: first.word.clone(),
                        root: first.root.clone(),
                        gloss,
                        part_of_speech: first.part_of_speech.clone(),
                        gender: first.gender.clone(),
                        number: first.number.clone(),
                        prefix: None,
                        suffix: first.suffix.clone(),
                        vav_con: false,
                        lexemes: lexicon,
                        person: first.person.clone(),
                        state: first.state.clone(),
                        tense: first.tense.clone(),
                        form: first.form.clone(),
                        // NT words reach their root through SEDRA, which files
                        // each lexeme under exactly one.
                        roots: Vec::new(),
                        sense: assigned_sense(&bible, &req),
                        name,
                        haqor_lexicon,
                        haqor_lexicon_word,
                        haqor_name,
                        greek_equivalents: bible
                            .greek_equivalents(first.key_lexeme)
                            .unwrap_or_default()
                            .into_iter()
                            .map(|e| GreekEquivalentEntry {
                                lemma: e.lemma,
                                gloss: e.gloss,
                                links: e.links,
                            })
                            .collect(),
                    }
                    .send_signal_to_dart();
                }
                None => {
                    debug_print!("get_word_info: no SEDRA match for {:?}", lookup);
                    WordInfo {
                        request_id: req.request_id,
                        found: name.is_some() || haqor_name.is_some(),
                        word: req.word.clone(),
                        root: String::new(),
                        gloss: String::new(),
                        part_of_speech: None,
                        gender: None,
                        number: None,
                        prefix: None,
                        suffix: None,
                        vav_con: false,
                        lexemes: Vec::new(),
                        person: None,
                        state: None,
                        tense: None,
                        form: None,
                        roots: Vec::new(),
                        sense: assigned_sense(&bible, &req),
                        name,
                        haqor_lexicon: None,
                        haqor_lexicon_word: None,
                        haqor_name,
                        greek_equivalents: Vec::new(),
                    }
                    .send_signal_to_dart();
                }
            }
        } else {
            // OT lexicon now comes from the Rust reverse-parse engine
            // (`hebrew.db`) for morphology + occurrences, bridged to the
            // OpenScriptures BDB lexicon (`lexicon.db`) by consonantal root for
            // glossed root trees. `hebrew_word_info` normalises the lookup
            // itself, so the raw word is passed through.
            let contextual = hebrew_word_in_context(
                &bible,
                &req.word,
                req.book,
                req.chapter,
                req.verse,
                req.position,
            );
            match contextual {
                Some(info) => {
                    // Where the word stands, its sense and the person or place it
                    // names.
                    let (sense, name) = match (req.book, req.chapter, req.verse, req.position) {
                        (Some(book), Some(chapter), Some(verse), Some(position)) => (
                            assigned_sense(&bible, &req),
                            bible
                                .word_name(book, chapter, verse, position)
                                .ok()
                                .flatten()
                                .map(|n| name_summary_entry(n.summary)),
                        ),
                        _ => (None, None),
                    };
                    // What the name means, where the person it names has a Haqor name
                    // entry.
                    let haqor_name = reviewed_name(&bible, &req).or_else(|| {
                        name.as_ref()
                            .and_then(|n| crate::haqor_lexicon::word_name(&bible, n.id, &info.word))
                    });
                    // Every root the word can be read under, the resolved one
                    // first. A compound name has one per element, and which of
                    // them the reader wants is theirs to say — so the sheet is
                    // sent the list, and may ask for another one's lexicon.
                    // The Haqor name entry's roots join BDB's.
                    let roots = with_name_roots(
                        root_choices(&bible, &info.word, &info.root),
                        haqor_name.as_ref(),
                    );
                    // The selection only redirects the lexicon; the morphology
                    // below still describes the token that was tapped.
                    let selected = selected_root(req.root.as_deref(), &roots, &info.root);
                    // Match core's lexicon-coverage lookup: rooted words use
                    // the root tree, while rootless function words are looked
                    // up by their surface form and prefix.
                    let tree = (if selected.is_empty() {
                        bible.hebrew_bdb_for_surface(
                            &info.word,
                            info.prefix.as_deref().unwrap_or(""),
                        )
                    } else {
                        bible.hebrew_bdb_by_root(&selected)
                    })
                    .unwrap_or_default();
                    // The Peshitta's root spelled with the same letters, so an
                    // OT word shows its Aramaic cognates as SEDRA files them, and
                    // Jastrow's articles on them join Klein's beside BDB's.
                    let sedra = bible
                        .sedra_root_tree_by_letters(&selected)
                        .unwrap_or_default();
                    // Haqor's own entry, where it has one, stands in for the
                    // other lexicons' on the words it holds.
                    let (lexicon, haqor_lexicon, haqor_lexicon_word) = word_lexicon(
                        &bible,
                        &selected,
                        &info.word,
                        info.prefix.as_deref().unwrap_or(""),
                        None,
                        tree,
                        sedra,
                        match (req.book, req.chapter, req.verse, req.position) {
                            (Some(book), Some(chapter), Some(verse), Some(position)) => {
                                Some((book, chapter, verse, position))
                            }
                            _ => None,
                        },
                    );
                    // The headline describes this occurrence, not merely its
                    // dictionary lemma. Keep the BDB entries below as lexeme
                    // definitions, while rendering proclitics and noun/verb
                    // morphology here (לָמַיִם → "to the water").
                    let gloss = inflected_gloss(&info);
                    WordInfo {
                        request_id: req.request_id,
                        found: true,
                        word: info.word,
                        root: selected,
                        gloss,
                        part_of_speech: info.part_of_speech,
                        gender: info.gender,
                        number: info.number,
                        prefix: info.prefix,
                        suffix: info.obj_suffix,
                        vav_con: info.vav_con,
                        lexemes: lexicon,
                        person: info.person,
                        state: info.state,
                        tense: info.tense,
                        form: info.form,
                        roots,
                        sense,
                        name,
                        haqor_lexicon,
                        haqor_lexicon_word,
                        haqor_name,
                        greek_equivalents: Vec::new(),
                    }
                    .send_signal_to_dart();
                }
                None if req
                    .root
                    .as_deref()
                    .is_some_and(|root| !root.is_empty() && strip_trope(root) == lookup)
                    && !bible
                        .hebrew_bdb_by_root(&lookup)
                        .unwrap_or_default()
                        .is_empty() =>
                {
                    // A link to a root alone (`hebrew:root:שמר`) names no
                    // surface of the text: show the root's own tree, as a
                    // Lexicon cross-reference does.
                    let tree = bible.hebrew_bdb_by_root(&lookup).unwrap_or_default();
                    let gloss = tree
                        .iter()
                        .find(|e| e.is_root)
                        .or(tree.first())
                        .map(|e| e.gloss.clone())
                        .unwrap_or_default();
                    let (lexicon, haqor_lexicon, haqor_lexicon_word) =
                        word_lexicon(&bible, &lookup, &lookup, "", None, tree, Vec::new(), None);
                    WordInfo {
                        request_id: req.request_id,
                        found: true,
                        word: lookup.clone(),
                        root: lookup,
                        gloss,
                        part_of_speech: None,
                        gender: None,
                        number: None,
                        prefix: None,
                        suffix: None,
                        vav_con: false,
                        lexemes: lexicon,
                        person: None,
                        state: None,
                        tense: None,
                        form: None,
                        roots: Vec::new(),
                        sense: None,
                        name: None,
                        haqor_lexicon,
                        haqor_lexicon_word,
                        haqor_name: None,
                        greek_equivalents: Vec::new(),
                    }
                    .send_signal_to_dart();
                }
                None => {
                    debug_print!("get_word_info: no OT parse for {:?}", lookup);
                    WordInfo {
                        request_id: req.request_id,
                        found: false,
                        word: req.word,
                        root: String::new(),
                        gloss: String::new(),
                        part_of_speech: None,
                        gender: None,
                        number: None,
                        prefix: None,
                        suffix: None,
                        vav_con: false,
                        lexemes: Vec::new(),
                        person: None,
                        state: None,
                        tense: None,
                        form: None,
                        roots: Vec::new(),
                        sense: None,
                        name: None,
                        haqor_lexicon: None,
                        haqor_lexicon_word: None,
                        haqor_name: None,
                        greek_equivalents: Vec::new(),
                    }
                    .send_signal_to_dart();
                }
            }
        }
    }
}

/// A root to scan the canon for, owned so the scan can move to another thread.
enum ScanRoot {
    Hebrew(String),
    Sedra(i64),
}

/// Every token of `root` across the canon. This is the heaviest query the
/// sheets make, so it runs off the runtime on [`read_corpus`].
async fn root_tokens(bible: &SharedBible, root: ScanRoot) -> Vec<Occurrence> {
    let tokens = read_corpus(bible, move |bible| {
        let root = match &root {
            ScanRoot::Hebrew(root) => RootRef::Hebrew(root),
            ScanRoot::Sedra(key_root) => RootRef::Sedra(*key_root),
        };
        to_signal_tokens(
            bible,
            bible.root_occurrences(root).unwrap_or_else(|e| {
                debug_print!("root_occurrences({root:?}) error: {e:?}");
                Vec::new()
            }),
        )
    })
    .await;
    tokens.unwrap_or_else(|e| {
        debug_print!("root_occurrences error: {e}");
        Vec::new()
    })
}

/// Lazy occurrence lookup, split out of [`get_word_info`] so the Occurrences tab
/// can defer the full-text root scans until it is actually opened. Re-derives
/// the root from the (cheap) lexicon lookup, then scans the canon for it: the
/// root's own testament and its cognates in the other, whichever the word was
/// read in.
pub async fn get_word_occurrences(bible: SharedBible) {
    let receiver = GetWordOccurrences::get_dart_signal_receiver();
    while let Some(signal_pack) = receiver.recv().await {
        let req = signal_pack.message;
        debug_print!("{:?}", req);

        // The word is resolved under the lock, which also has the learner's
        // corrections; the scan that follows needs neither and runs without it.
        let (mut reply, scan) = {
            let bible = lock(&bible);
            if req.syriac {
                let words = bible
                    .sedra_word_info(&haqor_core::transliterate::syriac_to_hebrew(&strip_trope(
                        &req.word,
                    )))
                    .unwrap_or_default();
                match words.first() {
                    Some(first) => (
                        WordOccurrences {
                            request_id: req.request_id,
                            found: true,
                            occurrences: Vec::new(),
                            tokens: Vec::new(),
                        },
                        Some(ScanRoot::Sedra(first.key_root)),
                    ),
                    None => (empty_word_occurrences(req.request_id), None),
                }
            } else {
                // Even a word the parse engine can't analyse is still a surface
                // form of the text — its own occurrences keep the sheet useful.
                let occurrences = to_signal_occurrences(
                    bible
                        .hebrew_surface_occurrences(&req.word)
                        .unwrap_or_default(),
                );
                // The token's own reading, as `get_word_info` resolves it: a
                // homograph's root depends on where it stands.
                let contextual = hebrew_word_in_context(
                    &bible,
                    &req.word,
                    req.book,
                    req.chapter,
                    req.verse,
                    req.position,
                );
                match contextual {
                    Some(info) => {
                        // A compound name belongs to each of its roots, and the
                        // sheet says which one the reader is reading it under.
                        let roots = root_choices(&bible, &info.word, &info.root);
                        let root = selected_root(req.root.as_deref(), &roots, &info.root);
                        (
                            WordOccurrences {
                                request_id: req.request_id,
                                found: true,
                                occurrences,
                                tokens: Vec::new(),
                            },
                            Some(ScanRoot::Hebrew(root)),
                        )
                    }
                    None => (
                        WordOccurrences {
                            request_id: req.request_id,
                            found: !occurrences.is_empty(),
                            occurrences,
                            tokens: Vec::new(),
                        },
                        None,
                    ),
                }
            }
        };
        if let Some(root) = scan {
            reply.tokens = root_tokens(&bible, root).await;
        }
        reply.send_signal_to_dart();
    }
}

fn empty_word_occurrences(request_id: u32) -> WordOccurrences {
    WordOccurrences {
        request_id,
        found: false,
        occurrences: Vec::new(),
        tokens: Vec::new(),
    }
}

// --- Spaced-repetition reading tutor -------------------------------------

/// Wall-clock now in epoch seconds (the SM-2 scheduler's time base). Tutor
/// state is day-grained, so second precision is ample.
pub(crate) fn now_epoch() -> i64 {
    // wasm32-unknown-unknown has no OS clock: SystemTime::now panics.
    // Date.now uses the browser wall clock and reports milliseconds.
    #[cfg(target_arch = "wasm32")]
    {
        (js_sys::Date::now() / 1000.0) as i64
    }
    #[cfg(not(target_arch = "wasm32"))]
    {
        SystemTime::now()
            .duration_since(UNIX_EPOCH)
            .map(|d| d.as_secs() as i64)
            .unwrap_or(0)
    }
}

fn to_signal_glyph(g: tutor::GlyphCard) -> GlyphCard {
    GlyphCard {
        glyph: g.glyph,
        is_consonant: g.is_consonant,
        host: g.host,
        voiced: g.voiced,
        distractors: g.distractors,
        voiced_distractors: g.voiced_distractors,
    }
}

fn to_signal_word(w: tutor::WordCard) -> WordCard {
    WordCard {
        surface_id: w.surface_id,
        surface: w.surface,
        occurrences: w.occurrences,
        translit: w.translit,
        gloss: w.gloss,
        root_gloss: w.root_gloss,
        note: w.note,
        root: w.root,
        morph: w.morph,
        aspect: "mean".to_string(),
        distractors: w.distractors,
    }
}

/// Map a core form-drill [`tutor::WordCard`] to the signal, tagged `"form"`.
/// The `gloss` field carries the inflected answer and `distractors` the
/// contrasting inflections for the "which form?" quiz.
fn to_signal_form(w: tutor::WordCard) -> WordCard {
    WordCard {
        aspect: "form".to_string(),
        ..to_signal_word(w)
    }
}

fn to_signal_suffix(s: tutor::SuffixCard) -> SuffixCard {
    SuffixCard {
        key: s.key,
        meaning: s.meaning,
        surface: s.surface,
        translit: s.translit,
        stem: s.stem,
        suffix: s.suffix,
        gloss: s.gloss,
        distractors: s.distractors,
    }
}

/// Map a core [`tutor::StudyItem`] to its tagged signal form, attaching the
/// current progress counters so the UI can render a status header on any card.
fn to_signal_study_item(bible: &Bible, item: tutor::StudyItem) -> StudyItem {
    let p = bible.tutor_progress().unwrap_or_default();
    let progress = TutorProgress {
        letters_known: p.letters_known,
        letters_total: p.letters_total,
        vowels_known: p.vowels_known,
        vowels_total: p.vowels_total,
        grammar_known: p.grammar_known,
        grammar_total: p.grammar_total,
        words_known: p.words_known,
        verses_grammar_unlocked: p.verses_grammar_unlocked,
        verses_readable: p.verses_readable,
        total_verses: p.total_verses,
    };
    let mut out = StudyItem {
        kind: String::new(),
        glyph: None,
        word: None,
        suffix: None,
        grammar: None,
        intro: None,
        verse: None,
        progress,
    };
    match item {
        tutor::StudyItem::NewGlyph(g) => {
            out.kind = "new_glyph".into();
            out.glyph = Some(to_signal_glyph(g));
        }
        tutor::StudyItem::ReviewGlyph(g) => {
            out.kind = "review_glyph".into();
            out.glyph = Some(to_signal_glyph(g));
        }
        tutor::StudyItem::NewWord(w) => {
            out.kind = "new_word".into();
            out.word = Some(to_signal_word(w));
        }
        tutor::StudyItem::ReviewWord(w) => {
            out.kind = "review_word".into();
            out.word = Some(to_signal_word(w));
        }
        tutor::StudyItem::NewFormDrill(w) => {
            out.kind = "new_form".into();
            out.word = Some(to_signal_form(w));
        }
        tutor::StudyItem::ReviewFormDrill(w) => {
            out.kind = "review_form".into();
            out.word = Some(to_signal_form(w));
        }
        tutor::StudyItem::NewSuffixDrill(s) => {
            out.kind = "new_suffix".into();
            out.suffix = Some(to_signal_suffix(s));
        }
        tutor::StudyItem::ReviewSuffixDrill(s) => {
            out.kind = "review_suffix".into();
            out.suffix = Some(to_signal_suffix(s));
        }
        tutor::StudyItem::ExplainMark(g) => {
            out.kind = "explain_mark".into();
            out.glyph = Some(to_signal_glyph(g));
        }
        tutor::StudyItem::ExplainFinalForms(g) => {
            out.kind = "explain_final_forms".into();
            out.glyph = Some(to_signal_glyph(g));
        }
        tutor::StudyItem::ExplainIntro(key) => {
            out.kind = "explain_intro".into();
            out.intro = Some(key);
        }
        tutor::StudyItem::ExplainGrammar(c) => {
            out.kind = "explain_grammar".into();
            out.grammar = Some(GrammarCard {
                concept: c.concept,
                title: c.title,
                explanation: c.explanation,
                formula: c.formula,
                examples: c.examples,
                example: to_signal_word(c.example),
            });
        }
        tutor::StudyItem::ReadVerse(v) => {
            out.kind = "read_verse".into();
            // Sent with the card, as `get_verse_text` would answer it, so the
            // verse is on screen with the card rather than a round-trip later.
            let text = bible.get(v.book, v.chapter, v.verse).unwrap_or_default();
            let translit = bible
                .verse_translit(v.book, v.chapter, v.verse)
                .unwrap_or_default();
            out.verse = Some(VerseCard {
                text,
                translit,
                book: v.book,
                chapter: v.chapter,
                verse: v.verse,
                examples: v
                    .examples
                    .into_iter()
                    .map(|(book, chapter, verse)| VerseRef {
                        book,
                        chapter,
                        verse,
                    })
                    .collect(),
                words: v.words,
                names: v.names,
            });
        }
        tutor::StudyItem::Done => out.kind = "done".into(),
    }
    out
}

pub async fn get_next_study_item(bible: SharedBible) {
    let receiver = GetNextStudyItem::get_dart_signal_receiver();
    while let Some(_pack) = receiver.recv().await {
        let bible = lock(&bible);
        match bible.next_study_item(now_epoch()) {
            Ok(item) => {
                persist_browser_progress(&bible);
                to_signal_study_item(&bible, item).send_signal_to_dart()
            }
            Err(e) => send_failure("next_study_item", "", e),
        }
    }
}

pub async fn submit_review(bible: SharedBible) {
    let receiver = SubmitReview::get_dart_signal_receiver();
    while let Some(signal_pack) = receiver.recv().await {
        let req = signal_pack.message;
        debug_print!("{:?}", req);
        let track = match req.track.as_str() {
            "glyph" => Track::Glyph,
            "form" => Track::Form,
            "suffix" => Track::Suffix,
            _ => Track::Word,
        };
        let correct = match req.correct {
            1 => Some(false),
            2 => Some(true),
            _ => None,
        };
        let grade = Grade::from_confidence(req.confidence, correct);
        let bible = lock(&bible);
        match bible.submit_review(track, &req.key, grade, now_epoch()) {
            Ok(item) => {
                persist_browser_progress(&bible);
                to_signal_study_item(&bible, item).send_signal_to_dart()
            }
            Err(e) => send_failure("submit_review", "", e),
        }
    }
}

/// Lapse every misread word of a verse, then answer with the one card that
/// follows the last of them (see [`SubmitMisreads`]).
pub async fn submit_misreads(bible: SharedBible) {
    let receiver = SubmitMisreads::get_dart_signal_receiver();
    while let Some(signal_pack) = receiver.recv().await {
        let req = signal_pack.message;
        debug_print!("{:?}", req);
        let bible = lock(&bible);
        let grade = Grade::from_confidence(0, None);
        let mut next = None;
        let mut failure = None;
        for word in &req.words {
            match bible.submit_review(Track::Word, word, grade, now_epoch()) {
                Ok(item) => next = Some(item),
                Err(e) => {
                    failure = Some(e);
                    break;
                }
            }
        }
        // A review that failed must not look like a saved one: persist what
        // did land, then tell Dart so it can offer a retry.
        if let Some(e) = failure {
            persist_browser_progress(&bible);
            send_failure("submit_misreads", "", e);
            continue;
        }
        // With nothing flagged the learner still expects to move on.
        let next = match next {
            Some(item) => Ok(item),
            None => bible.next_study_item(now_epoch()),
        };
        match next {
            Ok(item) => {
                persist_browser_progress(&bible);
                to_signal_study_item(&bible, item).send_signal_to_dart()
            }
            Err(e) => send_failure("submit_misreads", "", e),
        }
    }
}

pub async fn reset_tutor(bible: SharedBible) {
    let receiver = ResetTutor::get_dart_signal_receiver();
    while let Some(_pack) = receiver.recv().await {
        let bible = lock(&bible);
        match bible.reset_tutor(now_epoch()) {
            // Reset always empties glyph_srs/word_srs, so onboarding is always
            // needed again — push a fresh status so the app routes back through
            // it (TutorEntryPage is already subscribed) instead of resuming the
            // study flow with a new-but-still-post-onboarding card.
            Ok(()) => {
                persist_browser_progress(&bible);
                let tier_count = bible.calibration_tier_count().unwrap_or(0);
                OnboardingStatus {
                    needed: true,
                    tier_count,
                }
                .send_signal_to_dart();
            }
            Err(e) => send_failure("reset_tutor", "", e),
        }
    }
}

pub async fn get_seen_concepts(bible: SharedBible) {
    let receiver = GetSeenConcepts::get_dart_signal_receiver();
    while let Some(_pack) = receiver.recv().await {
        let bible = lock(&bible);
        match bible.seen_concepts() {
            Ok(cards) => SeenConcepts {
                cards: cards
                    .into_iter()
                    .map(|c| SeenConcept {
                        kind: c.kind,
                        key: c.key,
                        title: c.title,
                        explanation: c.explanation,
                        formula: c.formula,
                        examples: c.examples,
                    })
                    .collect(),
            }
            .send_signal_to_dart(),
            Err(e) => send_failure("seen_concepts", "", e),
        }
    }
}

pub async fn get_tutor_stats(bible: SharedBible) {
    let receiver = GetTutorStats::get_dart_signal_receiver();
    while let Some(_pack) = receiver.recv().await {
        let bible = lock(&bible);
        match bible.tutor_stats(now_epoch()) {
            Ok(s) => TutorStats {
                letters_seen: s.letters_seen,
                letters_learning: s.letters_learning,
                letters_mature: s.letters_mature,
                vowels_seen: s.vowels_seen,
                vowels_learning: s.vowels_learning,
                vowels_mature: s.vowels_mature,
                words_seen: s.words_seen,
                words_learning: s.words_learning,
                words_mature: s.words_mature,
                grammar_seen: s.grammar_seen,
                grammar_total: s.grammar_total,
                glyphs_due: s.glyphs_due,
                words_due: s.words_due,
                reviews_today: s.reviews_today,
                reviews_total: s.reviews_total,
                streak_days: s.streak_days,
                accuracy_pct: s.accuracy_pct,
                verses_readable: s.verses_readable,
                total_verses: s.total_verses,
            }
            .send_signal_to_dart(),
            Err(e) => send_failure("tutor_stats", "", e),
        }
    }
}

pub async fn get_tutor_settings(bible: SharedBible) {
    let receiver = GetTutorSettings::get_dart_signal_receiver();
    while let Some(_pack) = receiver.recv().await {
        let bible = lock(&bible);
        match bible.tutor_settings() {
            Ok(s) => to_signal_settings(s).send_signal_to_dart(),
            Err(e) => send_failure("tutor_settings", "", e),
        }
    }
}

pub async fn set_tutor_settings(bible: SharedBible) {
    let receiver = SetTutorSettings::get_dart_signal_receiver();
    while let Some(signal_pack) = receiver.recv().await {
        let req = signal_pack.message;
        let bible = lock(&bible);
        let s = tutor::TutorSettings {
            letters_per_batch: req.letters_per_batch,
            words_per_batch: req.words_per_batch,
            grammar_gating: req.grammar_gating,
            vocab_priority: req.vocab_priority,
            grammar_priority: req.grammar_priority,
            verse_priority: req.verse_priority,
            letters_ratio: req.letters_ratio,
        };
        match bible
            .set_tutor_settings(&s)
            .and_then(|()| bible.tutor_settings())
        {
            Ok(stored) => {
                persist_browser_progress(&bible);
                to_signal_settings(stored).send_signal_to_dart()
            }
            Err(e) => send_failure("set_tutor_settings", "", e),
        }
    }
}

fn to_signal_settings(s: tutor::TutorSettings) -> TutorSettings {
    TutorSettings {
        letters_per_batch: s.letters_per_batch,
        words_per_batch: s.words_per_batch,
        grammar_gating: s.grammar_gating,
        vocab_priority: s.vocab_priority,
        grammar_priority: s.grammar_priority,
        verse_priority: s.verse_priority,
        letters_ratio: s.letters_ratio,
    }
}

pub async fn get_onboarding_status(bible: SharedBible) {
    let receiver = GetOnboardingStatus::get_dart_signal_receiver();
    while let Some(_pack) = receiver.recv().await {
        let bible = lock(&bible);
        // A database error must not read as "no onboarding needed", which
        // would skip calibration for a learner who has never done it.
        match bible
            .needs_onboarding()
            .and_then(|needed| Ok((needed, bible.calibration_tier_count()?)))
        {
            Ok((needed, tier_count)) => {
                OnboardingStatus { needed, tier_count }.send_signal_to_dart()
            }
            Err(e) => send_failure("onboarding_status", "", e),
        }
    }
}

/// Report what the app is running. The core version is compiled in; the data
/// version comes from the opened database, so the About view shows the build
/// actually in use rather than whatever was bundled.
pub async fn get_build_info(bible: SharedBible) {
    let receiver = GetBuildInfo::get_dart_signal_receiver();
    while let Some(_pack) = receiver.recv().await {
        let data_version = lock(&bible).data_version().unwrap_or_default();
        BuildInfo {
            core_version: haqor_core::VERSION.to_string(),
            data_version,
        }
        .send_signal_to_dart();
    }
}

pub async fn set_alphabet_known(bible: SharedBible) {
    let receiver = SetAlphabetKnown::get_dart_signal_receiver();
    while let Some(signal_pack) = receiver.recv().await {
        let req = signal_pack.message;
        if req.known {
            let bible_guard = lock(&bible);
            if let Err(e) = bible_guard.seed_known_alphabet(now_epoch()) {
                debug_print!("set_alphabet_known error: {:?}", e);
            } else {
                persist_browser_progress(&bible_guard);
            }
        }
    }
}

pub async fn get_calibration_probe(bible: SharedBible) {
    let receiver = GetCalibrationProbe::get_dart_signal_receiver();
    while let Some(signal_pack) = receiver.recv().await {
        let req = signal_pack.message;
        match lock(&bible).calibration_probe(req.tier) {
            Ok(Some(p)) => CalibrationProbe {
                found: true,
                book: p.book,
                chapter: p.chapter,
                verse: p.verse,
                text: p.text,
                tier: p.tier,
                min_occurrences: p.min_occurrences,
            }
            .send_signal_to_dart(),
            Ok(None) => CalibrationProbe {
                found: false,
                book: 0,
                chapter: 0,
                verse: 0,
                text: String::new(),
                tier: req.tier,
                min_occurrences: 0,
            }
            .send_signal_to_dart(),
            Err(e) => send_failure("calibration_probe", "", e),
        }
    }
}

pub async fn finish_calibration(bible: SharedBible) {
    let receiver = FinishCalibration::get_dart_signal_receiver();
    while let Some(signal_pack) = receiver.recv().await {
        let req = signal_pack.message;
        let bible_guard = lock(&bible);
        if let Err(e) = bible_guard.seed_known_vocab(req.min_occurrences, now_epoch()) {
            debug_print!("finish_calibration error: {:?}", e);
        } else {
            persist_browser_progress(&bible_guard);
        }
    }
}

pub async fn get_cross_references(bible: SharedBible) {
    let receiver = GetCrossReferences::get_dart_signal_receiver();
    while let Some(signal_pack) = receiver.recv().await {
        let req = signal_pack.message;
        debug_print!("{:?}", req);
        let quotations = lock(&bible)
            .cross_references(
                req.book,
                req.chapter,
                req.verse,
                (req.min_score > 0.0).then_some(req.min_score),
            )
            .unwrap_or_else(|e| {
                debug_print!("get_cross_references error: {:?}", e);
                Vec::new()
            });
        // Each link comes seen from the requested verse; send the other one.
        let entries = quotations
            .into_iter()
            .map(|q| CrossReferenceEntry {
                score: q.score,
                book: q.other.book,
                chapter: q.other.chapter,
                verse: q.other.verse,
                positions: q.other_positions,
                source_positions: q.positions,
            })
            .collect();
        CrossReferences {
            book: req.book,
            chapter: req.chapter,
            verse: req.verse,
            entries,
        }
        .send_signal_to_dart();
    }
}

pub async fn get_quotations(bible: SharedBible) {
    let receiver = GetQuotations::get_dart_signal_receiver();
    while let Some(signal_pack) = receiver.recv().await {
        let req = signal_pack.message;
        debug_print!("{:?}", req);
        let filter = QuotationFilter {
            book: Some(req.book),
            first_chapter: (req.first_chapter > 0).then_some(req.first_chapter),
            last_chapter: (req.last_chapter > 0).then_some(req.last_chapter),
            by_reference: req.by_reference,
            min_score: (req.min_score > 0.0).then_some(req.min_score),
            scope: match req.scope {
                1 => QuotationScope::OtherTestament,
                2 => QuotationScope::SameTestament,
                _ => QuotationScope::All,
            },
        };
        // Counting and paging walk the whole link table, so both run together
        // off the runtime.
        let (limit, offset) = (req.limit, req.offset);
        let found = read_corpus(&bible, move |bible| {
            (
                bible.quotation_count(filter),
                bible.quotations(filter, limit, offset),
            )
        })
        .await;
        let (total, quotations) = match found {
            Ok((Ok(total), Ok(quotations))) => (total, quotations),
            Ok((count, page)) => {
                debug_print!("get_quotations error: {:?} {:?}", count.err(), page.err());
                (0, Vec::new())
            }
            Err(e) => {
                debug_print!("get_quotations error: {e}");
                (0, Vec::new())
            }
        };
        // A book filter has each link seen from its verse in the book.
        let entries = quotations
            .into_iter()
            .map(|q| QuotationEntry {
                score: q.score,
                chapter: q.verse.chapter,
                verse: q.verse.verse,
                positions: q.positions,
                other_book: q.other.book,
                other_chapter: q.other.chapter,
                other_verse: q.other.verse,
                other_positions: q.other_positions,
            })
            .collect();
        Quotations {
            request_id: req.request_id,
            book: req.book,
            total,
            entries,
        }
        .send_signal_to_dart();
    }
}

pub async fn get_thematic_references(bible: SharedBible) {
    let receiver = GetThematicReferences::get_dart_signal_receiver();
    while let Some(signal_pack) = receiver.recv().await {
        let req = signal_pack.message;
        debug_print!("{:?}", req);
        let references = lock(&bible)
            .thematic_references(req.book, req.chapter, req.verse)
            .unwrap_or_else(|e| {
                debug_print!("get_thematic_references error: {:?}", e);
                Vec::new()
            });
        let entries = references
            .into_iter()
            .map(|r| ThematicReferenceEntry {
                phrase: r.phrase,
                targets: r
                    .targets
                    .into_iter()
                    .map(|t| ThematicTarget {
                        book: t.first.book,
                        chapter: t.first.chapter,
                        verse: t.first.verse,
                        last_chapter: t.last.chapter,
                        last_verse: t.last.verse,
                    })
                    .collect(),
            })
            .collect();
        ThematicReferences {
            book: req.book,
            chapter: req.chapter,
            verse: req.verse,
            entries,
        }
        .send_signal_to_dart();
    }
}

/// A core thematic reference as the signals carry it.
fn thematic_entry(r: haqor_core::bible::ThematicReference) -> ThematicReferenceEntry {
    ThematicReferenceEntry {
        phrase: r.phrase,
        targets: r
            .targets
            .into_iter()
            .map(|t| ThematicTarget {
                book: t.first.book,
                chapter: t.first.chapter,
                verse: t.first.verse,
                last_chapter: t.last.chapter,
                last_verse: t.last.verse,
            })
            .collect(),
    }
}

pub async fn get_thematic_overview(bible: SharedBible) {
    let receiver = GetThematicOverview::get_dart_signal_receiver();
    while let Some(signal_pack) = receiver.recv().await {
        let req = signal_pack.message;
        debug_print!("{:?}", req);
        let filter = ThematicFilter {
            book: req.book,
            first_chapter: (req.first_chapter > 0).then_some(req.first_chapter),
            last_chapter: (req.last_chapter > 0).then_some(req.last_chapter),
        };
        let bible = lock(&bible);
        let (total, verses) = match (
            bible.thematic_reference_verse_count(filter),
            bible.thematic_reference_verses(filter, req.limit, req.offset),
        ) {
            (Ok(total), Ok(verses)) => (total, verses),
            (count, page) => {
                debug_print!(
                    "get_thematic_overview error: {:?} {:?}",
                    count.err(),
                    page.err()
                );
                (0, Vec::new())
            }
        };
        ThematicOverview {
            request_id: req.request_id,
            book: req.book,
            total,
            verses: verses
                .into_iter()
                .map(|v| ThematicVerseEntry {
                    chapter: v.verse.chapter,
                    verse: v.verse.verse,
                    entries: v.references.into_iter().map(thematic_entry).collect(),
                })
                .collect(),
        }
        .send_signal_to_dart();
    }
}

/// The verses naming the record `id`, in order, with the words that do: in
/// the Hebrew or the Peshitta, and in the Greek. A verse known only by its
/// Greek tags is not added, so the count stays that of the verses naming it.
fn name_verse_entries(bible: &Bible, id: u32) -> Vec<NameVerse> {
    let mut verses: Vec<NameVerse> = Vec::new();
    for at in bible.name_occurrences(id).unwrap_or_default() {
        match verses.last_mut() {
            Some(v) if (v.book, v.chapter, v.verse) == (at.book, at.chapter, at.verse) => {
                v.positions.push(at.position);
            }
            _ => verses.push(NameVerse {
                book: at.book,
                chapter: at.chapter,
                verse: at.verse,
                positions: vec![at.position],
                greek_positions: Vec::new(),
            }),
        }
    }
    // Preserve exact reviewed positions wherever the Peshitta has them.
    let positioned: HashSet<_> = verses
        .iter()
        .map(|v| (v.book, v.chapter, v.verse))
        .collect();
    verses.extend(
        bible
            .name_verses(id)
            .unwrap_or_default()
            .into_iter()
            .filter(|v| !positioned.contains(&(v.book, v.chapter, v.verse)))
            .map(|v| NameVerse {
                book: v.book,
                chapter: v.chapter,
                verse: v.verse,
                positions: Vec::new(),
                greek_positions: Vec::new(),
            }),
    );
    verses.sort_by_key(|v| (v.book, v.chapter, v.verse));
    for at in bible.greek_name_occurrences(id).unwrap_or_default() {
        let key = (at.book, at.chapter, at.verse);
        if let Ok(i) = verses.binary_search_by_key(&key, |v| (v.book, v.chapter, v.verse)) {
            verses[i].greek_positions.push(at.position);
        }
    }
    verses
}

pub async fn get_name_entity(bible: SharedBible) {
    let receiver = GetNameEntity::get_dart_signal_receiver();
    while let Some(signal_pack) = receiver.recv().await {
        let req = signal_pack.message;
        debug_print!("{:?}", req);
        let bible = lock(&bible);
        // By its key, which a study or link keeps; else by this database's id.
        let id = if req.key.is_empty() {
            Some(req.id)
        } else {
            bible.name_id(&req.key).unwrap_or_else(|e| {
                debug_print!("get_name_entity error: {:?}", e);
                None
            })
        };
        let entity = id
            .and_then(|id| bible.name_entity(id).transpose())
            .transpose()
            .unwrap_or_else(|e| {
                debug_print!("get_name_entity error: {:?}", e);
                None
            });
        let Some(entity) = entity else {
            NameEntityInfo {
                request_id: req.request_id,
                found: false,
                summary: NameSummaryEntry {
                    id: req.id,
                    key: req.key,
                    name: String::new(),
                    kind: String::new(),
                    description: String::new(),
                    origin: String::new(),
                    occurrences: 0,
                    new_testament_verses: 0,
                },
                category: String::new(),
                text: String::new(),
                other_names: Vec::new(),
                forms: Vec::new(),
                links: Vec::new(),
                locations: Vec::new(),
                images: Vec::new(),
                verses: Vec::new(),
                events: Vec::new(),
                artifacts: Vec::new(),
                artifact_sources: Vec::new(),
                haqor_names: Vec::new(),
                namesakes: Vec::new(),
            }
            .send_signal_to_dart();
            continue;
        };
        let id = entity.summary.id;
        // The finds naming a person, or found at a place.
        let artifacts = match entity.summary.kind {
            haqor_core::names::NameKind::Person => bible.person_artifacts(id),
            haqor_core::names::NameKind::Place => bible.place_artifacts(id),
            haqor_core::names::NameKind::Other => Ok(Vec::new()),
        }
        .unwrap_or_else(|e| {
            debug_print!("get_name_entity artifacts error: {:?}", e);
            Vec::new()
        });
        let artifact_sources = if artifacts.is_empty() {
            Vec::new()
        } else {
            bible.artifacts().map(|a| a.sources).unwrap_or_default()
        };
        let verses = name_verse_entries(&bible, id);
        NameEntityInfo {
            request_id: req.request_id,
            found: true,
            summary: name_summary_entry(entity.summary),
            category: entity.category,
            text: entity.text,
            other_names: entity
                .other_names
                .into_iter()
                .map(|o| NameOtherEntry {
                    name: o.name,
                    kind: o.kind,
                    note: o.note,
                })
                .collect(),
            forms: entity
                .forms
                .into_iter()
                .map(|f| NameFormEntry {
                    hebrew: f.hebrew,
                    english: f.english,
                    significance: f.significance,
                })
                .collect(),
            links: entity
                .links
                .into_iter()
                .map(|l| NameLinkEntry {
                    relation: l.relation,
                    flag: l.flag,
                    other: name_summary_entry(l.other),
                })
                .collect(),
            locations: entity
                .locations
                .into_iter()
                .map(place_location_entry)
                .collect(),
            images: entity.images.into_iter().map(place_image_entry).collect(),
            verses,
            events: bible
                .name_events(id)
                .unwrap_or_default()
                .into_iter()
                .map(bible_event_entry)
                .collect(),
            artifacts: artifacts
                .into_iter()
                .map(crate::archaeology::entry)
                .collect(),
            artifact_sources: artifact_sources
                .into_iter()
                .map(crate::archaeology::source)
                .collect(),
            haqor_names: crate::haqor_lexicon::person_names(&bible, id),
            namesakes: bible
                .namesakes(id)
                .unwrap_or_default()
                .into_iter()
                .map(name_summary_entry)
                .collect(),
        }
        .send_signal_to_dart();
    }
}

pub async fn get_chapter_people(bible: SharedBible) {
    let receiver = GetChapterPeople::get_dart_signal_receiver();
    while let Some(signal_pack) = receiver.recv().await {
        let req = signal_pack.message;
        debug_print!("{:?}", req);
        let people = chapter_people(&lock(&bible), req.book, req.chapter..=req.last_chapter)
            .unwrap_or_else(|e| {
                debug_print!("get_chapter_people error: {:?}", e);
                Vec::new()
            });
        ChapterPeople {
            request_id: req.request_id,
            book: req.book,
            chapter: req.chapter,
            last_chapter: req.last_chapter,
            people,
        }
        .send_signal_to_dart();
    }
}

/// The people a run of chapters names, in the order they are first named,
/// each with the verses naming them and their links to the others.
fn chapter_people(
    bible: &Bible,
    book: u8,
    chapters: std::ops::RangeInclusive<u8>,
) -> Result<Vec<ChapterPersonEntry>, String> {
    let mut people: Vec<(haqor_core::names::NameEntity, Vec<(u8, u8)>)> = Vec::new();
    // Names already found to be no person.
    let mut others = std::collections::HashSet::new();
    let names = bible
        .chapters_named(book, chapters)
        .map_err(|e| format!("{e:?}"))?;
    // Where each person found so far stands in `people`.
    let mut index: std::collections::HashMap<u32, usize> = std::collections::HashMap::new();
    for (verse, id) in names {
        if let Some(&at) = index.get::<u32>(&id) {
            let verses: &mut Vec<(u8, u8)> = &mut people[at].1;
            if verses.last() != Some(&verse) {
                verses.push(verse);
            }
            continue;
        }
        if others.contains(&id) {
            continue;
        }
        match bible.name_entity(id).map_err(|e| format!("{e:?}"))? {
            Some(entity) if entity.summary.kind == haqor_core::names::NameKind::Person => {
                index.insert(id, people.len());
                people.push((entity, vec![verse]));
            }
            _ => {
                others.insert(id);
            }
        }
    }
    Ok(people
        .into_iter()
        .map(|(entity, verses)| ChapterPersonEntry {
            relations: entity
                .links
                .into_iter()
                .filter(|l| index.contains_key(&l.other.id))
                .map(|l| ChapterRelationEntry {
                    relation: l.relation,
                    flag: l.flag,
                    other_id: l.other.id,
                })
                .collect(),
            person: name_summary_entry(entity.summary),
            verses: verses.into_iter().map(chapter_verse_entry).collect(),
        })
        .collect())
}

/// A `(chapter, verse)` from the core, for a reply.
pub(crate) fn chapter_verse_entry((chapter, verse): (u8, u8)) -> ChapterVerseEntry {
    ChapterVerseEntry { chapter, verse }
}

pub async fn get_chapter_places(bible: SharedBible) {
    let receiver = GetChapterPlaces::get_dart_signal_receiver();
    while let Some(signal_pack) = receiver.recv().await {
        let req = signal_pack.message;
        debug_print!("{:?}", req);
        let places = lock(&bible)
            .chapter_places(req.book, req.chapter..=req.last_chapter)
            .unwrap_or_else(|e| {
                debug_print!("get_chapter_places error: {:?}", e);
                Vec::new()
            });
        ChapterPlaces {
            request_id: req.request_id,
            book: req.book,
            chapter: req.chapter,
            last_chapter: req.last_chapter,
            places: places
                .into_iter()
                .map(|p| ChapterPlaceEntry {
                    place: name_summary_entry(p.place),
                    location: place_location_entry(p.location),
                    verses: p.verses.into_iter().map(chapter_verse_entry).collect(),
                })
                .collect(),
        }
        .send_signal_to_dart();
    }
}

pub async fn get_places(bible: SharedBible) {
    let receiver = GetPlaces::get_dart_signal_receiver();
    while let Some(signal_pack) = receiver.recv().await {
        let req = signal_pack.message;
        debug_print!("{:?}", req);
        let gazetteer = lock(&bible).places().unwrap_or_else(|e| {
            debug_print!("get_places error: {:?}", e);
            Default::default()
        });
        Places {
            request_id: req.request_id,
            places: gazetteer
                .places
                .into_iter()
                .map(|p| PlaceListEntry {
                    place: name_summary_entry(p.place),
                    location: place_location_entry(p.location),
                    other_names: p.other_names,
                    regions: p.regions,
                })
                .collect(),
            regions: gazetteer
                .regions
                .into_iter()
                .map(|r| PlaceRegionEntry {
                    id: r.id,
                    name: r.name,
                    group: r.group,
                })
                .collect(),
        }
        .send_signal_to_dart();
    }
}

pub async fn get_people(bible: SharedBible) {
    let receiver = GetPeople::get_dart_signal_receiver();
    while let Some(signal_pack) = receiver.recv().await {
        let req = signal_pack.message;
        debug_print!("{:?}", req);
        let people = lock(&bible).people().unwrap_or_else(|e| {
            debug_print!("get_people error: {:?}", e);
            Vec::new()
        });
        People {
            request_id: req.request_id,
            people: people
                .into_iter()
                .map(|p| {
                    let (first_book, first_chapter, first_verse) = p.first.unwrap_or_default();
                    PersonListEntry {
                        person: name_summary_entry(p.person),
                        sort: p.sort.as_str().to_string(),
                        first_book,
                        first_chapter,
                        first_verse,
                        other_names: p.other_names,
                        family: p.family,
                    }
                })
                .collect(),
        }
        .send_signal_to_dart();
    }
}

pub async fn get_encyclopedia(bible: SharedBible) {
    let receiver = GetEncyclopedia::get_dart_signal_receiver();
    while let Some(signal_pack) = receiver.recv().await {
        let req = signal_pack.message;
        debug_print!("{:?}", req);
        let entries = lock(&bible).encyclopedia().unwrap_or_else(|e| {
            debug_print!("get_encyclopedia error: {:?}", e);
            Vec::new()
        });
        Encyclopedia {
            request_id: req.request_id,
            entries: entries
                .into_iter()
                .map(|e| {
                    let (first_book, first_chapter, first_verse) = e.first.unwrap_or_default();
                    EncyclopediaEntry {
                        name: name_summary_entry(e.name),
                        category: e.category,
                        first_book,
                        first_chapter,
                        first_verse,
                        other_names: e.other_names,
                    }
                })
                .collect(),
        }
        .send_signal_to_dart();
    }
}

pub async fn get_line_of_christ(bible: SharedBible) {
    let receiver = GetLineOfChrist::get_dart_signal_receiver();
    while let Some(signal_pack) = receiver.recv().await {
        let req = signal_pack.message;
        debug_print!("{:?}", req);
        let line = lock(&bible).line_of_christ().unwrap_or_else(|e| {
            debug_print!("get_line_of_christ error: {:?}", e);
            None
        });
        let (line, kin) = line.map(|l| (l.line, l.kin)).unwrap_or_default();
        LineOfChrist {
            request_id: req.request_id,
            line: line
                .into_iter()
                .map(|p| LinePersonEntry {
                    person: name_summary_entry(p.person),
                    sort: p.sort.as_str().to_string(),
                    parent_ids: p.parents,
                })
                .collect(),
            kin: kin
                .into_iter()
                .map(|k| LineKinEntry {
                    person: name_summary_entry(k.person),
                    relation: k.relation,
                    flag: k.flag,
                    generation: k.generation as u32,
                    sort: k.sort.as_str().to_string(),
                    parent_ids: k.parents,
                })
                .collect(),
        }
        .send_signal_to_dart();
    }
}

pub async fn get_journeys(bible: SharedBible) {
    let receiver = GetJourneys::get_dart_signal_receiver();
    while let Some(signal_pack) = receiver.recv().await {
        let req = signal_pack.message;
        debug_print!("{:?}", req);
        let journeys = lock(&bible).journeys().unwrap_or_else(|e| {
            debug_print!("get_journeys error: {:?}", e);
            Vec::new()
        });
        Journeys {
            request_id: req.request_id,
            journeys: journeys
                .into_iter()
                .map(|j| JourneyEntry {
                    id: j.id,
                    name: j.name,
                    summary: j.summary,
                    stops: j
                        .stops
                        .into_iter()
                        .map(|s| JourneyStopEntry {
                            place: name_summary_entry(s.place),
                            label: s.label,
                            location: place_location_entry(s.location),
                            book: s.book,
                            chapter: s.chapter,
                            verse: s.verse,
                            by_sea: s.by_sea,
                            drawn: s.drawn,
                            via: s.via.concat(),
                            note: s.note,
                        })
                        .collect(),
                })
                .collect(),
        }
        .send_signal_to_dart();
    }
}

pub async fn get_bible_events(bible: SharedBible) {
    let receiver = GetBibleEvents::get_dart_signal_receiver();
    while let Some(signal_pack) = receiver.recv().await {
        let req = signal_pack.message;
        debug_print!("{:?}", req);
        let (events, sequences) = {
            let bible = lock(&bible);
            let events = bible.bible_events().unwrap_or_else(|e| {
                debug_print!("get_bible_events error: {:?}", e);
                Vec::new()
            });
            let sequences = bible.event_sequences().unwrap_or_else(|e| {
                debug_print!("event_sequences error: {:?}", e);
                Vec::new()
            });
            (events, sequences)
        };
        BibleEvents {
            request_id: req.request_id,
            events: events.into_iter().map(bible_event_entry).collect(),
            sequences: sequences
                .into_iter()
                .map(|s| crate::signals::EventSequenceEntry {
                    key: s.key,
                    title: s.title,
                    note: s.note,
                    expands: s.expands,
                    events: s.events,
                    edges: s
                        .edges
                        .into_iter()
                        .map(|e| crate::signals::SequenceEdgeEntry {
                            before: e.before,
                            after: e.after,
                            bases: e.bases,
                        })
                        .collect(),
                    groupings: s
                        .groupings
                        .into_iter()
                        .map(|g| crate::signals::SequenceGroupingEntry {
                            key: g.key,
                            title: g.title,
                            note: g.note,
                            groups: g
                                .groups
                                .into_iter()
                                .map(|g| crate::signals::SequenceGroupEntry {
                                    title: g.title,
                                    note: g.note,
                                    parent: g.parent,
                                    events: g.events,
                                })
                                .collect(),
                        })
                        .collect(),
                    milestones: s
                        .milestones
                        .into_iter()
                        .map(|m| crate::signals::SequenceMilestoneEntry {
                            event: m.event,
                            feast: m.feast,
                            label: m.label,
                            book: m.book,
                            chapter: m.chapter,
                            verse: m.verse,
                        })
                        .collect(),
                    set_aside: s
                        .set_aside
                        .into_iter()
                        .map(|a| crate::signals::SequenceSetAsideEntry {
                            basis: a.basis,
                            why: a.why,
                            events: a.events,
                        })
                        .collect(),
                    details: s
                        .details
                        .into_iter()
                        .map(|d| crate::signals::SequenceEventDetailsEntry {
                            tracks: d.tracks,
                            event: d.event,
                            kinds: d.kinds,
                            region: d.region,
                            places: d
                                .places
                                .into_iter()
                                .map(|p| crate::signals::SequencePlaceEntry {
                                    place: name_summary_entry(p.place),
                                    label: p.label,
                                    location: place_location_entry(p.location),
                                })
                                .collect(),
                        })
                        .collect(),
                })
                .collect(),
        }
        .send_signal_to_dart();
    }
}

/// A core syntax tree as the signals carry it: its nodes in pre-order, each
/// naming its parent by index.
fn syntax_nodes(tree: haqor_core::syntax::SyntaxNode) -> Vec<SyntaxNodeEntry> {
    fn walk(node: haqor_core::syntax::SyntaxNode, parent: i32, out: &mut Vec<SyntaxNodeEntry>) {
        let index = out.len() as i32;
        let (position, part) = match node.word {
            Some(word) => (i32::from(word.position), word.part),
            None => (-1, None),
        };
        let (part_text, part_gloss) = part.map_or_else(Default::default, |p| (p.text, p.gloss));
        out.push(SyntaxNodeEntry {
            parent,
            kind: node.class,
            role: node.role,
            position,
            part_text,
            part_gloss,
        });
        for child in node.children {
            walk(child, index, out);
        }
    }
    let mut out = Vec::new();
    walk(tree, -1, &mut out);
    out
}

pub async fn get_syntax_trees(bible: SharedBible) {
    let receiver = GetSyntaxTrees::get_dart_signal_receiver();
    while let Some(signal_pack) = receiver.recv().await {
        let req = signal_pack.message;
        debug_print!("{:?}", req);
        let trees = lock(&bible)
            .chapter_syntax_trees(req.book, req.chapter)
            .unwrap_or_else(|e| {
                debug_print!("get_syntax_trees error: {:?}", e);
                Vec::new()
            });
        let wanted = |verse: u8| {
            (req.first_verse == 0 || verse >= req.first_verse)
                && (req.last_verse == 0 || verse <= req.last_verse)
        };
        SyntaxTrees {
            request_id: req.request_id,
            book: req.book,
            chapter: req.chapter,
            verses: trees
                .into_iter()
                .filter(|(verse, _)| wanted(*verse))
                .map(|(verse, tree)| VerseSyntaxEntry {
                    verse,
                    nodes: syntax_nodes(tree),
                })
                .collect(),
        }
        .send_signal_to_dart();
    }
}

/// A verse's core translation spans as the signals carry them.
fn translation_spans(
    spans: Vec<haqor_core::translation::TranslationSpan>,
) -> Vec<TranslationSpanEntry> {
    spans
        .into_iter()
        .map(|span| TranslationSpanEntry {
            text: span.text,
            supplied: span.supplied,
            words: span
                .words
                .into_iter()
                .map(|w| TranslationWordEntry {
                    chapter: w.chapter,
                    verse: w.verse,
                    position: w.position,
                })
                .collect(),
        })
        .collect()
}

/// An entry of Abbott-Smith or Thayer as the Lexicon tab renders an entry.
fn greek_lexicon_summary(e: haqor_core::greek::GreekLexiconEntry) -> BdbSummary {
    BdbSummary {
        headword: e.headword,
        gloss: e.gloss,
        content_json: e.body,
        pos_category: String::new(),
        source: e.source,
    }
}

/// A word of the Greek text found by its dictionary form, for one asked for
/// by no place in it (a bookmarked word): the first spelled as [`word`] is,
/// or with no spelling given, or none so spelled, the first of all.
fn greek_word_by_lemma(
    bible: &Bible,
    lemma: &str,
    word: &str,
) -> Option<haqor_core::greek::GreekWord> {
    // Letters alone: the text carries the punctuation after a word.
    let letters = |s: &str| -> String {
        s.chars()
            .filter(|c| c.is_alphabetic())
            .flat_map(char::to_lowercase)
            .collect()
    };
    let wanted = letters(word);
    let occurrences = bible.greek_lemma_occurrences(lemma).ok()?;
    let first = occurrences.first().copied()?;
    let at = |o: haqor_core::greek::GreekOccurrence| {
        bible
            .greek_word_at(o.book, o.chapter, o.verse, o.position)
            .ok()
            .flatten()
    };
    if !wanted.is_empty() {
        let mut chapter: Option<((u8, u8), Vec<haqor_core::greek::GreekVerse>)> = None;
        for o in &occurrences {
            if chapter.as_ref().map(|(key, _)| *key) != Some((o.book, o.chapter)) {
                let verses = bible.greek_chapter(o.book, o.chapter).ok()?;
                chapter = Some(((o.book, o.chapter), verses));
            }
            let found = chapter.as_ref().and_then(|(_, verses)| {
                verses
                    .iter()
                    .find(|v| v.verse == o.verse)
                    .and_then(|v| v.words.iter().find(|w| w.position == o.position))
            });
            if let Some(w) = found.filter(|w| letters(&w.text) == wanted) {
                return Some(w.clone());
            }
        }
    }
    at(first)
}

/// A word of the Greek New Testament: its tags, the person or place it
/// names, the root it is read under with the dictionary forms built on it and
/// their lexicon entries, and every word of the TR built on that root.
pub async fn get_greek_word(bible: SharedBible) {
    let receiver = GetGreekWord::get_dart_signal_receiver();
    while let Some(signal_pack) = receiver.recv().await {
        let req = signal_pack.message;
        debug_print!("{:?}", req);
        let bible = lock(&bible);
        let word = bible
            .greek_word_at(req.book, req.chapter, req.verse, req.position)
            .unwrap_or_else(|e| {
                debug_print!("get_greek_word error: {:?}", e);
                None
            })
            .or_else(|| greek_word_by_lemma(&bible, &req.lemma, &req.word));
        let Some(word) = word else {
            GreekWordInfo {
                request_id: req.request_id,
                found: false,
                word: String::new(),
                lemma: String::new(),
                gloss: String::new(),
                english: String::new(),
                grammar: String::new(),
                grammar_description: String::new(),
                name: None,
                root: String::new(),
                roots: Vec::new(),
                lexemes: Vec::new(),
                occurrences: Vec::new(),
                parses: Vec::new(),
                syriac_equivalents: Vec::new(),
            }
            .send_signal_to_dart();
            continue;
        };
        let name = word
            .name
            .and_then(|id| bible.name_entity(id).ok().flatten())
            .map(|entity| name_summary_entry(entity.summary));
        let roots = bible.greek_roots(&word.lemma).unwrap_or_default();
        let root = roots
            .iter()
            .find(|r| **r == req.root)
            .or(roots.first())
            .cloned()
            .unwrap_or_default();
        let entries = |lemma: &str| -> Vec<BdbSummary> {
            bible
                .greek_lexicon_entries(lemma)
                .unwrap_or_default()
                .into_iter()
                .map(greek_lexicon_summary)
                .collect()
        };
        let mut lexemes: Vec<GreekLexemeEntry> = bible
            .greek_root_lemmas(&root)
            .unwrap_or_default()
            .into_iter()
            .map(|l| GreekLexemeEntry {
                is_current: l.lemma == word.lemma,
                entries: entries(&l.lemma),
                lemma: l.lemma,
                gloss: l.gloss,
                occurrences: l.occurrences,
            })
            .collect();
        let occurrence = |o: haqor_core::greek::GreekOccurrence, lemma: String, grammar: String| {
            GreekOccurrenceEntry {
                book: o.book,
                chapter: o.chapter,
                verse: o.verse,
                position: o.position,
                lemma,
                grammar,
            }
        };
        let occurrences: Vec<GreekOccurrenceEntry> = if lexemes.is_empty() {
            // A database without roots: the word's own dictionary form.
            let own = bible
                .greek_lemma_occurrences(&word.lemma)
                .unwrap_or_default();
            lexemes.push(GreekLexemeEntry {
                lemma: word.lemma.clone(),
                gloss: word.gloss.clone(),
                occurrences: own.len() as u32,
                is_current: true,
                entries: entries(&word.lemma),
            });
            own.into_iter()
                .map(|o| occurrence(o, word.lemma.clone(), String::new()))
                .collect()
        } else {
            bible
                .greek_root_occurrences(&root)
                .unwrap_or_default()
                .into_iter()
                .map(|o| occurrence(o.occurrence, o.lemma, o.grammar))
                .collect()
        };
        // Each grammar code in its parts, once, for the occurrence filter.
        let mut codes: Vec<&str> = occurrences
            .iter()
            .map(|o| o.grammar.as_str())
            .chain([word.grammar.as_str()])
            .filter(|code| !code.is_empty())
            .collect();
        codes.sort_unstable();
        codes.dedup();
        let parses: Vec<GreekParseEntry> = codes
            .into_iter()
            .map(|code| {
                let p = haqor_core::greek::parse_grammar(code);
                GreekParseEntry {
                    code: code.to_string(),
                    part_of_speech: p.part_of_speech,
                    tense: p.tense,
                    voice: p.voice,
                    mood: p.mood,
                    grammatical_case: p.case,
                    person: p.person,
                    number: p.number,
                    gender: p.gender,
                }
            })
            .collect();
        let syriac_equivalents = bible
            .syriac_equivalents(&word.lemma)
            .unwrap_or_default()
            .into_iter()
            .map(|e| SyriacEquivalentEntry {
                lexeme_syriac: haqor_core::transliterate::hebrew_to_syriac(&e.lexeme),
                lexeme: e.lexeme,
                meaning: e.meaning,
                word: e.word,
                links: e.links,
            })
            .collect();
        GreekWordInfo {
            request_id: req.request_id,
            found: true,
            grammar_description: haqor_core::greek::describe_grammar(&word.grammar),
            word: word.text,
            lemma: word.lemma,
            gloss: word.gloss,
            english: word.english,
            grammar: word.grammar,
            name,
            root,
            roots,
            lexemes,
            occurrences,
            parses,
            syriac_equivalents,
        }
        .send_signal_to_dart();
    }
}

pub async fn get_chapter_translation(bible: SharedBible) {
    let receiver = GetChapterTranslation::get_dart_signal_receiver();
    while let Some(signal_pack) = receiver.recv().await {
        let req = signal_pack.message;
        debug_print!("{:?}", req);
        let bible = lock(&bible);
        let verses = if req.greek {
            bible.greek_chapter_translation(req.book, req.chapter)
        } else {
            bible.chapter_translation(req.book, req.chapter)
        };
        let verses = verses.unwrap_or_else(|e| {
            debug_print!("get_chapter_translation error: {:?}", e);
            Vec::new()
        });
        ChapterTranslation {
            request_id: req.request_id,
            book: req.book,
            chapter: req.chapter,
            verses: verses
                .into_iter()
                .map(|(verse, spans)| VerseTranslationEntry {
                    verse,
                    spans: translation_spans(spans),
                })
                .collect(),
        }
        .send_signal_to_dart();
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_name_has_its_greek_words_beside_the_peshittas() -> anyhow::Result<()> {
        let dir = std::path::Path::new(env!("CARGO_MANIFEST_DIR")).join("../../assets/db");
        if !dir.join("haqor.db").exists() {
            return Ok(());
        }
        let bible = Bible::open(&dir)?;
        let words = bible.greek_verse_words(40, 1, 2)?;
        let Some(isaac) = words.iter().find_map(|w| {
            (w.text.starts_with("Ἰσαάκ") || w.text.starts_with("Ἰσαὰκ"))
                .then_some(w.name)
                .flatten()
        }) else {
            return Ok(());
        };
        let verses = name_verse_entries(&bible, isaac);
        let at = |book, chapter, verse| {
            verses
                .iter()
                .find(|v| (v.book, v.chapter, v.verse) == (book, chapter, verse))
        };
        assert_eq!(
            at(40, 1, 2).map(|v| v.greek_positions.as_slice()),
            Some([3, 4].as_slice())
        );
        // The Greek adds no verse, and the Hebrew Bible has none of it.
        let mut known: HashSet<_> = bible
            .name_occurrences(isaac)?
            .into_iter()
            .map(|w| (w.book, w.chapter, w.verse))
            .collect();
        known.extend(
            bible
                .name_verses(isaac)?
                .into_iter()
                .map(|v| (v.book, v.chapter, v.verse)),
        );
        assert_eq!(verses.len(), known.len());
        assert!(
            verses
                .iter()
                .all(|v| v.book >= 40 || v.greek_positions.is_empty())
        );
        Ok(())
    }

    #[test]
    fn occurrence_lexemes_span_both_testaments() -> anyhow::Result<()> {
        let dir = std::path::Path::new(env!("CARGO_MANIFEST_DIR")).join("../../assets/db");
        if !dir.join("haqor.db").exists() {
            return Ok(());
        }
        let bible = Bible::open(&dir)?;
        assert_eq!(
            bible.haqor_sense_at(1, 1, 1, 1)?,
            Some(("br2".into(), 0, "create".into()))
        );
        assert_eq!(
            haqor_word_labels(&bible, "br2", 0).unwrap().senses["create"],
            "create"
        );
        let tokens = to_signal_tokens(
            &bible,
            bible.root_occurrences(haqor_core::bible::RootRef::Hebrew("כתב"))?,
        );
        assert!(
            tokens.iter().any(|o| o.book < 40
                && o.haqor_word.starts_with("ktb:")
                && !o.haqor_label.is_empty())
        );
        assert!(tokens.iter().any(|o| o.book == 40
            && o.chapter == 1
            && o.verse == 1
            && o.position == 0
            && o.sense == "ktb:5:book"
            && o.sense_label == "book"
            && o.haqor_word == "ktb:5"
            && o.haqor_label.contains("כְּתָבָא")));
        Ok(())
    }

    #[test]
    fn dabar_has_no_extra_spelling_rows() -> anyhow::Result<()> {
        let dir = std::path::Path::new(env!("CARGO_MANIFEST_DIR")).join("../../assets/db");
        if !dir.join("haqor.db").exists() {
            return Ok(());
        }
        let bible = Bible::open(&dir)?;
        let tree = bible.hebrew_bdb_by_root("דבר")?;
        assert!(tree.iter().any(|e| e.key == "d.ai.ah"));
        assert!(tree.iter().any(|e| e.key == "haqor:dbr:8"));
        let (rows, article, _) =
            word_lexicon(&bible, "דבר", "דַּבֵּר", "", None, tree, Vec::new(), None);
        assert_eq!(article.as_ref().map(|a| a.id.as_str()), Some("dbr"));
        assert!(rows.is_empty());
        Ok(())
    }

    /// The word sheet shows a Peshitta name its own article, whether or not a
    /// person is tagged on the word.
    #[test]
    fn a_peshitta_name_shows_its_reviewed_article() -> anyhow::Result<()> {
        let dir = std::path::Path::new(env!("CARGO_MANIFEST_DIR")).join("../../assets/db");
        if !dir.join("haqor.db").exists() {
            return Ok(());
        }
        let bible = Bible::open(&dir)?;
        let request = |book, chapter, verse, position| GetWordInfo {
            request_id: 0,
            word: String::new(),
            syriac: true,
            bdb_id: None,
            book: Some(book),
            chapter: Some(chapter),
            verse: Some(verse),
            position: Some(position),
            root: None,
        };
        // Balaam (Rev 2:14); the word before him is no name.
        let balaam = reviewed_name(&bible, &request(66, 2, 14, 10));
        assert_eq!(balaam.map(|n| n.id).as_deref(), Some("bbeel3am5"));
        assert!(reviewed_name(&bible, &request(66, 2, 14, 9)).is_none());
        Ok(())
    }

    /// Each word of Kiriath-huzoth (Num 22:39) opens its own root's article,
    /// under the one name.
    #[test]
    fn the_words_of_a_compound_name_open_their_own_roots() -> anyhow::Result<()> {
        let dir = std::path::Path::new(env!("CARGO_MANIFEST_DIR")).join("../../assets/db");
        if !dir.join("haqor.db").exists() {
            return Ok(());
        }
        let bible = Bible::open(&dir)?;
        for (position, word, article) in [(5, "קִרְיַת", "qrh"), (6, "חֻצוֹת", "7w9")]
        {
            let at = Some((4, 22, 39, position));
            let info =
                hebrew_word_in_context(&bible, word, Some(4), Some(22), Some(39), Some(position))
                    .ok_or_else(|| anyhow::anyhow!("no reading of {word}"))?;
            let (_, entry, _) = word_lexicon(
                &bible,
                &info.root,
                word,
                "",
                None,
                Vec::new(),
                Vec::new(),
                at,
            );
            assert_eq!(entry.map(|e| e.id).as_deref(), Some(article));
            let name = bible.haqor_lexicon_name_at(4, 22, 39, position)?;
            assert_eq!(name.map(|(id, _)| id).as_deref(), Some("qireyat-7u9wot"));
        }
        Ok(())
    }

    /// A span keeps its text, its supplied mark and the words it renders,
    /// the main one first.
    #[test]
    fn translation_spans_carry_their_words() {
        let spans = haqor_core::translation::parse("[the heavens|4,3] {[was|5]}", 1, 1)
            .unwrap_or_else(|| panic!("unparsed"));
        let entries = translation_spans(spans);
        assert_eq!(entries[0].text, "the heavens");
        let words: Vec<(u8, u8, u16)> = entries[0]
            .words
            .iter()
            .map(|w| (w.chapter, w.verse, w.position))
            .collect();
        assert_eq!(words, [(1, 1, 4), (1, 1, 3)]);
        assert!(entries[1].words.is_empty());
        assert!(entries[2].supplied);
    }

    /// A tree travels in pre-order, each node naming its parent, with a part
    /// of a word carrying its own text and gloss.
    #[test]
    fn syntax_trees_flatten_in_pre_order() {
        let tree = haqor_core::syntax::parse("[ 0{וַ|and} [cl 0:v{יֹּאמֶר|said} [np:s 1]]]")
            .unwrap_or_else(|| panic!("unparsed"));
        let nodes = syntax_nodes(tree);
        let shape: Vec<(i32, &str, &str, i32)> = nodes
            .iter()
            .map(|n| (n.parent, n.kind.as_str(), n.role.as_str(), n.position))
            .collect();
        assert_eq!(
            shape,
            [
                (-1, "", "", -1),
                (0, "", "", 0),
                (0, "cl", "", -1),
                (2, "", "v", 0),
                (2, "np", "s", -1),
                (4, "", "", 1),
            ]
        );
        assert_eq!(nodes[1].part_text, "וַ");
        assert_eq!(nodes[3].part_gloss, "said");
        assert_eq!(nodes[5].part_text, "");
    }

    fn choice(root: &str, is_primary: bool) -> RootChoice {
        RootChoice {
            root: root.to_string(),
            gloss: String::new(),
            is_primary,
        }
    }

    #[test]
    fn a_requested_root_is_used_only_when_the_word_reads_under_it() {
        let options = [choice("אלה", true), choice("עזר", false)];
        assert_eq!(selected_root(Some("עזר"), &options, "אלה"), "עזר");
        // A root the word has no reading under, such as a previous word's,
        // falls back to the resolved one rather than scanning for it.
        assert_eq!(selected_root(Some("מלכ"), &options, "אלה"), "אלה");
        assert_eq!(selected_root(Some(""), &options, "אלה"), "אלה");
        assert_eq!(selected_root(None, &options, "אלה"), "אלה");
    }

    #[test]
    fn a_haqor_name_adds_its_other_roots_to_the_choices() {
        let root = |root: &str, gloss: &str| crate::signals::HaqorLexiconNameRoot {
            root: root.into(),
            entry_id: String::new(),
            gloss: gloss.into(),
        };
        let name = crate::signals::HaqorLexiconNameText {
            prose_roots: Vec::new(),
            id: "2ea7iyraam".into(),
            json: String::new(),
            verses: Vec::new(),
            uses: 0,
            roots: vec![root("רומ", "be high"), root("אחה", "brother")],
        };
        let roots = with_name_roots(vec![choice("רומ", true)], Some(&name));
        let shown: Vec<_> = roots
            .iter()
            .map(|r| (r.root.as_str(), r.gloss.as_str(), r.is_primary))
            .collect();
        assert_eq!(shown, [("רומ", "", true), ("אחה", "brother", false)]);
        assert_eq!(selected_root(Some("אחה"), &roots, "רומ"), "אחה");
    }
}

#[cfg(all(test, not(target_arch = "wasm32")))]
mod reader_tests {
    use super::*;
    use std::time::Instant;

    #[::tokio::test(flavor = "current_thread")]
    async fn a_slow_query_does_not_stall_the_runtime_thread() {
        let handle = Arc::new(Mutex::new(7u32));
        let started = Instant::now();
        let slow = tokio::spawn(run_blocking(handle.clone(), |n| {
            std::thread::sleep(Duration::from_millis(300));
            *n
        }));
        // Everything else that shares the thread keeps being served meanwhile.
        let mut ticks = 0;
        while started.elapsed() < Duration::from_millis(200) {
            ::tokio::time::sleep(Duration::from_millis(10)).await;
            ticks += 1;
        }
        assert!(ticks >= 10, "runtime thread was blocked: {ticks} ticks");
        assert_eq!(slow.await.ok(), Some(Ok(7)));
    }

    #[::tokio::test(flavor = "current_thread")]
    async fn a_panicking_query_is_an_error_and_the_handle_still_works() {
        let handle = Arc::new(Mutex::new(1u32));
        let failed = run_blocking(handle.clone(), |_| -> u32 { panic!("bad query") }).await;
        assert!(failed.is_err());
        assert_eq!(run_blocking(handle, |n| *n + 1).await, Ok(2));
    }
}

#[cfg(test)]
mod progress_snapshot_tests {
    use super::*;

    #[test]
    fn many_writes_make_one_snapshot() {
        assert!(!take_progress_dirty(), "nothing written yet");
        for _ in 0..20 {
            PROGRESS_DIRTY.store(true, Ordering::Release);
        }
        assert!(take_progress_dirty(), "the writes are sent once");
        assert!(!take_progress_dirty(), "and not again until one more");
    }
}
