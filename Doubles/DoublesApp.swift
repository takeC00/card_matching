import SwiftUI

@main
struct DoublesApp: App {
    var body: some Scene {
        WindowGroup {
            TodayView()
                .preferredColorScheme(.dark)
                .tint(.gold)
        }
    }
}

private struct TodayView: View {
    @Environment(\.scenePhase) private var phase
    @State private var session: Session?
    @State private var loaded = false
    @State private var fileError: String?
    private let file: SessionFile = {
        #if DEBUG
        if let identifier = ProcessInfo.processInfo.environment["DOUBLES_TEST_SESSION"],
           let uuid = UUID(uuidString: identifier) {
            return SessionFile(url: URL.temporaryDirectory.appending(path: uuid.uuidString))
        }
        #endif
        return SessionFile()
    }()

    var body: some View {
        Group {
            if !loaded {
                Color.felt.ignoresSafeArea()
            } else if let session {
                DayView(session: session, save: save, reset: reset)
            } else {
                SetupView(start: save)
            }
        }
        .onAppear {
            guard !loaded else { return }
            do {
                session = try file.load()
            } catch {
                fileError = "保存した試合表を読み込めませんでした。新しい試合表を作ると以前の保存内容が置き換わります。"
            }
            loaded = true
        }
        .onChange(of: phase) { _, newPhase in
            if newPhase == .active, let session, !Calendar.current.isDateInToday(session.date) {
                reset()
            }
        }
        .alert("試合表の保存", isPresented: Binding(
            get: { fileError != nil },
            set: { if !$0 { fileError = nil } }
        )) {
            Button("閉じる", role: .cancel) {}
        } message: {
            Text(fileError ?? "")
        }
    }

    private func save(_ updated: Session) {
        session = updated
        do {
            try file.save(updated)
        } catch {
            fileError = "端末に保存できませんでした。アプリを閉じると変更が失われる可能性があります。"
        }
    }

    private func reset() {
        do {
            try file.remove()
            session = nil
        } catch {
            fileError = "試合表を消去できませんでした。端末の状態を確認してください。"
        }
    }
}
