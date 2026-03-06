# storyalign
storyalign is a macOS command-line tool that combines an ebook with an audiobook to produce an enriched ebook containing audio narration. These enriched ebooks are sometimes called *read-aloud books*, *immersion reading*, *synchronized audio-ebooks*, *enriched epubs*, and more.

These enhanced books are ideal for people who like to switch between reading and listening, as a single app is used to both read and listen. This keeps your place within the book, regardless of the current reading/listening mode. 

storyalign is based on the storyteller-platform project available here: https://gitlab.com/storyteller-platform/storyteller. It extracts the core alignment functionality from that project into a standalone, native tool with minimal dependencies.

The core alignment engine is also available as a Swift package for embedding alignment into macOS and iOS apps.

## Requirements

- macOS on ARM (Apple Silicon)  
- DRM-free EPUB (version 2 or 3)
- DRM-free Audiobook (in M4B or MP3) format 


## Quickstart
Download the zip containing the binary with this command:

`curl -O -L https://codeberg.org/richwaters/StoryAlign/releases/download/latest/storyalign-macos-arm64.zip`

- unzip the downloaded file

- copy the storyalign binary to a directory in your PATH or run it in place with:

- storyalign \<epub file\> \<audiobook file\>

On first run, it will prompt for confirmation to download necessary model files, and then create a new epub with "\_narrated" appended to the basename of the input epub file. Subsequent runs will bypass the downloads.

      
## Source Installation

-  git clone https://codeberg.org/richwaters/StoryAlign
-  cd StoryAlign
-  make install

That places the binary into the bin subdirectory. From there, you can cp ./bin/storyalign into a
location in your PATH or run it in place.

## Usage

### Basic:
storyalign \<ebook\> \<audio-file\> \[\<audio-file\> ...\]

### Full:
storyalign \[--outfile=\<file\>\] \[--granularity=(sentence|phrase|segment|group|word)\[:\[\<expansion\>\]\]\] \[--audio-loader=(avfoundation|ffmpeg)\] \[--transcriber=(whisper|speechanalyzer)\] \[--transcription-cache=\<directory\>\] \[--log-level=(debug|info|timestamp|warn|error)\] \[--progress=(none|detailed|workflow|time)\] \[--concurrency=\<number\>\] \[--start-chapter=\<chapter (name|id)\>\] \[--end-chapter=\<chapter (name|id)\>\] \[--report=(none|score|stats|full|json)\] \[--session-dir=\<directory\>\] \[--stage=(epub|audio|transcribe|align|xml|export|report|all)\] \[--help\] \[--version\] \[--help-md\] \<ebook\> \<audio-file\> \[\<audio-file\> ...\]

Whisper Options:
\[--whisper-model=\<file\>\] \[--whisper-beam-size=\<number\>\] \[--whisper-dtw\]

SpeechAnalyzer Options:
\[--speechanalyzer-bias=(fast|standard)\] \[--speechanalyzer-locale=\<locale identifier\>\]

### Other:
storyalign --list-chapters \<ebook\>

─────

### Arguments:
\<ebook\>         The input ebook file in .epub format.

\<audio-file\>    One or more audio files. The preferred format is ".m4b", but ".mp3" or a single ".zip" file is also supported.

### Options:
**--outfile**=\<file\>  
Set the file in which to save the aligned book. Defaults to the name and
path of the input file with '\_narrated' appended to the basename of that
file.

**--granularity**=(sentence|phrase|segment|group|word)\[:\[\<expansion\>\]\] 
Sets the unit for the synchronized highlighting during narration. The
default is 'sentence', which creates the most accurate alignment and
fewest highlight updates. The 'phrase' option breaks the sentence into
smaller chunks for more frequent updates, so the highlight is less
likely to be left on the previous page while audio continues. The
'segment' option relies on the transcription engine to break up the text
within sentences. This behaves similarly to the 'phrase' option, but can
be more attuned to audio timing than the semantics used by the 'phrase'
option. The 'group' option moves the highlight with each word or small
group of words based on timing. This reduces the page-stuck time while
keeping things relatively smooth & accurate. The 'word' option moves the
highlight with each individual word. This option is the most prone to
misalignments.

The ':\[\<expansion\>\]' suffix on the granularity can be used to keep
played units highlighted while playback advances to the next unit. The
default is 'sentence'. A common use would be '--granularity=word:',
which would expand the highlight with each word played in the sentence
and reset after the sentence. To force that reset before the end of the
sentence, an integer can be added specifying the maximum number of
granularity units to expand before resetting. (e.g.
'--granularity=word:8'). Alternatively, the limit can be set with
another, larger, granularity. For example, '--granularity=word:phrase'
would reset the highlight at the end of each phrase rather than the full
sentence.

