# IPA recordings

These are recordings of the International Phonetic Alphabet sounds, taken from
Wikimedia Commons and converted to mono MP3 (silence trimmed, loudness
normalised). The pronunciation page plays them.

- Consonants (and the glottal stop): recorded by Peter Isotalo
  (User:Karmosin), each sound between two [a]s.
- Vowels: recorded by Denelson83.
- The voiceless lateral fricative (older ś): recorded by tFighterPilot.

All are licensed under the Creative Commons Attribution-ShareAlike 3.0
licence (https://creativecommons.org/licenses/by-sa/3.0/), migrated from the
GFDL.

| File | Source |
| --- | --- |
| `alveolar_lateral_approximant.mp3` | https://commons.wikimedia.org/wiki/File:Alveolar_lateral_approximant.ogg |
| `alveolar_nasal.mp3` | https://commons.wikimedia.org/wiki/File:Alveolar_nasal.ogg |
| `alveolar_trill.mp3` | https://commons.wikimedia.org/wiki/File:Alveolar_trill.ogg |
| `bilabial_nasal.mp3` | https://commons.wikimedia.org/wiki/File:Bilabial_nasal.ogg |
| `close_back_rounded_vowel.mp3` | https://commons.wikimedia.org/wiki/File:Close_back_rounded_vowel.ogg |
| `close_front_unrounded_vowel.mp3` | https://commons.wikimedia.org/wiki/File:Close_front_unrounded_vowel.ogg |
| `closemid_back_rounded_vowel.mp3` | https://commons.wikimedia.org/wiki/File:Close-mid_back_rounded_vowel.ogg |
| `closemid_front_unrounded_vowel.mp3` | https://commons.wikimedia.org/wiki/File:Close-mid_front_unrounded_vowel.ogg |
| `glottal_stop.mp3` | https://commons.wikimedia.org/wiki/File:Glottal_stop.ogg |
| `midcentral_vowel.mp3` | https://commons.wikimedia.org/wiki/File:Mid-central_vowel.ogg |
| `open_front_unrounded_vowel.mp3` | https://commons.wikimedia.org/wiki/File:Open_front_unrounded_vowel.ogg |
| `openmid_back_rounded_vowel.mp3` | https://commons.wikimedia.org/wiki/File:Open-mid_back_rounded_vowel.ogg |
| `openmid_front_unrounded_vowel.mp3` | https://commons.wikimedia.org/wiki/File:Open-mid_front_unrounded_vowel.ogg |
| `palatal_approximant.mp3` | https://commons.wikimedia.org/wiki/File:Palatal_approximant.ogg |
| `voiced_alveolar_fricative.mp3` | https://commons.wikimedia.org/wiki/File:Voiced_alveolar_fricative.ogg |
| `voiced_alveolar_plosive.mp3` | https://commons.wikimedia.org/wiki/File:Voiced_alveolar_plosive.ogg |
| `voiced_bilabial_fricative.mp3` | https://commons.wikimedia.org/wiki/File:Voiced_bilabial_fricative.ogg |
| `voiced_bilabial_plosive.mp3` | https://commons.wikimedia.org/wiki/File:Voiced_bilabial_plosive.ogg |
| `voiced_dental_fricative.mp3` | https://commons.wikimedia.org/wiki/File:Voiced_dental_fricative.ogg |
| `voiced_labiodental_fricative.mp3` | https://commons.wikimedia.org/wiki/File:Voiced_labiodental_fricative.ogg |
| `voiced_labiovelar_approximant.mp3` | https://commons.wikimedia.org/wiki/File:Voiced_labio-velar_approximant.ogg |
| `voiced_pharyngeal_fricative.mp3` | https://commons.wikimedia.org/wiki/File:Voiced_pharyngeal_fricative.ogg |
| `voiced_uvular_fricative.mp3` | https://commons.wikimedia.org/wiki/File:Voiced_uvular_fricative.ogg |
| `voiced_velar_fricative.mp3` | https://commons.wikimedia.org/wiki/File:Voiced_velar_fricative.ogg |
| `voiced_velar_plosive.mp3` | https://commons.wikimedia.org/wiki/File:Voiced_velar_plosive.ogg |
| `voiceless_alveolar_lateral_fricative.mp3` | https://commons.wikimedia.org/wiki/File:Voiceless_alveolar_lateral_fricative.ogg |
| `voiceless_alveolar_plosive.mp3` | https://commons.wikimedia.org/wiki/File:Voiceless_alveolar_plosive.ogg |
| `voiceless_alveolar_sibilant_affricate.mp3` | https://commons.wikimedia.org/wiki/File:Voiceless_alveolar_sibilant_affricate.oga |
| `voiceless_alveolar_sibilant.mp3` | https://commons.wikimedia.org/wiki/File:Voiceless_alveolar_sibilant.ogg |
| `voiceless_bilabial_plosive.mp3` | https://commons.wikimedia.org/wiki/File:Voiceless_bilabial_plosive.ogg |
| `voiceless_dental_fricative.mp3` | https://commons.wikimedia.org/wiki/File:Voiceless_dental_fricative.ogg |
| `voiceless_glottal_fricative.mp3` | https://commons.wikimedia.org/wiki/File:Voiceless_glottal_fricative.ogg |
| `voiceless_labiodental_fricative.mp3` | https://commons.wikimedia.org/wiki/File:Voiceless_labiodental_fricative.ogg |
| `voiceless_pharyngeal_fricative.mp3` | https://commons.wikimedia.org/wiki/File:Voiceless_pharyngeal_fricative.ogg |
| `voiceless_postalveolar_fricative.mp3` | https://commons.wikimedia.org/wiki/File:Voiceless_postalveolar_fricative.ogg |
| `voiceless_uvular_fricative.mp3` | https://commons.wikimedia.org/wiki/File:Voiceless_uvular_fricative.ogg |
| `voiceless_uvular_plosive.mp3` | https://commons.wikimedia.org/wiki/File:Voiceless_uvular_plosive.ogg |
| `voiceless_velar_fricative.mp3` | https://commons.wikimedia.org/wiki/File:Voiceless_velar_fricative.ogg |
| `voiceless_velar_plosive.mp3` | https://commons.wikimedia.org/wiki/File:Voiceless_velar_plosive.ogg |

# Singing voice

`voice/singer.bin` holds spectra, not recordings: each Hebrew consonant with
each vowel, as said by the Piper voice `de_DE-thorsten-medium`
(https://huggingface.co/rhasspy/piper-voices). Its model card gives the licence
of its dataset, Thorsten-Voice by Thorsten Müller
(https://github.com/thorstenMueller/Thorsten-Voice), as CC0, and says it was
finetuned from the Flemish `rdh` voice, also CC0.
`tool/build-singing-voice.sh` makes the file.

The consonants of the older pronunciation (w, ḥ, ʿ, ṭ, ṣ, q and the soft ḡ, ḏ
and ṯ) are measured from the Piper voice `ar_JO-clartts-medium`, and altered to
fit the other speaker. Its model card gives its dataset, the Classical Arabic
Text-to-Speech Corpus (https://www.clartts.com/), as Creative Commons
Attribution 4.0 International (https://creativecommons.org/licenses/by/4.0/).
