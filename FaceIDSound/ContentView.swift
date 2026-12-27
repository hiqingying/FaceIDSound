import SwiftUI
import LocalAuthentication
import AVFoundation
import UniformTypeIdentifiers

@MainActor
final class SoundManager: ObservableObject {
    @Published var selectedName = UserDefaults.standard.string(forKey: "selectedSoundName") ?? "尚未选择音频"
    @Published var volume = UserDefaults.standard.object(forKey: "soundVolume") as? Double ?? 0.85
    @Published var status = "准备就绪"
    @Published var isPlaying = false
    private var player: AVAudioPlayer?
    private let filenameKey = "selectedSoundFilename"

    private var selectedURL: URL? {
        guard let name = UserDefaults.standard.string(forKey: filenameKey) else { return nil }
        let url = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent(name)
        return FileManager.default.fileExists(atPath: url.path) ? url : nil
    }

    func importAudio(_ source: URL) throws {
        let access = source.startAccessingSecurityScopedResource()
        defer { if access { source.stopAccessingSecurityScopedResource() } }
        let ext = source.pathExtension.isEmpty ? "m4a" : source.pathExtension
        let name = "FaceIDSound-\(UUID().uuidString).\(ext)"
        let target = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent(name)
        if let old = selectedURL { try? FileManager.default.removeItem(at: old) }
        try FileManager.default.copyItem(at: source, to: target)
        UserDefaults.standard.set(name, forKey: filenameKey)
        UserDefaults.standard.set(source.lastPathComponent, forKey: "selectedSoundName")
        selectedName = source.lastPathComponent
        status = "音频已导入"
    }

    func play() {
        guard let url = selectedURL else { status = "请先导入提示音"; return }
        do {
            try AVAudioSession.sharedInstance().setCategory(.playback, mode: .default)
            try AVAudioSession.sharedInstance().setActive(true)
            player = try AVAudioPlayer(contentsOf: url)
            player?.volume = Float(volume)
            player?.prepareToPlay()
            isPlaying = player?.play() ?? false
            status = isPlaying ? "正在试听" : "播放失败"
        } catch { status = "无法播放：\(error.localizedDescription)" }
    }

    func stop() { player?.stop(); isPlaying = false; status = "已停止" }
    func setVolume(_ value: Double) { volume = value; player?.volume = Float(value); UserDefaults.standard.set(value, forKey: "soundVolume") }
    func playAfterAuth() { play(); status = "Face ID 验证成功 · 正在播放提示音" }
}

struct ContentView: View {
    @StateObject private var sound = SoundManager()
    @State private var showImporter = false
    @State private var authenticating = false
    @State private var authMessage = "验证后将播放你选择的提示音"

