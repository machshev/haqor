-- sqlite3 -readonly assets/db/haqor.db < scripts/audit-word-coverage.sql
-- Use reviewed occurrence links. A BDB spelling may have no dictionary link
-- even when every token with that spelling has an article.
.bail on
.headers on
CREATE TEMP TABLE links AS
SELECT 'OT' AS corpus,w.ref,w.position,i.entry_id,i.lexeme,i.review_word_id,i.sense_id
FROM word w LEFT JOIN word_info i ON i.info_id=w.info_id AND i.flags&4
UNION ALL
SELECT 'Peshitta',ref,ord,entry_id,lexeme,review_word_id,sense_id FROM nt_word;

CREATE TEMP TABLE articles AS
SELECT h.id,w.key AS lexeme,coalesce(w.value->>'word_id',w.key) AS word_id,
       w.value->>'lemma' AS lemma,w.value->>'gloss' AS gloss,w.value AS body
FROM haqor_lexicon h,json_each(h.json,'$.words') w
UNION ALL
SELECT id,0,0,json->>'name',coalesce(nullif(json->>'english',''),json->>'gloss'),NULL
FROM haqor_lexicon_name;
CREATE UNIQUE INDEX article_slot ON articles(id,lexeme);

CREATE TEMP VIEW gaps AS
SELECT l.* FROM links l
LEFT JOIN articles a ON a.id=l.entry_id AND a.lexeme=l.lexeme
LEFT JOIN haqor_dictionary d ON d.id=l.entry_id AND d.lexeme=l.lexeme
WHERE a.id IS NULL OR a.word_id IS NOT l.review_word_id
   OR coalesce(trim(a.lemma),'')='' OR coalesce(trim(a.gloss),'')=''
   OR coalesce(trim(d.gloss),'')='';

SELECT corpus,count(*) AS occurrences,
       (SELECT count(*) FROM gaps g WHERE g.corpus=l.corpus) AS missing
FROM links l GROUP BY corpus;
SELECT * FROM gaps;

-- Check sense references separately, including senses nested under stems.
WITH senses AS MATERIALIZED (
  SELECT DISTINCT a.id,a.lexeme,j.value AS sense_id
  FROM articles a,json_tree(a.body) j WHERE j.key='id'
)
SELECT l.corpus,l.ref>>16 AS book,(l.ref>>8)&255 AS chapter,l.ref&255 AS verse,
       l.position,l.entry_id,l.lexeme,l.sense_id AS unmatched_sense
FROM links l JOIN articles a ON a.id=l.entry_id AND a.lexeme=l.lexeme
LEFT JOIN senses s ON s.id=a.id AND s.lexeme=a.lexeme AND s.sense_id=l.sense_id
WHERE a.body IS NOT NULL AND l.sense_id IS NOT NULL AND s.id IS NULL;
