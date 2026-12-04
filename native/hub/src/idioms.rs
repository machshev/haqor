//! Handler for the Old Testament idioms (see `haqor_core::bible::Idiom`).

use haqor_core::bible::{Idiom, IdiomFilter, IdiomOrder};
use rinf::{DartSignal, RustSignal, debug_print};

use crate::functions::{SharedBible, lock};
use crate::signals::{GetIdioms, IdiomEntry, IdiomOccurrenceEntry, Idioms};

/// A core idiom as the signals carry it.
fn entry(idiom: Idiom) -> IdiomEntry {
    IdiomEntry {
        id: idiom.id,
        expression: idiom.expression,
        occurrences: idiom
            .occurrences
            .into_iter()
            .map(|o| IdiomOccurrenceEntry {
                book: o.verse.book,
                chapter: o.verse.chapter,
                verse: o.verse.verse,
                hebrew: o.hebrew,
                meaning: o.meaning,
                positions: o.positions.into_iter().map(u32::from).collect(),
            })
            .collect(),
    }
}

pub async fn get_idioms(bible: SharedBible) {
    let receiver = GetIdioms::get_dart_signal_receiver();
    while let Some(signal_pack) = receiver.recv().await {
        let req = signal_pack.message;
        debug_print!("{:?}", req);
        let filter = IdiomFilter {
            query: req.query,
            book: (req.book > 0).then_some(req.book),
            order: if req.by_frequency {
                IdiomOrder::Frequency
            } else {
                IdiomOrder::Alphabetical
            },
        };
        let bible = lock(&bible);
        let (total, idioms) = match (
            bible.idiom_count(&filter),
            bible.idioms(&filter, req.limit, req.offset),
        ) {
            (Ok(total), Ok(idioms)) => (total, idioms),
            (count, page) => {
                debug_print!("get_idioms error: {:?} {:?}", count.err(), page.err());
                (0, Vec::new())
            }
        };
        Idioms {
            request_id: req.request_id,
            total,
            entries: idioms.into_iter().map(entry).collect(),
        }
        .send_signal_to_dart();
    }
}