    var body: some View {
        ZStack {
            Color(red: 0.035, green: 0.04, blue: 0.055).ignoresSafeArea()
            ScrollView {
                VStack(spacing: 24) {
                    HStack {
                        VStack(alignment: .leading, spacing: 5) {
                            Text("FACEID SOUND").font(.system(size: 11, weight: .bold, design: .rounded)).tracking(2.2).foregroundStyle(.white.opacity(0.55))
                            Text("声音，由你定义。").font(.system(size: 22, weight: .semibold))
                        }
                        Spacer()
                        Image(systemName: "waveform").font(.system(size: 20)).frame(width: 44, height: 44).background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 14))
                    }
                    VStack(spacing: 14) {
                        Image(systemName: "faceid").font(.system(size: 76, weight: .ultraLight)).frame(width: 164, height: 164).background(.white.opacity(0.045), in: Circle()).overlay(Circle().stroke(.white.opacity(0.1)))
                        Text("Face ID").font(.system(size: 29, weight: .semibold, design: .rounded))
                        Text(authMessage).font(.system(size: 14)).foregroundStyle(.white.opacity(0.55)).multilineTextAlignment(.center)
                    }.padding(.top, 10)
                    Button(action: authenticate) {
                        Label(authenticating ? "正在验证…" : "测试 Face ID", systemImage: "lock.open")
                            .font(.system(size: 16, weight: .semibold)).foregroundStyle(.black)
                            .frame(maxWidth: .infinity).padding(.vertical, 17).background(.white, in: RoundedRectangle(cornerRadius: 16))
                    }.disabled(authenticating)
                    VStack(alignment: .leading, spacing: 18) {
                        HStack {
                            Text("提示音设置").font(.system(size: 18, weight: .semibold))
                            Spacer()
                            Text("CUSTOM AUDIO").font(.system(size: 9, weight: .bold, design: .rounded)).tracking(1.4).foregroundStyle(.white.opacity(0.35))
                        }
                        HStack(spacing: 12) {
                            Image(systemName: "waveform").font(.system(size: 22)).frame(width: 46, height: 46).background(.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 12))
                            VStack(alignment: .leading, spacing: 4) {
                                Text(sound.selectedName).font(.system(size: 14, weight: .medium)).lineLimit(1)
                                Text("自定义音频文件").font(.system(size: 11)).foregroundStyle(.white.opacity(0.45))
                            }
                            Spacer()
                            Button { showImporter = true } label: {
                                Image(systemName: "plus").font(.system(size: 15, weight: .semibold)).frame(width: 38, height: 38).background(.white.opacity(0.1), in: Circle())
                            }
                        }
                        HStack(spacing: 12) {
                            Button { sound.play() } label: { Label("试听", systemImage: "play.fill").frame(maxWidth: .infinity) }.buttonStyle(SecondaryButtonStyle())
                            Button { sound.stop() } label: { Label("停止", systemImage: "stop.fill").frame(maxWidth: .infinity) }.buttonStyle(SecondaryButtonStyle())
                        }
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                Text("播放音量").foregroundStyle(.white.opacity(0.75))
                                Spacer()
                                Text("\(Int(sound.volume * 100))%").monospacedDigit().foregroundStyle(.white.opacity(0.55))
                            }
                            Slider(value: Binding(get: { sound.volume }, set: { sound.setVolume($0) }), in: 0...1).tint(.white)
                        }
                        Text(sound.status).font(.system(size: 12)).foregroundStyle(.white.opacity(0.45))
                    }
                    .padding(20).background(.white.opacity(0.055), in: RoundedRectangle(cornerRadius: 22))
                    .overlay(RoundedRectangle(cornerRadius: 22).stroke(.white.opacity(0.07), lineWidth: 1))
                    Text("本版本仅响应 FaceID Sound 自身发起的身份验证。").font(.system(size: 11)).foregroundStyle(.white.opacity(0.35)).multilineTextAlignment(.center)
                }.padding(.horizontal, 22).padding(.top, 22).padding(.bottom, 18)
            }
        }
        .fileImporter(isPresented: $showImporter, allowedContentTypes: [.audio, .mp3, .mpeg4Audio, .wav, .aiff], allowsMultipleSelection: false) { result in
            do { if let url = try result.get().first { try sound.importAudio(url) } }
            catch { sound.status = "导入失败：\(error.localizedDescription)" }
        }
    }

    private func authenticate() {
        let context = LAContext()
        context.localizedCancelTitle = "取消"
        var error: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error) else {
            authMessage = error?.localizedDescription ?? "此设备暂时无法使用 Face ID"
            sound.status = authMessage
            return
        }
        authenticating = true
        context.evaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, localizedReason: "验证身份后播放你的自定义提示音") { success, authError in
            Task { @MainActor in
                authenticating = false
                if success {
                    authMessage = "身份验证成功"
                    sound.playAfterAuth()
                } else {
                    authMessage = authError?.localizedDescription ?? "验证未成功"
                    sound.status = authMessage
                }
            }
        }
    }
}

struct SecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.system(size: 13, weight: .medium)).foregroundStyle(.white.opacity(0.88))
            .padding(.vertical, 13).background(.white.opacity(configuration.isPressed ? 0.13 : 0.075), in: RoundedRectangle(cornerRadius: 12))
    }
}
