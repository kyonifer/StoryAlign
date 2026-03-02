//
// StoryAlignHelp.swift
//
// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Rich Waters
//

import Foundation
import StoryAlignCore

struct StoryAlignHelp {
    static let orStages = ProcessingStage.separatedByPipe
    static let orAudioLoader = AudioLoaderType.separatedByPipe
    static let orLogLevel = LogLevel.separatedByPipe
    static let orReportType = ReportType.separatedByPipe
    static let orGranularity = Granularity.separatedByPipe
    static let orProgressKind = ProgressKind.separatedByPipe
    static let orTranscriber = TranscriberType.separatedByPipe
    static let orSpeechAnalyzerBias = SpeechAnalyzerBias.separatedByPipe

    static let toolName = (CommandLine.arguments.first ?? "storyalign").lastPathComponent()
    static let subsectionSep = "─────"
    
    static let synopsis = "Synopsis: A tool that combines an ebook with an audiobook to produce an enriched read-aloud ebook with synchronized narration."
    
    static let usage = """
    Basic Usage:
      \(toolName) <ebook> <audio-file> [<audio-file> ...]
    
    Full Usage:
      \(toolName) [--outfile=<file>] [--granularity=\(orGranularity)[:[<expansion>]]] [--audio-loader=\(orAudioLoader)] [--transcriber=\(orTranscriber)] [--transcription-cache=<directory>] [--log-level=\(orLogLevel)] [--progress=\(orProgressKind)] [--concurrency=<number>] [--start-chapter=<chapter (name|id)>] [--end-chapter=<chapter (name|id)>] [--report=\(orReportType)] [--session-dir=<directory>] [--stage=\(orStages)] [--help] [--version] [--help-md] <ebook> <audio-file> [<audio-file> ...]
    
      Whisper Options:
        [--whisper-model=<file>] [--whisper-beam-size=<number>] [--whisper-dtw] 
    
      SpeechAnalyzer Options:
         [--speechanalyzer-bias=\(orSpeechAnalyzerBias)] [--speechanalyzer-locale=<locale identifier>]
          
    Other Usage:
      \(toolName) --list-chapters <ebook>
    """
    
    static let argsDescription = """
    Arguments:
      <ebook>         The input ebook file in .epub format.

      <audio-file>    One or more audio files. The preferred format is ".m4b", but ".mp3" or a single ".zip" file is also supported.
    """
                                                   
