
import SwiftUI
import UniformTypeIdentifiers
import Combine
import StoryAlignCore


////////////////////////////////////////
// MARK: UI
//
@main
struct StoryAlignSwiftUIApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}

struct ContentView: View {
    @StateObject private var vm = AlignmentViewModel()

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("StoryAlign")
                .font(.title2)
                .padding(.bottom, 4)

            HStack(spacing: 10) {
                Button("Choose EPUB…") { vm.beginPick( .epub) }
                Text(vm.epubURL?.lastPathComponent ?? "No EPUB selected")
            }

            HStack(spacing: 10) {
                Button("Choose M4B…") { vm.beginPick( .m4b) }
                Text(vm.m4bURL?.lastPathComponent ?? "No M4B selected")
            }

            Divider()

            if AlignmentViewModel.hasSpeechAnalyzer {
                HStack(spacing: 10) {
                    Picker("Transcriber:", selection: $vm.transcriberKind) {
                        Text("SpeechAnalyzer").tag(TranscriberType.speechanalyzer)
                        Text("Whisper").tag(TranscriberType.whisper)
                    }
                    .pickerStyle(.segmented)
                }
            }

            HStack(spacing: 10) {
                if vm.transcriberKind == .whisper {
                    Button("Choose Model") { vm.beginPick(.model) }
                    Text(vm.modelURL?.lastPathComponent ?? "No model selected")
                }
            }
            HStack(spacing: 10) {
                if vm.transcriberKind == .whisper {
                    Button("Choose .mlmodelc ZIP") { vm.beginPick(.modelcEncoder) }
                    Text(vm.modelcEncoderURL?.lastPathComponent ?? "No ML model selected")
                }
            }

            Divider()

            HStack(spacing: 10) {
                Button(vm.isRunning ? "Running…" : "Create narrated EPUB") {
                    vm.run()
                }
                .disabled(!vm.canRun || vm.isRunning)

                Button("Cancel") { vm.cancel() }
                    .disabled(!vm.isRunning)

                Spacer()

                if let s = vm.statusText {
                    Text(s)
                        .foregroundStyle(.secondary)
                }
            }

            GroupBox {
                ScrollView {
                    VStack(alignment: .leading, spacing: 6) {
                        ForEach(vm.stageLines, id:\.lineId) { line in
                            Text(line.text)
                                .font(.system(.body, design: .monospaced))
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, 6)
                }
            }

            if let err = vm.errorText {
                Text(err)
                    .foregroundStyle(.red)
                    .font(.system(.body, design: .default))
            }
        }
        .padding(14)
        .fileImporter(
            isPresented: $vm.isPicking,
            allowedContentTypes: vm.allowedContentTypes,
            allowsMultipleSelection: false
        ) { result in
            vm.finishPick(result: result)
        }
        .fileExporter(
            isPresented: $vm.isExporting,
            document: vm.exportDoc,
            contentType: UTType(filenameExtension: "epub") ?? .data,
            defaultFilename: vm.exportSuggestedName
        ) { result in
            vm.finishExport(result: result)
        }
    }
}

////////////////////////////////////////
// MARK: ViewModel
//
@MainActor
final class AlignmentViewModel: ObservableObject {
    enum PickKind { case epub, m4b, model,modelcEncoder }

    @Published var epubURL: URL?
    @Published var m4bURL: URL?
    @Published var modelURL: URL?
    @Published var modelcEncoderURL: URL?


    @Published var stageLines: [StageLine] = []
    @Published var isRunning = false
    @Published var statusText: String?
    @Published var errorText: String?
    private var task: Task<Void, Never>?
    private var uiListener: UIProgressListener?
    
    @Published var isPicking = false
    private var pickKind: PickKind?

