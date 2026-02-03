
import SwiftUI
import UniformTypeIdentifiers
import AppKit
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

            HStack(spacing: 10) {
                Button("Choose Whisper Model…") { vm.beginPick( .model) }
                Text(vm.modelURL?.lastPathComponent ?? "No model selected")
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
                        ForEach(vm.stageLines, id:\.stage) { line in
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

    }
}

////////////////////////////////////////
// MARK: ViewModel
//
@MainActor
final class AlignmentViewModel: ObservableObject {
    enum PickKind { case epub, m4b, model }
    
    @Published var epubURL: URL?
    @Published var m4bURL: URL?
    @Published var modelURL: URL?
    
    @Published var stageLines: [StageLine] = []
    @Published var isRunning = false
    @Published var statusText: String?
    @Published var errorText: String?
    private var task: Task<Void, Never>?
    private var uiListener: UIProgressListener?
    
    @Published var isPicking = false
    private var pickKind: PickKind?
    var canRun: Bool { epubURL != nil && m4bURL != nil && modelURL != nil }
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
        let modelURL = self.modelURL!

        task = Task { [weak self] in
            guard let self else { return }
            await self.runAlignment(epubURL: epubURL, m4bURL: m4bURL, modelURL: modelURL)
        }
    }

    private func runAlignment(epubURL: URL, m4bURL: URL, modelURL: URL) async {
        let epubAccess = epubURL.startAccessingSecurityScopedResource()
        let m4bAccess = m4bURL.startAccessingSecurityScopedResource()
        let modelAccess = modelURL.startAccessingSecurityScopedResource()
        defer {
            if epubAccess { epubURL.stopAccessingSecurityScopedResource() }
            if m4bAccess { m4bURL.stopAccessingSecurityScopedResource() }
            if modelAccess { modelURL.stopAccessingSecurityScopedResource() }
        }

        do {
            let req = try AlignmentRequest(
                epubURL: epubURL,
                audioBookURLs: [m4bURL],
            )

            let cfg = AlignmentConfig(
                modelFile: modelURL.path,
                audioLoaderType: .avfoundation,
                startChapter: nil,
                endChapter: nil,
                granularity: .sentence,
            )

            let session = AlignmentSession(request: req, config: cfg)
            defer { session.cleanup() }

            let listener = UIProgressListener(onSnapshot: { [weak self] snap in
                Task { @MainActor in
                    self?.ingest(snapshot: snap)
                }
            })
            self.uiListener = listener
            session.addProgressListener(listener)

            //statusText = ""

            let result = try await StoryAligner().alignStory(session: session)

            try Task.checkCancellation()

            let suggestedName = Self.suggestedOutputName(from: epubURL)

            guard let destURL = await Self.showSavePanel(suggestedName: suggestedName) else {
                statusText = "Canceled save."
                isRunning = false
                return
            }

            if FileManager.default.fileExists(atPath: destURL.path) {
                try FileManager.default.removeItem(at: destURL)
            }
            try FileManager.default.copyItem(at: result.alignedEpubURL, to: destURL)

            statusText = "Done."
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
    let stage: ProgressStage
    let text: String
}

extension AlignmentViewModel {
    private func ingest(snapshot: ProgressSnapshot) {
        let formatter = ProgressFormatter()
        let stageKey = snapshot.stage
        let existingIndex = stageLines.firstIndex(where: { $0.stage == stageKey })
        let text = formatter.detailedStageText(snapshot)

        if let idx = existingIndex {
            stageLines[idx] = StageLine(stage: stageKey, text: text)
        } else {
            stageLines.append(StageLine(stage: stageKey, text: text))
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
        }
    }
    
    private static func suggestedOutputName(from epubURL: URL) -> String {
        let base = epubURL.deletingPathExtension().lastPathComponent
        return "\(base)_narrated.epub"
    }

    private static func showSavePanel(suggestedName: String) async -> URL? {
        await withCheckedContinuation { cont in
            let p = NSSavePanel()
            p.canCreateDirectories = true
            p.isExtensionHidden = false
            p.nameFieldStringValue = suggestedName
            p.allowedContentTypes = [UTType(filenameExtension: "epub")!]
            p.begin { resp in
                guard resp == .OK else {
                    cont.resume(returning: nil)
                    return
                }
                cont.resume(returning: p.url)
            }
        }
    }
}