    static let optionsDescription = """
    Options:    
      --outfile=<file>      
          Set the file in which to save the aligned book. Defaults to the name and path of the input file with '_narrated' appended to the basename of that file.

      --granularity=\(orGranularity)[:[<expansion>]]]
          Sets the unit for the synchronized highlighting during narration. The default is 'sentence', which creates the most accurate alignment and fewest highlight updates. The 'phrase' option breaks the sentence into smaller chunks for more frequent updates, so the highlight is less likely to be left on the previous page while audio continues. The 'segment' option relies on the transcription engine to break up the text within sentences. This behaves similarly to the 'phrase' option, but can be more attuned to audio timing than the semantics used by the 'phrase' option. The 'group' option moves the highlight with each word or small group of words based on timing. This reduces the page-stuck time while keeping things relatively smooth & accurate. The 'word' option moves the highlight with each individual word. This option is the most prone to misalignments.
    
          The ':[<expansion>]' suffix on the granularity can be used to keep played units highlighted while playback advances to the next unit. The default is 'sentence'. A common use would be '--granularity=word:', which would expand the highlight with each word played in the sentence and reset after the sentence. To force that reset before the end of the sentence, an integer can be added specifying the maximum number of granularity units to expand before resetting. (e.g. '--granularity=word:8'). Alternatively, the limit can be set with another, larger, granularity. For example, '--granularity=word:phrase' would reset the highlight at the end of each phrase rather than the full sentence.
        
      --audio-loader=\(orAudioLoader)
          Selects the audio-loading engine. The default is 'avfoundation', which uses Apple's built-in frameworks to load and decode audio. In most cases this should work fine. The 'ffmpeg' option uses the FFmpeg command-line utility to load and decode audio. This might be helpful if you encounter issues with the default. To make use of it, you must have ffmpeg installed on your system and in your PATH.
    
      --transcriber=\(orTranscriber)
          Chooses the transcription engine that converts the audio to text. The default is 'whisper', which uses the open source whisper.cpp library. The 'speechanalyzer' option uses Apple's built-in SpeechAnalyzer framework to transcribe the audio.
    
      --transcription-cache=<directory>
          Enables on-disk caching of transcriptions and sets the directory in which they should be stored. This is useful when aligning the same book multiple times in order to try out different alignment settings (e.g. granularity). Setting this option will speed up subsequent alignments on the same book considerably.
    
      --log-level=\(orLogLevel)  
          Set the level of logging output. Defaults to 'warn'. Set to 'error' to only report errors. If set to anything above 'warn', either redirect stderr (where these messages are sent) or use the '--progress=none' flag to prevent conflicts.
    
      --progress=\(orProgressKind)
          Selects how progress is displayed during execution. The default is 'detailed', which shows the per-stage progress (one per line) and elapsed time. The 'workflow' option shows overall pipeline progress, while the 'time' option shows the overall progress based on a guess of expected runtime. Use 'none' to suppress progress altogether. 
    
      --concurrency=<number>
          Controls the maximum number of tasks that may run in parallel during transcription, alignment, and other operations that support concurrent work. The default is 0, which chooses a limit based on the machine's number of processors. Specify 1 to force single-threaded execution. Values between 1 and the processor count can help limit memory usage and CPU load. Values above that provide minimal additional benefits.
    
      --list-chapters
          Display the chapters \(toolName) found in the EPUB, in reading order. Each entry includes the chapter name and its stable id. Use these values with --start-chapter and --end-chapter to limit alignment to the audiobook content and skip front/back matter. This option expects a single EPUB argument and does not accept any other options.
    
      --start-chapter=<chapter (name|id)>
          Specify the first chapter to align. Run '\(toolName) --list-chapters' to view the chapter list. This improves performance and accuracy by letting \(toolName) skip front matter (contents, foreword, etc.) that often isn’t present in the audiobook. Some EPUBs declare this via the 'bodymatter' landmark, but it’s sometimes missing or doesn't match the start of the audiobook. Either the chapter name or id will work, but the id is preferred to avoid collisions. Both are case-sensitive.
    
      --end-chapter=<chapter (name|id)>
          Specify the last chapter to align. Run '\(toolName) --list-chapters' to view the chapter list. This lets \(toolName) stop before back matter (afterword, acknowledgements, sample chapters, etc.) that often isn’t present in the audiobook. Some EPUBs declare this via the 'backmatter' landmark, but it’s frequently missing or doesn’t match the end of the audiobook. Either the chapter name or id will work, but the id is preferred to avoid collisions. Matching is case-sensitive.

    \(subsectionSep)
    
    Whisper Options:
      --whisper-model <file>
          The whisper model file. This is a 'ggml' file compatible with the whisper.cpp library. The 'ggml-tiny.en.bin' model is appropriate and best for most cases. If this option is not specified, \(toolName) will download and install the model after prompting for confirmation. If you do specify a model file, make sure the companion .mlmodelc files are installed in the same location as the specified .bin file.

      --whisper-beam-size=<number (1-8)>
          Set the number of paths explored by whisper.cpp when looking for the best transcription. Higher values will consider more options. That doesn't necessarily mean more accuracy. In fact, it's a bit arbitrary. (Lookup 'beam search curse' to learn more). \(toolName) defaults to 2 for large & medium models, 7 for tiny models and 5 for all other models.  
    
      --whisper-dtw
          Enable the dynamic time warping experimental feature for whisper.cpp and the experimental handling of that information in \(toolName). This might improve accuracy of the timing of the transcription. 

    
    SpeechAnalyzer Options:
      --speechanalyzer-bias=\(orSpeechAnalyzerBias)
          Specifies bias for the speechanalyzer transcriptions. The default is 'fast' which will run a little faster but produce slightly less accurate transcriptions than the 'standard' option.

      --speechanalyzer-locale=<locale identifier>
          Identifies the locale (language) for the transcription. The default is to use the current locale, as set on the device. If specified, the identifier should be a BCP 47 language tag (e.g. en-US) or UTS #35 identifier (e.g. en_US). Use this option if the language of the audiobook and epub don't match the default for your device. The supported locales differ on a per-device basis. If the argument given here is not supported on your device, an error message will show the available options. Language assets for the speech analyzer transcriber are downloaded automatically without prompting, are shared between apps, and are managed by the system.
    
    
    \(subsectionSep)

    Development Options:
      These options are useful for debugging and testing, but they usually aren't used in normal operation.
    
      --report=\(orReportType)
          Show a report describing the results of the alignment when it has completed. This 'score' choice emits a score that predicts the percentage of sentences that have been aligned correctly. Other options show more detailed information about what was aligned. The default is 'none'.

      --session-dir=<directory>
          Set the directory used for session data. It is required when --stage is specified, and it tells \(toolName) where to store both temporary and persisted data.

      --stage=\(orStages)
          The processing stage to be run. When set, \(toolName) expects to find intermediate files stored in the directory pointed to by the session-dir argument. It will re-generate missing information required to run the specified stage.

    \(subsectionSep)
                                    
    Special Options:
      -h, --help 
          Show this help information.
        
      --version 
          Show version information

      --help-md
          Show the help text in markdown format. This can then be pasted into the README.md.

    """
    
    
    static let helpText = """

\(toolName) (\(StoryAlignVersion().shortVersionStr))

\(synopsis)

\(usage)

\(subsectionSep)

\(argsDescription)

\(CliUsageFormatter.wrap(text:optionsDescription))

"""
}