    static var hasSpeechAnalyzer: Bool {
        if #available(iOS 26.0, macOS 26.0, *) {
            return true
        }
        return false
    }

    @Published var transcriberKind: TranscriberType  = hasSpeechAnalyzer ? .speechanalyzer : .whisper {
        didSet {
            if transcriberKind != .whisper {
                modelURL = nil
                modelcEncoderURL = nil
            }
        }
    }
    
    var canRun: Bool {
        guard epubURL != nil && m4bURL != nil else { return false }
        if transcriberKind == .whisper { return modelURL != nil }
        return true
    }
        
    @Published var isExporting = false
    @Published var exportDoc: ExportDocument?
    @Published var exportSuggestedName: String = "narrated.epub"
}


////////////////////////////////////////
// MARK: Execution
//
extension AlignmentViewModel {
    func cancel() {
        task?.cancel()
    }

    func run() {
        errorText = nil
        statusText = nil
        stageLines = []
        isRunning = true

        let epubURL = self.epubURL!
        let m4bURL = self.m4bURL!
        let modelURL = self.modelURL

        task = Task { [weak self] in
            guard let self else { return }
            await self.runAlignment(epubURL: epubURL, m4bURL: m4bURL, modelURL: modelURL)
        }
    }

    private func runAlignment(epubURL: URL, m4bURL: URL, modelURL: URL?) async {
        let epubAccess = epubURL.startAccessingSecurityScopedResource()
        let m4bAccess = m4bURL.startAccessingSecurityScopedResource()
        let modelAccess = modelURL?.startAccessingSecurityScopedResource() ?? false
        let modelcEncoderAccess = modelcEncoderURL?.startAccessingSecurityScopedResource() ?? false

        defer {
            if epubAccess { epubURL.stopAccessingSecurityScopedResource() }
            if m4bAccess { m4bURL.stopAccessingSecurityScopedResource() }
            if modelAccess { modelURL?.stopAccessingSecurityScopedResource() }
            if modelcEncoderAccess { modelcEncoderURL?.stopAccessingSecurityScopedResource() }
        }

        do {
            let req = try AlignmentRequest(
                epubURL: epubURL,
                audioBookURLs: [m4bURL],
            )
#if os(iOS)
            let concurrency = transcriberKind == .speechanalyzer ? 0 : 4
#else
            let concurrency = 0
#endif

            let cfg = AlignmentConfig(
                audioLoaderType: .avfoundation,
                concurrency: concurrency,
                reportType : .score ,
                startChapter: nil,
                endChapter: nil,
                granularity: .sentence
            )

            var modelDir: URL? = nil


            let session = try {
                let logger = StderrLogger()
                switch transcriberKind {
                    case .whisper:
                        let fm = FileManager.default
                        let tempDir = fm.temporaryDirectory
                        modelDir = tempDir.appendingPathComponent("storyalign_models_\(UUID().uuidString.prefix(12))", isDirectory: true)
                        try fm.createDirectory(at: modelDir!, withIntermediateDirectories: true)
                        let installedModelURL = modelDir!.appendingPathComponent(modelURL!.lastPathComponent)
                        try fm.copyItem(at: modelURL!, to: installedModelURL)
                        if let modelcEncoderURL {
                            try fm.unzipItem(at: modelcEncoderURL, to: modelDir!, overwrite: true)
                        }

                        return AlignmentSession(
                            request: req,
                            config: cfg,
                            logger: logger,
                            whisperConfig: WhisperConfig(modelFile: installedModelURL.path())
                        )
                    case .speechanalyzer:
                        return AlignmentSession(
                            request: req,
                            config: cfg,
                            logger: logger,
                            speechAnalyzerConfig: SpeechAnalyzerConfig()
                        )
                }
            }()

            defer {
                session.cleanup()
                if let modelDir {
                    if FileManager.default.fileExists(atPath: modelDir.path) {
                        _ = try? FileManager.default.removeItem(at: modelDir)
                    }
                }
            }

            let listener = UIProgressListener(onSnapshot: { [weak self] snap in
                Task { @MainActor in
                    self?.ingest(snapshot: snap)
                }
            })
            self.uiListener = listener
            session.addProgressListener(listener)

            //statusText = ""

            let result = try await StoryAligner().alignStory(session: session)
            
            stageLines.append(StageLine(lineId:"sep", text: "---------------------------------") )
            stageLines.append(StageLine(lineId: "runtime", text: "Run time: \(result.report!.runtime.HHMMSS)") )
            stageLines.append(StageLine(lineId:"score", text: "Score: \(result.report!.score.roundToCs())"))
                              

            try Task.checkCancellation()

            let suggestedName = Self.suggestedOutputName(from: epubURL)

            let data = try Data(contentsOf: result.alignedEpubURL)
            exportSuggestedName = suggestedName
            exportDoc = ExportDocument(data: data)
            isExporting = true
            statusText = "Choose where to save…"
            isRunning = false
        } catch is CancellationError {
            statusText = "Canceled."
            isRunning = false
        } catch {
            errorText = error.localizedDescription
            statusText = "Failed."
            isRunning = false
        }
    }
}



