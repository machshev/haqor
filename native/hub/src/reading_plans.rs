//! Handlers for the reader's reading plans, which core keeps in the progress
//! database so that the progress sync carries them between devices (see
//! `haqor_core::reading_plans`).

use haqor_core::bible::Bible;
use haqor_core::reading_plans::ReadingPlan;
use rinf::{DartSignal, RustSignal, debug_print};

use crate::functions::{SharedBible, lock, now_epoch, persist_browser_progress};
use crate::signals::{
    AddReadingPlan, CompleteReadingChapter, GetReadingPlans, ImportReadingPlans,
    ReadingPlanChapter, ReadingPlanEntry, ReadingPlans, RemoveReadingPlan, SetReadingPlanNext,
};

pub fn send_reading_plans(bible: &Bible) {
    match bible.reading_plans() {
        Ok(plans) => ReadingPlans {
            ok: true,
            plans: plans
                .into_iter()
                .map(|plan| ReadingPlanEntry {
                    book: plan.book,
                    chapters: plan
                        .chapters
                        .into_iter()
                        .map(|(chapter, completed_epoch)| ReadingPlanChapter {
                            chapter,
                            completed_epoch,
                        })
                        .collect(),
                })
                .collect(),
        }
        .send_signal_to_dart(),
        Err(error) => {
            debug_print!("reading_plans error: {error:?}");
            ReadingPlans {
                ok: false,
                plans: Vec::new(),
            }
            .send_signal_to_dart();
        }
    }
}

/// Apply one change, then send the plans back so the reader shows what was
/// stored.
fn apply<E: std::fmt::Debug>(
    bible: &SharedBible,
    what: &str,
    change: impl FnOnce(&Bible) -> Result<(), E>,
) {
    let bible = lock(bible);
    match change(&bible) {
        Ok(()) => persist_browser_progress(&bible),
        Err(error) => debug_print!("{what} error: {error:?}"),
    }
    send_reading_plans(&bible);
}

pub async fn get_reading_plans(bible: SharedBible) {
    let receiver = GetReadingPlans::get_dart_signal_receiver();
    while receiver.recv().await.is_some() {
        send_reading_plans(&lock(&bible));
    }
}

pub async fn add_reading_plan(bible: SharedBible) {
    let receiver = AddReadingPlan::get_dart_signal_receiver();
    while let Some(pack) = receiver.recv().await {
        apply(&bible, "add_reading_plan", |b| {
            b.add_reading_plan(pack.message.book, now_epoch())
        });
    }
}

pub async fn remove_reading_plan(bible: SharedBible) {
    let receiver = RemoveReadingPlan::get_dart_signal_receiver();
    while let Some(pack) = receiver.recv().await {
        apply(&bible, "remove_reading_plan", |b| {
            b.remove_reading_plan(pack.message.book, now_epoch())
        });
    }
}

pub async fn complete_reading_chapter(bible: SharedBible) {
    let receiver = CompleteReadingChapter::get_dart_signal_receiver();
    while let Some(pack) = receiver.recv().await {
        let m = pack.message;
        apply(&bible, "complete_reading_chapter", |b| {
            b.complete_reading_chapter(m.book, m.chapter, m.completed_epoch, now_epoch())
        });
    }
}

pub async fn set_reading_plan_next(bible: SharedBible) {
    let receiver = SetReadingPlanNext::get_dart_signal_receiver();
    while let Some(pack) = receiver.recv().await {
        let m = pack.message;
        apply(&bible, "set_reading_plan_next", |b| {
            b.set_reading_plan_next(m.book, m.next_chapter, now_epoch())
        });
    }
}

pub async fn import_reading_plans(bible: SharedBible) {
    let receiver = ImportReadingPlans::get_dart_signal_receiver();
    while let Some(pack) = receiver.recv().await {
        let plans: Vec<ReadingPlan> = pack
            .message
            .plans
            .into_iter()
            .map(|plan| ReadingPlan {
                book: plan.book,
                chapters: plan
                    .chapters
                    .into_iter()
                    .map(|c| (c.chapter, c.completed_epoch))
                    .collect(),
            })
            .collect();
        apply(&bible, "import_reading_plans", |b| {
            b.import_reading_plans(&plans, now_epoch())
        });
    }
}
