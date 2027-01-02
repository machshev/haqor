# Talks: a study and a Markdown file as one

The sync button on the study panel (Linux and Windows) keeps a study's outline
and a Pandoc Markdown talk, as in a studies repository, in step. The file is
chosen once: a new one written from the outline, or one already written, which
is joined with it after showing the result.

| In the file | In the study |
| --- | --- |
| a heading | a group |
| `{verse="Lev 23:5"}` after it | a section heading at that verse |
| `{passage="Lev 23"}` after it | a passage summary |
| paragraphs under it | its notes |
| `**Lev 23:2-4** words` | a bookmarked passage and its note |
| `[קֹדֶשׁ]{lang=he dir=rtl} words` | a bookmarked word that has a note |
| front matter | kept as it is; edited in the file only |

**The file is the whole of the study.** What is not words is written where the
PDF does not show it, so that anyone given the file can open the same outline
with *Import a talk*, under *New study*:

```markdown
## Passover {verse="Lev 23:5"}

<!-- haqor word {"root":"פסח","surface":"פֶּסַח"} -->

[פֶּסַח]{lang=he dir=rtl} To pass over

<!-- haqor note -->

Another note, and not more of the one above.
```

| Comment | What it is |
| --- | --- |
| `word`, `link`, `name`, `element` | the bookmark, whose words if any come next |
| `passage`, `quoted` | a passage's colour, phrase or highlight, if not the usual |
| `timeline` | a timeline, with its events and all it holds |
| `commentary` | a link to commentary, with a copy of its text |
| `aside` | a heading unticked from *In the talk*, with all it holds |
| `note`, `more` | what follows is another note, or more of the item above |

A talk so begins as an outline of items and ends as headings and paragraphs: a
bookmark written into a sentence is no longer an item, and words and cross
references not used stay by, unprinted. They can be edited by hand: a comment
deleted deletes its item, and one that cannot be read is left alone. If all are
gone at once, something that did not know them took them out, and they are put
back. Not carried: whether highlights are shown, and an item standing after a
group or heading in the outline, which in the file comes before it.

A section heading deleted from the file is left out of the talk but stays in the
reader; a group deleted from it is deleted.

**Quoting a passage** (the book button over a note). As a paragraph it becomes an
item of its own, beside any bookmark of the same verses, and the note is parted
around it; it is not highlighted in the reader unless asked. Within a sentence it
is `[“a worm and no man”]{.verse}{Psa 22:6}`, in red as in the PDF. A passage only
named, as Lev 23:2, is written plainly. Every reference in a note opens its verse.

**Words in a sentence** (the *Insert a bookmarked word* button over a note), for
those with no Hebrew keyboard: any word bookmarked in the study, as it was read
but without accents, or its root. It is written as `[קֹדֶשׁ]{lang=he dir=rtl}`, which
the PDF sets in Hebrew type, and is no item of its own.

**Merging** (`lib/src/talk/`). Both sides are compared, paragraph by paragraph,
with the file as this device last synced it. What one side changed is taken;
what both changed is asked about. Neither side is written unless the study
then says exactly what the file will.

**Layout.** A note in the app is not wrapped, and a newline there breaks the
line; in the file lines are wrapped at 80 and a break is a backslash. A
paragraph not changed keeps the layout it had in the file.

The talk goes with the study to other devices, so it can be worked on from a
phone and synced to the file from the desktop. The file's place is each
device's own.
