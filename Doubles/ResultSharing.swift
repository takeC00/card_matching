import SwiftUI
import UIKit

struct ResultsExport: Identifiable {
    let id = UUID()
    let images: [UIImage]

    @MainActor
    init?(session: Session) {
        let standings = session.standings
        guard !standings.isEmpty else { return nil }

        // 最後のページに1人だけ残らないよう均等に分ける。
        let rowLimit = 12
        let pages = (standings.count + rowLimit - 1) / rowLimit
        var rendered: [UIImage] = []
        for page in 0..<pages {
            let start = standings.count * page / pages
            let end = standings.count * (page + 1) / pages
            let content = ResultsPage(
                session: session, rows: standings[start..<end], page: page + 1, pages: pages
            )
            let renderer = ImageRenderer(content: content)
            renderer.scale = 3
            renderer.isOpaque = true
            guard let image = renderer.uiImage else { return nil }
            rendered.append(image)
        }
        images = rendered
    }
}

private struct ResultsPage: View {
    let session: Session
    let rows: ArraySlice<Standing>
    let page: Int
    let pages: Int

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 4) {
                VStack(alignment: .leading, spacing: 10) {
                    Text(session.date, format: .dateTime.locale(Locale(identifier: "ja_JP")).year().month().day())
                        .font(.headline.bold())
                        .foregroundStyle(Color.gold)
                    Text("本日の戦績")
                        .font(.largeTitle.bold())
                        .foregroundStyle(.white)
                    Text("ダブルス　\(session.participants.count)人 / \(session.completedCount)試合終了")
                        .font(.subheadline.bold())
                        .foregroundStyle(Color.mintText)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
                Spacer(minLength: 0)
                Image("Court")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 132)
            }
            .padding(22)
            .background(Color.felt)
            Rectangle().fill(Color.gold).frame(height: 3)

            VStack(spacing: 0) {
                ResultRow(entry: nil, forSharing: true)
                ForEach(rows) { entry in
                    ResultRow(entry: entry, forSharing: true)
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)

            VStack(spacing: 7) {
                if pages > 1 {
                    Text("\(page) / \(pages)")
                        .font(.subheadline.bold())
                }
                Text("トランプdeダブルス♦️♠️")
                    .font(.headline.bold())
            }
            .foregroundStyle(Color.ink)
            .padding(.vertical, 20)
        }
        .frame(width: 390)
        .background(Color.paper)
        .dynamicTypeSize(.large)
        .environment(\.colorScheme, .light)
    }
}

struct ResultShareSheet: UIViewControllerRepresentable {
    let images: [UIImage]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: images, applicationActivities: nil)
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}
