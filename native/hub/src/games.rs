//! Handler for Haqor's games (see `haqor_core::games`): the quiz questions
//! and riddles, sent whole; the app plays them.

use haqor_core::bible::VerseSpan;
use haqor_core::names::PlaceShape;
use rinf::{DartSignal, RustSignal, debug_print};

use crate::functions::{SharedBible, lock};
use crate::signals::{
    FamilyQuestionEntry, GameCategoryEntry, GameEventEntry, GameGradeEntry, GamePlaceEntry,
    GamePromiseEntry, GameVerseEntry, Games, GetGames, PassageSpan, QuizQuestionEntry,
    RiddleClueEntry, RiddleEntry, SayingEntry,
};

fn passage(span: VerseSpan) -> PassageSpan {
    PassageSpan {
        book: span.first.book,
        chapter: span.first.chapter,
        verse: span.first.verse,
        last_chapter: span.last.chapter,
        last_verse: span.last.verse,
    }
}

fn passages(spans: Vec<VerseSpan>) -> Vec<PassageSpan> {
    spans.into_iter().map(passage).collect()
}

fn quiz_entry(q: haqor_core::games::QuizQuestion) -> QuizQuestionEntry {
    QuizQuestionEntry {
        key: q.key,
        grade: q.grade,
        category: q.category,
        question: q.question,
        answer: q.answer,
        wrong: q.wrong,
        refs: passages(q.refs),
        note: q.note,
        book: q.book,
        chapter: q.chapter,
        signed_off: q.signed_off,
    }
}

pub async fn get_games(bible: SharedBible) {
    let receiver = GetGames::get_dart_signal_receiver();
    while let Some(signal_pack) = receiver.recv().await {
        let req = signal_pack.message;
        debug_print!("{:?}", req);
        let games = lock(&bible).games().unwrap_or_else(|e| {
            debug_print!("get_games error: {e:?}");
            Default::default()
        });
        Games {
            request_id: req.request_id,
            grades: games
                .grades
                .into_iter()
                .map(|g| GameGradeEntry {
                    key: g.key,
                    title: g.title,
                    ages: g.ages,
                })
                .collect(),
            categories: games
                .categories
                .into_iter()
                .map(|c| GameCategoryEntry {
                    key: c.key,
                    title: c.title,
                })
                .collect(),
            quiz: games.quiz.into_iter().map(quiz_entry).collect(),
            chapter_quiz: games.chapter_quiz.into_iter().map(quiz_entry).collect(),
            riddles: games
                .riddles
                .into_iter()
                .map(|r| RiddleEntry {
                    key: r.key,
                    grade: r.grade,
                    category: r.category,
                    kind: r.kind,
                    answer: r.answer,
                    wrong: r.wrong,
                    clues: r
                        .clues
                        .into_iter()
                        .map(|c| RiddleClueEntry {
                            text: c.text,
                            refs: passages(c.refs),
                        })
                        .collect(),
                    note: r.note,
                })
                .collect(),
            verses: games
                .verses
                .into_iter()
                .map(|v| GameVerseEntry {
                    grade: v.grade,
                    passage: passage(v.passage),
                })
                .collect(),
            events: games
                .events
                .into_iter()
                .map(|e| GameEventEntry {
                    key: e.key,
                    grade: e.grade,
                    text: e.text,
                    refs: passages(e.refs),
                })
                .collect(),
            places: games
                .places
                .into_iter()
                .map(|p| {
                    let flat = |parts: &[Vec<[f64; 2]>]| -> Vec<Vec<f64>> {
                        parts.iter().map(|part| part.concat()).collect()
                    };
                    let (area, line) = match &p.shape {
                        Some(PlaceShape::Area(parts)) => (flat(parts), Vec::new()),
                        Some(PlaceShape::Line(parts)) => (Vec::new(), flat(parts)),
                        None => (Vec::new(), Vec::new()),
                    };
                    GamePlaceEntry {
                        kind: p.kind,
                        area,
                        line,
                        key: p.key,
                        grade: p.grade,
                        question: p.question,
                        answer: p.answer,
                        place: p.place,
                        latitude: p.latitude,
                        longitude: p.longitude,
                        wrong: p.wrong,
                        refs: passages(p.refs),
                        note: p.note,
                    }
                })
                .collect(),
            family: games
                .family
                .into_iter()
                .map(|f| FamilyQuestionEntry {
                    key: f.key,
                    grade: f.grade,
                    person: f.person,
                    relation: f.relation,
                    answer: f.answer,
                    wrong: f.wrong,
                    refs: passages(f.refs),
                    note: f.note,
                })
                .collect(),
            sayings: games
                .sayings
                .into_iter()
                .map(|s| SayingEntry {
                    key: s.key,
                    grade: s.grade,
                    category: s.category,
                    quote: s.quote,
                    speaker: s.speaker,
                    wrong: s.wrong,
                    refs: passages(s.refs),
                    note: s.note,
                })
                .collect(),
            promises: games
                .promises
                .into_iter()
                .map(|p| GamePromiseEntry {
                    prophecy: p.prophecy,
                    title: p.title,
                    theme: p.theme,
                    passage: passage(p.passage),
                    fulfilment: passage(p.fulfilment),
                    kind: p.kind,
                })
                .collect(),
        }
        .send_signal_to_dart();
    }
}