**--audio-loader**=(avfoundation|ffmpeg)  
Selects the audio-loading engine. The default is 'avfoundation', which
uses Apple's built-in frameworks to load and decode audio. In most cases
this should work fine. The 'ffmpeg' option uses the FFmpeg command-line
utility to load and decode audio. This might be helpful if you encounter
issues with the default. To make use of it, you must have ffmpeg
installed on your system and in your PATH.

**--transcriber**=(whisper|speechanalyzer)  
Chooses the transcription engine that converts the audio to text. The
default is 'whisper', which uses the open source whisper.cpp library.
The 'speechanalyzer' option uses Apple's built-in SpeechAnalyzer
framework to transcribe the audio.

**--transcription-cache**=\<directory\>  
Enables on-disk caching of transcriptions and sets the directory in
which they should be stored. This is useful when aligning the same book
multiple times in order to try out different alignment settings (e.g.
granularity). Setting this option will speed up subsequent alignments on
the same book considerably.

**--log-level**=(debug|info|timestamp|warn|error)  
Set the level of logging output. Defaults to 'warn'. Set to 'error' to
only report errors. If set to anything above 'warn', either redirect
stderr (where these messages are sent) or use the '--progress=none' flag
to prevent conflicts.

**--progress**=(none|detailed|workflow|time)  
Selects how progress is displayed during execution. The default is
'detailed', which shows the per-stage progress (one per line) and
elapsed time. The 'workflow' option shows overall pipeline progress,
while the 'time' option shows the overall progress based on a guess of
expected runtime. Use 'none' to suppress progress altogether.

**--concurrency**=\<number\>  
Controls the maximum number of tasks that may run in parallel during
transcription, alignment, and other operations that support concurrent
work. The default is 0, which chooses a limit based on the machine's
number of processors. Specify 1 to force single-threaded execution.
Values between 1 and the processor count can help limit memory usage and
CPU load. Values above that provide minimal additional benefits.

**--list-chapters**  
Display the chapters storyalign found in the EPUB, in reading order.
Each entry includes the chapter name and its stable id. Use these values
with --start-chapter and --end-chapter to limit alignment to the
audiobook content and skip front/back matter. This option expects a
single EPUB argument and does not accept any other options.

**--start-chapter**=\<chapter (name|id)\>  
Specify the first chapter to align. Run 'storyalign --list-chapters' to
view the chapter list. This improves performance and accuracy by letting
storyalign skip front matter (contents, foreword, etc.) that often isn’t
present in the audiobook. Some EPUBs declare this via the 'bodymatter'
landmark, but it’s sometimes missing or doesn't match the start of the
audiobook. Either the chapter name or id will work, but the id is
preferred to avoid collisions. Both are case-sensitive.

**--end-chapter**=\<chapter (name|id)\>  
Specify the last chapter to align. Run 'storyalign --list-chapters' to
view the chapter list. This lets storyalign stop before back matter
(afterword, acknowledgements, sample chapters, etc.) that often isn’t
present in the audiobook. Some EPUBs declare this via the 'backmatter'
landmark, but it’s frequently missing or doesn’t match the end of the
audiobook. Either the chapter name or id will work, but the id is
preferred to avoid collisions. Matching is case-sensitive.

─────

### Whisper Options:
**--whisper-model** \<file\>  
The whisper model file. This is a 'ggml' file compatible with the
whisper.cpp library. The 'ggml-tiny.en.bin' model is appropriate and
best for most cases. If this option is not specified, storyalign will
download and install the model after prompting for confirmation. If you
do specify a model file, make sure the companion .mlmodelc files are
installed in the same location as the specified .bin file.

**--whisper-beam-size**=\<number (1-8)\>  
Set the number of paths explored by whisper.cpp when looking for the
best transcription. Higher values will consider more options. That
doesn't necessarily mean more accuracy. In fact, it's a bit arbitrary.
(Lookup 'beam search curse' to learn more). storyalign defaults to 2 for
large & medium models, 7 for tiny models and 5 for all other models.

**--whisper-dtw**  
Enable the dynamic time warping experimental feature for whisper.cpp and
the experimental handling of that information in storyalign. This might
improve accuracy of the timing of the transcription.


### SpeechAnalyzer Options:
**--speechanalyzer-bias**=(fast|standard)  
Specifies bias for the speechanalyzer transcriptions. The default is
'fast' which will run a little faster but produce slightly less accurate
transcriptions than the 'standard' option.

