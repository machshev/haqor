[![CI](https://github.com/machshev/haqor/actions/workflows/ci.yml/badge.svg)](https://github.com/machshev/haqor/actions/workflows/ci.yml)

<!-- markdown-toc start - Don't edit this section. Run M-x markdown-toc-refresh-toc -->
**Table of Contents**

- [Haqor Bible study App](#haqor-bible-study-app)
- [Why the name Haqor?](#why-the-name-haqor)
- [Why yet another bible application?](#why-yet-another-bible-application)
    - [Original language study](#original-language-study)
    - [First class original language study](#first-class-original-language-study)
    - [All features on any device](#all-features-on-any-device)
    - [Cost for good quality original language study tools](#cost-for-good-quality-original-language-study-tools)
    - [Aramaic - Peshitta](#aramaic---peshitta)

<!-- markdown-toc end -->


# Haqor Bible study App

Original language study first Bible software that can be used on all devices - mobile, tablet, and
desktop.

# Installing

Prebuilt binaries for every release are on the
[releases page](https://github.com/machshev/haqor/releases).

| Platform | File | Notes |
|---|---|---|
| Android | `…-android-arm64-v8a.apk` | Most devices. Enable "install unknown apps", then open the APK. Use the universal `…-android.apk` if unsure. |
| Windows | `…-windows-x64.zip` | Unzip and run `haqor.exe`. Unsigned: SmartScreen will warn — "More info" → "Run anyway". |
| macOS | `…-macos-universal.dmg` | Not notarized: right-click the app → Open the first time (or `xattr -dr com.apple.quarantine /Applications/haqor.app`). |
| Linux | `…-linux-x64.tar.gz` | Unpack and run `./haqor`. Requires GTK 3, and GStreamer with its good plugins for sound. |
| iOS | `…-ios-unsigned.ipa` | Unsigned: sideload with [AltStore](https://altstore.io/) or Sideloadly using a free Apple ID (re-signs every 7 days). |

On x86_64 Linux with Nix, run `nix run github:machshev/haqor#haqor`, or
build the package from a checkout with `nix build .#haqor`. The package uses the
pinned GitHub release bundle, including its databases, and supplies GTK and
other runtime libraries. `nix run .#haqor` launches it from a checkout.

To update the package to the latest published stable release, run
`bash tool/update-nix-package.sh` from a checkout with `curl`, `jq`, `nix`, and
standard Unix tools available. An optional tag, for example `v0.9.4`, selects a
specific release. The script verifies the downloaded bundle against the release's
`SHA256SUMS` before updating `pkgs/haqor/release.json`; review and commit that file.

## Updating

Once a day Haqor asks GitHub whether a newer release has been published, and
offers it with an **Update** button (turn this off, or check by hand, under
Settings → App → Updates). On Android it downloads the APK for the device,
checks it against the release's `SHA256SUMS` and opens Android's installer;
the first time, Android asks you to allow Haqor to install apps. On Windows
and Linux it downloads and verifies the release, replaces its own files and
restarts, as long as it can write to the folder it was unpacked into; failing
that, and on macOS and iOS, it opens the download in the browser. Progress and
settings are kept. The web app updates itself, and the Nix package updates
with the flake.

Android users can also let [Obtainium](https://obtainium.imranr.dev/) track
`https://github.com/machshev/haqor` for background updates.

## Word clouds

The chapter words panel is also a web page of its own, at
<https://machshev.github.io/haqor/wordcloud/>: choose a book and a chapter, a
run of chapters or the whole book. The address keeps the choice, so a cloud can
be bookmarked or shared. To try it from a checkout, run
`tool/build-word-counts.sh` and then `flutter run -d chrome`, and open
`wordcloud/index.html` beside the app.

See [doc/RELEASING.md](doc/RELEASING.md) for how releases are built and signed.

# Why the name Haqor?

The name is taken from the word חֲקֹר ("search out") from proverbs 25, where it says:

  > It is the glory of Elohim to conceal a thing: but the honour of kings is to search out a
  > matter. (**Prov 25:2**)

This software is for people who are searching out the word of Yahweh for themselves. I am Christian
(Christadelphian) and like to spend time studying the bible in it's original languages.

# Why yet another bible application?

Haqor is in very early stages of development. So the following is to explain the vision in more
detail and provide a bit of a road-map of sorts.

## Original language study

There are many bible applications that are English language reading first bible applications and
focused on reading the bible via the many and varied English translations. The problem is that every
translation from one language to another is inevitably part interpretation as one language is not
directly equivalent to another.

Often these interpretations are okay and don't really impact the overall meaning. Other times depth
of meaning is lost or hidden, or even adds theological meaning that is not justified from the
original. For example choosing to transliterate (copy over the sounds of the original words)
"Devil" and "Satan", turning them into proper names and attaching new meaning to these new
words. Instead of translating (copy over the meaning using equivalent words) with phrases/words such
as "false accuser" and "adversary".

These are theological choices and not intrinsic to the original Hebrew/Greek/Aramaic
words. Personally I think these interpretation choices should be more transparent, which is
probably one of the biggest benefits of studying in the original languages directly. My hope is
that this software makes it easier to study the bible in it's original languages.

## First class original language study

Most bible software currently existing is designed primarily for reading the bible in the English
language. They often provide some bolt on tools to access the original languages, but they feel to
me more of a secondary consideration with poor integration. There is less software out there right
now (as I write this), aimed primarily at reading and studying the original language and works well
with my personal study style.

Often the original language resources are treated as just another "bible version" or "resource" on a
different window. You can link those windows and sometimes get them to scroll together to some
degree or another, however they are generally treated as separate entities. Logos for example allows
you to link windows by adding them to groups. But that's a lot of manual effort when I want to open
up five different passages, some in the *Old Testament* (OT) and others in the *New Testament* (NT)
and also have access to their corresponding original language texts. That requires manual linking
of 10 different windows to achieve something close to usable.

Haqor aims to make bible views that have seamless navigation between different passages in both
English and the original languages.

Another issue with existing bible software is that I've not yet come across one that will
automatically switch from Hebrew, to Greek or Aramaic if you go from the OT to the NT. So you could
follow a cross reference or want to jump from OT to NT and the linked original language window will
either go blank (as there is no text in resource for that verse) or remain in the previous OT
passage breaking the "link". It would be really nice if you didn't have to manually switch resource
or have both Hebrew and Greek resources "linked" in three open windows to get a "smooth" transition
between OT and NT passages.

Haqor should know what language is required given the verse location (OT or NT) and automatically
switch.

## All features on any device

At the moment I use a mix of resources because there isn't one single tool that does
everything. There are already lots of resources available, from physical books, websites, mobile
(android) apps like and-bible or logos, up to full desktop applications like bibletime and logos
bible software. All of these resources are invaluable, but one integrated solution across all devices
would be far better.

There isn't currently a bible tool that can work on desktop and mobile, with all the features
available on all platforms. There are good mobile solutions and good desktop solutions, but nothing
that does both mobile and Desktop. I use Android, but some of my friends use apple devices... and I
find I can't recommend the apps I use as they are not available on apple devices. With modern mobile
devices, there is more than enough processing power to support desktop features on a mobile
device. The only difference should be that the mobile has a smaller screen.

Logos bible study software is currently the closes thing I've seen to achieving this. However it's
clear they are building on legacy code bases and have a mobile version that is significantly
different to the desktop version in terms of features.

Haqor should be a single code base usable across all devices - mobile, tablet, desktop, and
potentially even a web based version. Until recently there wasn't really a solution that could
deliver on this, but now there is [flutter](https://flutter.dev/).

## Cost for good quality original language study tools

I strongly believe that access to basic study tools should be completely free. Everyone should have
free access to the text of the bible in all the original languages. It should be possible to access
all the public domain lexicons and glossaries without having to pay to use them in one particular
bible software tool.

Long gone are the days when we needed hand crafted concordances, and therefore reasonable payment
for the effort of those who spent many years of their lives curating these works e.g. the
concordance part of strongs (excluding the glosses) and englishman's. It's trivial to write software
to index and search bible texts now.

Companies like Logos have good searching capabilities, but charge fairly high costs for the
privilege. While other free solutions don't quite meet the standard of these paid solutions. Haqor
aims to provide high quality searching of bible for free.

Just to be clear, I'm a customer of Logos and have spent a lot of money on their resources. Under
the law of Moses, the Levites were paid to spend their time studying and teaching the
people. Something they couldn't do without that financial support. Logos provide many resources that
have resulted from the life work of many people, and I've no problem at all with them receiving
financial support for this effort. Logos also support a number of software developers with a salary,
so that the tool can exist, and they have reasonably chosen to charge for some of the software
features I personally think should be freely available... but that is their choice to make. I'm
intending to provide an alternative for the basic study features using what is freely available in
the pubic domain.

Where Logos excels is the vast number of resources, lexicons, grammars, commentaries, bible atlases,
apologetics works, and numerous books. All searchable and integrated with the the bible study
software. Haqor is not intending to even attempt to replace this, even if it were possible. At some
point it would be nice if Haqor would integrate with Logos in such a way that you could open a logos
resource search, or access one of the many paid for Lexicons (like DCH) in the logos bible software
by clicking a link in Haqor. Both working alongside each other complimenting each other.

## Aramaic - Peshitta

While opinions differ about how much significance to place on the Peshitta. Ranging from just
another early translation, to the belief that Jesus spoke Aramaic and that all or at least some of
the NT was originally given in Aramaic. Personally I'm currently of the opinion that Jesus used
Galilean Aramaic in his ministry and that at least some of the NT was likely originally recorded in
Aramaic (Syriac?) in Antioch, and translated to Greek.

The implications of this are significant, as if true, would mean both OT and NT were written in a
Semitic language and so word links back to the OT would be significantly easier using the shared
Semitic root words. Word links within the Hebrew text itself are one of the many reasons I am
confident the bible is not a man made fabrication. It fits together far too well for that, in my
view. I'd like to be able to study the Aramaic Peshitta with the same ease that I can with the
Hebrew. If nothing more than as an experiment tool to see how well it fits with the OT Hebrew and
help highlight any major differences between Peshitta and the Greek.

Support for the Peshitta in existing tools is not very good. There are some paid bible software
modules available, but these are based on resources that have been in the public domain for many
years and in my view should not be charged for. There is a really powerful website
[Dukhrana](https://www.dukhrana.com/peshitta/index.php) which provides the best bible study support
I've found for the Peshitta, but it's web based and therefore not available online.

Another issue is that the Peshitta is written in Syriac Aramaic, which has several alphabets. I'm
not familiar enough to be able to read those alphabets... but it's trivial to transliterate it into
Hebrew alphabet with no loss of meaning. This also means it's easier to see the shared Semitic root
of OT Hebrew words.

Haqor should provide the Peshitta text and allow changing the font, including to a Hebrew font.

## Using Rust Inside Flutter

This project leverages Flutter for GUI and Rust for the backend logic,
utilizing the capabilities of the
[Rinf](https://pub.dev/packages/rinf) framework.

To run and build this app, you need to have
[Flutter SDK](https://docs.flutter.dev/get-started/install)
and [Rust toolchain](https://www.rust-lang.org/tools/install)
installed on your system.
You can check that your system is ready with the commands below.
Note that all the Flutter subcomponents should be installed.

```shell
rustc --version
flutter doctor
```

You also need to have the CLI tool for Rinf ready.

```shell
cargo install rinf_cli
```

Signals sent between Dart and Rust are implemented using signal attributes.
If you've modified the signal structs, run the following command
to generate the corresponding Dart classes:

```shell
bash tool/generate-bindings.sh
```

This also patches Rinf's generated signed 64-bit codec to preserve the Rust
wire format on JavaScript, where `ByteData.getInt64` and `setInt64` are
unsupported. Use this wrapper whenever regenerating bindings.

Now you can run and build this app just like any other Flutter projects.

## Web PWA

The web build is installable and runs the same Rust core as the native apps.
Its approximately 40 MB corpus (about 15 MB compressed over the wire) is
cached by the service worker; the Rust WebAssembly module opens the bundled
database in memory and keeps learner progress in browser storage.

Build a deployable bundle from the development shell:

```shell
nix develop -c bash tool/build-web.sh
```

For local development, run these commands inside `nix develop`. Repeat the
first command after Rust or signal changes. Flutter copies the existing
Rust module from `web/pkg` without rebuilding it.

```shell
bash tool/build-web-hub.sh
flutter run -d chrome --release
```

Walkthroughs share the Rust wgpu renderer and WGSL shaders across native
and web builds. Native GPUs with ray queries use hardware acceleration.
WebGPU and other GPUs without ray queries trace rays through a bounding
volume hierarchy in the shader. Press T to toggle ray tracing and G to
switch between GPU and Dart. If the GPU is unavailable, including in
browsers without WebGPU, the walkthrough falls back to Dart.

If Chrome on Linux cannot find a WebGPU adapter, try enabling Vulkan
for the launch.

```shell
flutter run -d chrome --release --web-browser-flag=--enable-gpu \
  --web-browser-flag=--use-angle=vulkan --web-browser-flag=--enable-features=Vulkan
```

Verify the release bundle with Chrome and Node 24 before deploying:

```shell
node --test tool/test-web-bootstrap.mjs
node tool/test-web-runtime.mjs --webgpu
node tool/test-web-runtime.mjs --dart2js
```

The browser check uses a disposable profile and verifies startup, verse and
cross-reference replies, memorisation passages, and tutor statistics at the
same `/haqor/` base path used by GitHub Pages.

Deploy the contents of `build/web/` over HTTPS.

```shell
flutter run
```

For detailed instructions on writing Rust and Flutter together,
please refer to Rinf's [documentation](https://rinf.cunarist.com).

## Attribution

Haqor's bundled databases are curated from the sources below, several of which
carry attribution requirements. The same credits are shown in-app under
**About**, alongside the app and database versions. See the
[haqor-core README](../haqor-core/README.md#attribution) for how each source
feeds the generation pipeline.

**Hebrew Bible text** — the Unicode/XML Leningrad Codex (UXLC) from
[tanach.us](https://tanach.us), transcribed from the *Westminster Leningrad
Codex*, which is in the public domain.

**Hebrew lemmas and morphology** — the
[Open Scriptures Hebrew Bible](https://github.com/openscriptures/morphhb)
(morphhb), licensed CC BY 4.0.

**Hebrew lexicon** — the
[OSHB Hebrew Lexicon](https://github.com/openscriptures/HebrewLexicon):
*Brown-Driver-Briggs*, *Strong's Hebrew Dictionary* and the lexical index
bridging them, released CC BY 4.0 — credit the Open Scriptures Hebrew Bible
Project — over public-domain BDB and Strong's text.

**Greek New Testament** — the Textus Receptus (Scrivener 1894) from STEP
Bible's [TAGNT](https://github.com/STEPBible/STEPBible-Data) (Translators
Amalgamated Greek NT), data created by www.STEPBible.org based on work at
Tyndale House Cambridge, licensed CC BY 4.0, its English renderings based on
the Berean Study Bible; with dictionary forms and glosses for the readings
TAGNT gives as variants from STEP Bible's TBESG, also CC BY 4.0. Its words
are ordered and divided into verses as in Dr Maurice A. Robinson's
transcription of Scrivener's edition
([greektext-scrivener](https://github.com/byztxt/greektext-scrivener)), in
the public domain. Haqor chooses the TR's words from TAGNT's editions, keeps
TAGNT's punctuation only where the TR shares it, and replaces the Strong's
numbers with ids of its own.

**Greek lexicons** — G. Abbott-Smith, *A Manual Greek Lexicon of the New
Testament* (Scribner's, New York, 1922), in the public domain, as the
[Translatable Exegetical Tools project](https://github.com/translatable-exegetical-tools/Abbott-Smith)
marks it up; and J. H. Thayer, *A Greek-English Lexicon of the New
Testament* (1889), in the public domain, from a
[machine reading](https://github.com/nigelmsipa/thayers-greek-lexicon-dataset)
released under CC0, which has had a single reading pass and is not
proofread. Haqor reformats their entries, keys them to the TR's dictionary
forms, follows their derivations to each word's root, and writes "Yahweh"
for "Jehovah".

**Interlinear translations** — STEP Bible's
[TAHOT dataset](https://github.com/STEPBible/STEPBible-Data), licensed CC BY
4.0.

**People, places and word senses** — STEP Bible's TIPNR (Translators
Individualised Proper Names with all References) and the glosses and sense
divisions of its TBESH (Translators Brief lexicon of Extended Strongs for
Hebrew), from [STEPBible-Data](https://github.com/STEPBible/STEPBible-Data):
data created by www.STEPBible.org based on work at Tyndale House Cambridge,
licensed CC BY 4.0. Haqor removes the Strong's numbers from TIPNR's text and
does not use TBESH's definitions (the Online Bible's abridged BDB). The word
sheet's person and place pages and sense chips are drawn from them.

**Places on the map** — OpenBible.info's
[Bible Geocoding Data](https://github.com/openbibleinfo/Bible-Geocoding-Data),
licensed CC BY 4.0, with the ground its regions cover and the courses its
rivers run, over coastlines, lakes and rivers from
[Natural Earth](https://www.naturalearthdata.com/) (public domain) and hills
and valleys shaded from NASA's Shuttle Radar Topography Mission elevations
(public domain), by way of the
[Terrain Tiles](https://registry.opendata.aws/terrain-tiles/) open dataset:
coarse over all the lands of the Bible and finer over the Levant, the hills of
Israel and Midian, and Jerusalem, Shechem, Galilee and Jabal al-Lawz. Over
Israel and Transjordan the lakes, rivers and wadis, and wherever they are the
courses of the rivers and the outlines of the lakes and islands places are
mapped as, are OpenStreetMap's as OpenBible.info gathers them
(© OpenStreetMap contributors,
[ODbL 1.0](https://opendatacommons.org/licenses/odbl/)).
The shorelines at Elat and from Gaza to Beirut are generalised from
[ESA WorldCover 2021 v200](https://doi.org/10.5281/zenodo.7254221)
([CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)).
© ESA WorldCover project 2021 / Contains modified Copernicus Sentinel data
(2021) processed by ESA WorldCover consortium.
Haqor changes OpenBible.info's data for the exodus and the cities of the
plain, in place of its identifications: it places the crossing of the sea from
the Nuweiba beach into Midian and Mount Sinai at Jabal al-Lawz (after Ron Wyatt
and Lennart Möller), and Sodom, Gomorrah, Admah, Zeboiim and Zoar at Bab
edh-Dhra, Numeira, Feifa, Khanazir and es-Safi, with Lot's cave above es-Safi
(after Joel Kramer). haqor-core's `data/place_overrides.json` lists the
changes.

**Thematic cross references** — *The Treasury of Scripture Knowledge*
(Samuel Bagster & Sons, 1830s; commonly credited to R. A. Torrey), from the
data file published by [Just Verses](http://www.justverses.com/jv/app/downloadTSK.vm),
which describes its downloads as public domain biblical information. Its King
James verse numbers are re-numbered onto the Hebrew text.

**Bible timeline** — the events of
[Theographic Bible Metadata](https://github.com/robertrouse/theographic-bible-metadata),
licensed CC BY-SA 4.0: each event's year, how long it lasted, the verses
telling it and the people and places taking part. Its Old Testament dates are
Floyd Nolen Jones's (*The Chronology of the Old Testament*), from the creation
in 4004 BC, and those of Acts Todd Atwood's. Haqor corrects a few dates and
titles, re-numbers the verses onto the Hebrew text, finds the people and
places among STEP Bible's TIPNR records, and leaves Jesus out of the events
before his birth; haqor-core's `data/event_overrides.json` lists the changes.
The adapted events in `haqor.db` are shared under the same licence, CC BY-SA
4.0.

**Syntax trees** — MACULA Hebrew Linguistic Datasets, available at
https://github.com/Clear-Bible/macula-hebrew/, (C) 2022-2024 Biblica, Inc,
licensed CC BY 4.0: each verse's clauses, phrases and their roles (from the
Westminster Hebrew Syntax of the J. Alan Groves Center, CC BY 4.0), with
English glosses for parts of words from Cherith Analytics (CC BY 4.0). The
reader's Syntax view and syntax-role colouring are drawn from them.

**English translation** — adapted from the unfoldingWord Literal Text (ULT),
(C) unfoldingWord, licensed CC BY-SA 4.0, with its word alignment to the
unfoldingWord Hebrew Bible (CC BY-SA 4.0). Haqor files each English verse
under the Hebrew verse it renders, places the aligned words on its own Hebrew
text, and leaves out the ULT's footnotes and paragraphing. The original work
by unfoldingWord is available from
[unfoldingword.org/ult](https://www.unfoldingword.org/ult). The adapted text
in `haqor.db` is shared under the same licence, CC BY-SA 4.0. The reader's
English and side-by-side views show it.

**Syriac New Testament** — the text of the British and Foreign Bible Society's
edition, with lexical and morphological data from SEDRA:

> This work makes use of the Syriac Electronic Data Retrieval Archive (SEDRA)
> by George A. Kiraz, distributed by the Syriac Computing Institute.

SEDRA III's terms also ask that work using it cite:

> G. Kiraz, 'Automatic Concordance Generation of Syriac Texts', in *VI Symposium
> Syriacum 1992*, ed. R. Lavenant, Orientalia Christiana Analecta 247, Rome,
> 1994.

The reader renders SEDRA's Syriac in Unicode, in Syriac script and
transliterated into Hebrew letters. That script conversion is the only change:
the entries, morphology and text content are unmodified.

**Pronunciation recordings** — the IPA sound samples played on the
pronunciation page, from Wikimedia Commons: consonants recorded by Peter
Isotalo, the lateral ś by tFighterPilot, vowels by Denelson83, licensed
[CC BY-SA 3.0](https://creativecommons.org/licenses/by-sa/3.0/). Haqor
converts them to MP3, trimming silence and evening out the volume; the files
and their sources are listed in
[`assets/audio/ATTRIBUTION.md`](assets/audio/ATTRIBUTION.md).

**Singing voice** — the reader's singing player sings in a voice measured from
the [Thorsten-Voice](https://github.com/thorstenMueller/Thorsten-Voice) German
recordings of Thorsten Müller (CC0), by way of the Piper voice
[`de_DE-thorsten-medium`](https://huggingface.co/rhasspy/piper-voices/tree/main/de/de_DE/thorsten/medium).
`tool/build-singing-voice.sh` makes it.

## Licence

Haqor is free software, licensed under the GNU Affero General Public License,
version 3 or (at your option) any later version; see [LICENSE](LICENSE). Anyone
may use, share and change it, and anyone who distributes it, or runs a modified
version for others to use over a network, must offer them its source under the
same terms. The bundled data keeps its own licences, listed under
[Attribution](#attribution).
