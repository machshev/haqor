//! Handler for singing a chapter by its accents (see `haqor_core::chant`).

use haqor_core::chant::{ChantSpeech, ChantSyllable, ChantVerse};
use rinf::{DartSignal, RustSignal, debug_print};

use crate::functions::{SharedBible, lock};
use crate::signals::{Chant, ChantNoteEntry, ChantSyllableEntry, ChantVerseEntry, GetChant};

fn syllable(s: ChantSyllable) -> ChantSyllableEntry {
    ChantSyllableEntry {
        word: s.word,
        text: s.text,
        onset: s.onset,
        vowel: s.vowel.to_string(),
        coda: s.coda,
        signs: s.signs.into_iter().map(|sign| sign as u8).collect(),
        ornate: s
            .ornate
            .into_iter()
            .map(|n| ChantNoteEntry {
                sign: n.sign as u8,
                offset: n.offset,
            })
            .collect(),
        stressed: s.stressed,
        light: s.light,
        pause: s.pause as u8,
        selah: s.selah,
        refrain: s.refrain,
    }
}

fn verse(v: ChantVerse) -> ChantVerseEntry {
    ChantVerseEntry {
        verse: v.verse,
        poetic: v.poetic,
        syllables: v.syllables.into_iter().map(syllable).collect(),
    }
}

pub async fn get_chant(bible: SharedBible) {
    let receiver = GetChant::get_dart_signal_receiver();
    while let Some(signal_pack) = receiver.recv().await {
        let req = signal_pack.message;
        debug_print!("{:?}", req);
        let speech = if req.old_sounds {
            ChantSpeech::Old
        } else {
            ChantSpeech::Modern
        };
        let verses = lock(&bible)
            .chapter_chant(req.book, req.chapter, req.final_silluq_only, speech)
            .unwrap_or_else(|e| {
                debug_print!("get_chant error: {e:?}");
                Vec::new()
            });
        Chant {
            request_id: req.request_id,
            verses: verses.into_iter().map(verse).collect(),
        }
        .send_signal_to_dart();
    }
}