**--speechanalyzer-locale**=\<locale identifier\>  
Identifies the locale (language) for the transcription. The default is
to use the current locale, as set on the device. If specified, the
identifier should be a BCP 47 language tag (e.g. en-US) or UTS #35
identifier (e.g. en\_US). Use this option if the language of the
audiobook and epub don't match the default for your device. The
supported locales differ on a per-device basis. If the argument given
here is not supported on your device, an error message will show the
available options. Language assets for the speech analyzer transcriber
are downloaded automatically without prompting, are shared between apps,
and are managed by the system.


─────

### Development Options:
These options are useful for debugging and testing, but they usually aren't
used in normal operation.

**--report**=(none|score|stats|full|json)  
Show a report describing the results of the alignment when it has
completed. This 'score' choice emits a score that predicts the
percentage of sentences that have been aligned correctly. Other options
show more detailed information about what was aligned. The default is
'none'.

**--session-dir**=\<directory\>  
Set the directory used for session data. It is required when --stage is
specified, and it tells storyalign where to store both temporary and
persisted data.

**--stage**=(epub|audio|transcribe|align|xml|export|report|all)  
The processing stage to be run. When set, storyalign expects to find
intermediate files stored in the directory pointed to by the session-dir
argument. It will re-generate missing information required to run the
specified stage.

─────

### Special Options:
**-h**, **--help**  
Show this help information.

**--version**  
Show version information

**--help-md**  
Show the help text in markdown format. This can then be pasted into the
README.md.


## Models, Transcribers, & Transcription
Storyalign works by converting the audiobook to text and then matching that text to the content of the epub. The process of converting the audiobook to text is called transcription. Storyalign supports the open-source whisper.cpp transcriber and Apple's built-in SpeechAnalyzer feature. They both work on-device without the need for cloud services.

### Whisper
The whisper.cpp transcriber is the default. That project can be found at: https://github.com/ggml-org/whisper.cpp. By default, storyalign uses the tiny.en model which it downloads and installs under a .storyalign directory in the user's home folder. Other models can be downloaded from https://huggingface.co/ggerganov/whisper.cpp/tree/main. For best results, and to avoid a bunch of warnings, **the companion .mlmodelc.zip file should be downloaded and installed in the same directory as the .bin model**. 

The large-v3-turbo seems to work well in most cases, but in some cases the larger models can actually work worse. They can get stuck in a punctuation-less mode, and they can also suffer from the 'beam-search-curse'. To be honest, the whole thing seems a bit of a crapshoot. In the case of storyalign, you can spend a lot of time trying to get things perfect, but ultimately it's only the difference of a fraction of a percent of sentences being misaligned, and that doesn't have much of an effect on the reading/listening experience.

### SpeechAnalyzer (Apple)
With macOS 26, Apple introduced the Speech framework that supports on-device transcription. This works a little slower than whisper with the tiny.en model, but often faster than the larger models. That makes it the recommended transcriber when working with non-English books. Another advantage of the Apple feature is that the models are automatically shared between apps on your system without the need for manual management. Finally, whereas the open-source models for whisper seem to have stagnated, Apple will probably continue to improve and update their models over time.


## Granularity
Granularity is the unit of text that will be visually active in synchronization with the audiobook playback. The visual representation can sometimes be configured in the reading app, but it is usually represented as a highlighted background behind the active text. As detailed in the --granularity option description, the granularity size can affect the time the reader lingers on a page while the audio continues. Beyond that, the granularity options can be divided into two subsets. The 'sentence', 'phrase', and 'word' granularities are driven by the text structure in the epub. The 'segment' and 'group' granularities are driven by audio timing in the audiobook. All granularities are ultimately limited by the markup of the epub, as there are just certain boundaries that cannot be crossed.

In addition to the standard mode of replacing the highlight as the audio moves on, storyalign offers the option for an expanding highlight. With that option, the aligned book will expand the highlight until it reaches a boundary. To make use of the expansion, add a ':' suffix at the end of the --granularity option along with an optional granularity or integer limiting the expansion. 

### Expansion examples:

• --granularity=word:sentence expands the highlight by word until the end of the sentence is completed. In this example, 'sentence' is optional, as it is the default expansion limit.

• --granularity=word:10 expands the highlight by word for up to 10 words.

• --granularity=word:phrase expands the highlight by word until the current phrase is completed.

• --granularity=phrase:sentence expands the highlight by phrase until the sentence is completed.

In all cases, for now, the active text will never expand beyond the end of a sentence.