////////////////////////////////////////
// MARK: Progress
//
struct StageLine: Equatable {
    let lineId:String
    let text: String
}

extension AlignmentViewModel {
    private func ingest(snapshot: ProgressSnapshot) {
        let formatter = ProgressFormatter()
        let stageKey = snapshot.stage.rawValue
        let existingIndex = stageLines.firstIndex(where: { $0.lineId == stageKey })
        let text = formatter.detailedStageText(snapshot)

        if let idx = existingIndex {
            stageLines[idx] = StageLine(lineId: stageKey, text: text)
        } else {
            stageLines.append(StageLine(lineId: stageKey, text: text))
        }
    }
}

final class UIProgressListener: ProgressListener, @unchecked Sendable {
    private let onSnapshot: (ProgressSnapshot) -> Void

    init(onSnapshot: @escaping (ProgressSnapshot) -> Void) {
        self.onSnapshot = onSnapshot
    }

    func show(_ snapshot: ProgressSnapshot) {
        onSnapshot(snapshot)
    }
}



////////////////////////////////////////
// MARK: File Picking
//
extension AlignmentViewModel {
    var allowedContentTypes: [UTType] {
        switch pickKind {
            case .epub:
                return [UTType(filenameExtension: "epub") ?? .data]
            case .m4b:
                return [UTType(filenameExtension: "m4b") ?? .audio, .audio]
            case .model:
                return [UTType(filenameExtension: "bin") ?? .data, .data]
            case .modelcEncoder:
                return [UTType(filenameExtension: "zip") ?? .archive, .archive]
            case .none:
                return [.data]
        }
    }
    
    func beginPick(_ kind: PickKind) {
        pickKind = kind
        isPicking = true
    }
    
    func finishPick(result: Result<[URL], Error>) {
        defer {
            isPicking = false
            pickKind = nil
        }
        guard let kind = pickKind else { return }
        
        errorText = nil
        guard case .success(let urls) = result else {
            errorText = "File selection failed."
            return
        }
        guard let url = urls.first else { return }
        
        switch kind {
            case .epub: epubURL = url
            case .m4b:  m4bURL = url
            case .model: modelURL = url
            case .modelcEncoder: modelcEncoderURL = url
        }
    }
    
    private static func suggestedOutputName(from epubURL: URL) -> String {
        let base = epubURL.deletingPathExtension().lastPathComponent
        return "\(base)_narrated.epub"
    }

    
    func finishExport(result: Result<URL, Error>) {
        defer {
            exportDoc = nil
            isExporting = false
        }
        switch result {
            case .success:
                statusText = "Done."
            case .failure(let err):
                errorText = err.localizedDescription
                statusText = "Failed."
        }
    }
}

struct ExportDocument: FileDocument {
    static var readableContentTypes: [UTType] { [UTType(filenameExtension: "epub") ?? .data] }
    var data: Data
    init(data: Data) { self.data = data }
    init(configuration: ReadConfiguration) throws {
        self.data = configuration.file.regularFileContents ?? Data()
    }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}

