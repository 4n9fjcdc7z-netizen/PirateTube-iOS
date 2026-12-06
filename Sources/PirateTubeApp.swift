import SwiftUI
import AVKit
import UniformTypeIdentifiers

struct MediaItem: Identifiable, Hashable {
    let id = UUID()
    let url: URL
    var name: String { url.deletingPathExtension().lastPathComponent }
    var isAudio: Bool { ["mp3", "m4a", "wav", "aac"].contains(url.pathExtension.lowercased()) }
}

@main
struct PirateTubeApp: App {
    init() {
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .moviePlayback, options: [.allowAirPlay])
        try? AVAudioSession.sharedInstance().setActive(true)
    }
    var body: some Scene {
        WindowGroup { ContentView() }
    }
}

struct ContentView: View {
    @State private var items: [MediaItem] = []
    @State private var current: MediaItem?
    @State private var player = AVPlayer()
    @State private var showImporter = false

    var docsDir: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
    }

    var body: some View {
        NavigationView {
            ZStack {
                Color.black.ignoresSafeArea()
                VStack(spacing: 14) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 18)
                            .fill(Color(red: 0.08, green: 0.08, blue: 0.12))
                            .overlay(RoundedRectangle(cornerRadius: 18).stroke(Color.yellow.opacity(0.6), lineWidth: 1.5))

                        if let cur = current {
                            VideoPlayer(player: player)
                                .cornerRadius(18)
                        } else {
                            VStack(spacing: 10) {
                                Image(systemName: "play.rectangle.fill")
                                    .font(.system(size: 46))
                                    .foregroundColor(.red)
                                Text("PirateTube iOS")
                                    .font(.title2.bold())
                                    .foregroundColor(.white)
                                Text("Mag-import ng MP4 o MP3 mula sa iPhone Files")
                                    .font(.caption)
                                    .foregroundColor(.gray)
                            }
                        }
                    }
                    .frame(height: 240)
                    .padding(.horizontal)

                    HStack {
                        Text("Offline Playlist (\(items.count))")
                            .font(.headline)
                            .foregroundColor(.white)
                        Spacer()
                        Button(action: { showImporter = true }) {
                            Label("Add Media", systemImage: "plus.circle.fill")
                                .font(.subheadline.bold())
                                .padding(.horizontal, 14)
                                .padding(.vertical, 8)
                                .background(LinearGradient(colors: [.red, .orange, .yellow], startPoint: .leading, endPoint: .trailing))
                                .foregroundColor(.black)
                                .cornerRadius(20)
                        }
                    }
                    .padding(.horizontal)

                    List {
                        ForEach(items) { item in
                            Button(action: { play(item) }) {
                                HStack(spacing: 12) {
                                    Image(systemName: item.isAudio ? "music.note" : "film")
                                        .foregroundColor(current == item ? .yellow : .red)
                                    Text(item.name)
                                        .foregroundColor(current == item ? .yellow : .white)
                                        .lineLimit(1)
                                    Spacer()
                                }
                            }
                            .listRowBackground(Color(red: 0.1, green: 0.1, blue: 0.15))
                        }
                        .onDelete(perform: deleteItems)
                    }
                    .listStyle(.plain)
                }
            }
            .navigationBarHidden(true)
            .onAppear(perform: loadFiles)
            .fileImporter(isPresented: $showImporter, allowedContentTypes: [.movie, .audio, .mpeg4Movie, .mp3], allowsMultipleSelection: true) { res in
                if let urls = try? res.get() {
                    for u in urls {
                        if u.startAccessingSecurityScopedResource() {
                            let dest = docsDir.appendingPathComponent(u.lastPathComponent)
                            try? FileManager.default.removeItem(at: dest)
                            try? FileManager.default.copyItem(at: u, to: dest)
                            u.stopAccessingSecurityScopedResource()
                        }
                    }
                    loadFiles()
                }
            }
        }
        .navigationViewStyle(.stack)
    }

    func loadFiles() {
        let urls = (try? FileManager.default.contentsOfDirectory(at: docsDir, includingPropertiesForKeys: nil)) ?? []
        let exts = ["mp4", "mov", "m4v", "mp3", "m4a", "wav", "aac"]
        items = urls.filter { exts.contains($0.pathExtension.lowercased()) }.map { MediaItem(url: $0) }
    }

    func play(_ item: MediaItem) {
        current = item
        player.replaceCurrentItem(with: AVPlayerItem(url: item.url))
        player.play()
    }

    func deleteItems(at offsets: IndexSet) {
        for idx in offsets {
            try? FileManager.default.removeItem(at: items[idx].url)
        }
        loadFiles()
    }
}
