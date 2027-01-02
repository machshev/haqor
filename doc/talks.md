# Talks: a study and a Markdown file as one

The sync button on the study panel (Linux and Windows) keeps a study's outline
and a Pandoc Markdown talk, as in a studies repository, in step. The file is
chosen once: a new one written from the outline, or one already written, which
is joined with it after showing the result.

| In the file | In the study |
| --- | --- |
| a heading | a group, or the summary or section heading it was made from |
| paragraphs under it | its notes |
| `**Lev 23:2-4** words` | a bookmarked passage and its note |
| `[קֹדֶשׁ]{lang=he dir=rtl} words` | a bookmarked word that has a note |
| front matter | kept as it is; edited in the file only |

Only in the app: words, links, names and elements without a note, timelines,
links to commentary, and anything unticked from *In the talk* in its menu. A
section heading deleted from the file is left out of the talk but stays in the
reader; a group deleted from it is deleted.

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
