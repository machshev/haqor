//! Handler for Haqor's games (see `haqor_core::games`): the quiz questions
//! and riddles, sent whole; the app plays them.

use haqor_core::bible::VerseSpan;
use rinf::{DartSignal, RustSignal, debug_print};

use crate::functions::{SharedBible, lock};
use crate::signals::{
    GameCategoryEntry, GameGradeEntry, GameVerseEntry, Games, GetGames, PassageSpan, QuizQuestionEntry,
    RiddleClueEntry, RiddleEntry,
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
            quiz: games
                .quiz
                .into_iter()
                .map(|q| QuizQuestionEntry {
                    key: q.key,
                    grade: q.grade,
                    category: q.category,
                    question: q.question,
                    answer: q.answer,
                    wrong: q.wrong,
                    refs: passages(q.refs),
                    note: q.note,
                })
                .collect(),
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
        }
        .send_signal_to_dart();
    }
}
