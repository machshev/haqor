import 'service.dart';

// King James Version, from github.com/thiagobodruk/bible (json/en_kjv.json).
// Keep the narrative lead-in separate where a short reading starts mid-verse.
// The KJV has no quotation marks to identify these boundaries.
const _verses = <(int, int, int), (String, String)>{
  (40, 26, 26): (
    'And as they were eating, Jesus took bread, and blessed it, and brake it, and gave it to the disciples, and said, ',
    'Take, eat; this is my body.',
  ),
  (40, 26, 27): (
    'And he took the cup, and gave thanks, and gave it to them, saying, ',
    'Drink ye all of it;',
  ),
  (40, 26, 28): (
    '',
    'For this is my blood of the new testament, which is shed for many for the remission of sins.',
  ),
  (40, 26, 29): (
    '',
    'But I say unto you, I will not drink henceforth of this fruit of the vine, until that day when I drink it new with you in my Father’s kingdom.',
  ),
  (41, 14, 22): (
    'And as they did eat, Jesus took bread, and blessed, and brake it, and gave to them, and said, ',
    'Take, eat: this is my body.',
  ),
  (41, 14, 23): (
    '',
    'And he took the cup, and when he had given thanks, he gave it to them: and they all drank of it.',
  ),
  (41, 14, 24): (
    'And he said unto them, ',
    'This is my blood of the new testament, which is shed for many.',
  ),
  (41, 14, 25): (
    '',
    'Verily I say unto you, I will drink no more of the fruit of the vine, until that day that I drink it new in the kingdom of God.',
  ),
  (42, 22, 14): (
    '',
    'And when the hour was come, he sat down, and the twelve apostles with him.',
  ),
  (42, 22, 15): (
    '',
    'And he said unto them, With desire I have desired to eat this passover with you before I suffer:',
  ),
  (42, 22, 16): (
    '',
    'For I say unto you, I will not any more eat thereof, until it be fulfilled in the kingdom of God.',
  ),
  (42, 22, 17): (
    '',
    'And he took the cup, and gave thanks, and said, Take this, and divide it among yourselves:',
  ),
  (42, 22, 18): (
    '',
    'For I say unto you, I will not drink of the fruit of the vine, until the kingdom of God shall come.',
  ),
  (42, 22, 19): (
    'And he took bread, and gave thanks, and brake it, and gave unto them, saying, ',
    'This is my body which is given for you: this do in remembrance of me.',
  ),
  (42, 22, 20): (
    'Likewise also the cup after supper, saying, ',
    'This cup is the new testament in my blood, which is shed for you.',
  ),
  (46, 10, 16): (
    '',
    'The cup of blessing which we bless, is it not the communion of the blood of Christ? The bread which we break, is it not the communion of the body of Christ?',
  ),
  (46, 10, 17): (
    '',
    'For we being many are one bread, and one body: for we are all partakers of that one bread.',
  ),
  (46, 11, 23): (
    '',
    'For I have received of the Lord that which also I delivered unto you, That the Lord Jesus the same night in which he was betrayed took bread:',
  ),
  (46, 11, 24): (
    'And when he had given thanks, he brake it, and said, ',
    'Take, eat: this is my body, which is broken for you: this do in remembrance of me.',
  ),
  (46, 11, 25): (
    'After the same manner also he took the cup, when he had supped, saying, ',
    'This cup is the new testament in my blood: this do ye, as oft as ye drink it, in remembrance of me.',
  ),
  (46, 11, 26): (
    '',
    'For as often as ye eat this bread, and drink this cup, ye do shew the Lord’s death till he come.',
  ),
  (46, 11, 27): (
    '',
    'Wherefore whosoever shall eat this bread, and drink this cup of the Lord, unworthily, shall be guilty of the body and blood of the Lord.',
  ),
  (46, 11, 28): (
    '',
    'But let a man examine himself, and so let him eat of that bread, and drink of that cup.',
  ),
  (46, 11, 29): (
    '',
    'For he that eateth and drinketh unworthily, eateth and drinketh damnation to himself, not discerning the Lord’s body.',
  ),
};

List<String> kjvLines(MemorialRange passage) {
  final lines = <String>[];
  for (var v = passage.first; v <= passage.last; v++) {
    final (lead, text) = _verses[(passage.book, passage.chapter, v)]!;
    lines.add(passage.wordsOnly ? text : lead + text);
  }
  return lines;
}