### Best granularity
It's a matter of personal preference as to which granularity settings work best. Even then, best depends on the speed of the audio and the content of the book. As an overly general rule, though, I have found that 'group' works best as a standalone and 'word:phrase' works best with expansion.


## Scores & Reports
The --report option can be used to tell storyalign to produce a report about how well it thinks the alignment worked. This includes a score that is based on the percentage of sentences that it thinks were aligned correctly. This should usually be over 98 or 99%, but it can be less, especially for shorter books. This is due to the fact that some portions of the book like acknowledgements, about the author, etc. might not appear in the audio at all. For smaller books those sections are a larger percentage of the total book, which causes a lower overall score. Proper epubs will have 'bodymatter' and 'backmatter' attributes that point to the actual content of the book, but use of 'backmatter' is still spotty.

The storyalign reporting uses various mechanisms to determine if a sentence might be misaligned, but the main surefire indicator is if a sentence is too fast. That said, the current version of the reports still produces a lot of false positives. 



## StoryAlignCore (Library)
StoryAlignCore is the Swift package that powers the storyalign CLI. Use it if you want to integrate alignment into your own app or automation. The library supports both macOS and iOS. 

Package.swift excerpt:

    Package(
        ...
        dependencies: [
            ...
            .package(url: "https://codeberg.org/richwaters/StoryAlign.git", from: "1.2.0"),
        ]
    )

Documentation coming soon.


## Epub Readers
Two iOS epub readers that support the narrated epubs created by storyalign are *Storyteller Reader* from https://apps.apple.com/us/app/storyteller-reader/id6474467720 and *BookFusion* from https://apps.apple.com/us/app/bookfusion/id1141834096.  As storyalign is based on the algorithm from storyteller-platform, you are highly encouraged to download that app and support that project as much as possible.

On macOS, there is an app called 'Thorium Reader' at: https://www.edrlab.org/software/thorium-reader/. I don't do much ebook reading on my Mac, but this app's search functionality has been incredibly useful in investigating misalignments reported in storyalign's reports. They also have iOS and Android apps in beta.

Silveran is a cross-platform app that currently runs on macOS, iOS, tvOS, and watchOS. The project is at: https://github.com/kyonifer/silveran-reader. It has builtin support for StoryAlign that provides a UI for alignment of books. It is currently in beta

Parrot and Readaloud books are Android apps that are currently in beta.



## DRM-free Books
DRM (Digital rights management) is a set of technical controls (mostly encryption) added to books to supposedly prevent unauthorized use or distribution. My sense is that authors themselves don't care much about it, and it is used to lock you into a single book-reading platform more than anything else. For obvious reasons, storyalign only works on DRM-free books. Many books can be purchased DRM-free from various platforms like ebooks.com, libro.fm, and kobo. Tor Publishing releases all of their books in DRM-free format. 


## Support Tools

### epubdiff.sh
This is a tool that performs a diff on two epubs. It doesn't do the diff itself, as it relies on an external tool (set by DIFFTOOL) at the top of the script for that. It just unzips the epubs into temporary directories and calls the difftool to perform the diff.

Usage is: epubdiff.sh \<epub file 1\> \<epub file 2\>


### epubstrip.sh
epubstrip.sh slims down a narrated epub by removing the audio and some of metadata (such as dates and times). It outputs a checksum of the content of the epub when it completes. This checksum is then used by the full book tests to ensure that code modifications don't cause unintended changes to the produced book. The *--sum-only* option can be used to output just the checksum without producing the stripped file.

Usage is: epubstrip.sh \[--sum-only\] \<epub file\> \[\<output file\>\]


### mkExpected.sh
This tool is used to make the expected result files for the full book tests. When run, it outputs the checksum of the stripped content which can then be manually entered into the testinfo.json file. 

Usage is: mkExpected.sh \<book name (no extension)\>


### generate_schemes_for_book.sh
It's helpful to debug the tool by running the different stages. To accomplish that, an Xcode scheme is used for each separate run stage. The generate_schemes_for_book.sh tool is used to generate the schemes from a template. This is a lot easier than using the Xcode scheme editor to add arguments, environment, etc. for each scheme. Basically, you can set all of the arguments for all of the schemes with a simple command. The basename of the epub file and the audio file must match for the script to work.

Usage is: generate_schemes_for_book.sh \<options\> \<epub file\>


### smilcheck
smilcheck is a tool that can be useful for checking the epub-3 media overlays used by these narrated books. It has been moved to a separate project at: https://codeberg.org/richwaters/smilcheck


## Contributing

Contributions, comments, and bug reports are welcome via Codeberg issues and pull requests.


## License

This project is released under the MIT License. See LICENSE for details.

