import SwiftUI
import AVFoundation

struct ContentView: View {
    @State private var callerName = "Мама"
    @State private var showCall = false
    @State private var player: AVAudioPlayer?

    var body: some View {
        VStack(spacing: 20) {
            TextField("Имя звонящего", text: $callerName)
                .textFieldStyle(.roundedBorder)
                .padding(.horizontal)

            Button("Звонок через 5 секунд") {
                DispatchQueue.main.asyncAfter(deadline: .now() + 5) {
                    showCall = true
                    playRingtone()
                }
            }
            .buttonStyle(.borderedProminent)
        }
        .fullScreenCover(isPresented: $showCall) {
            ZStack {
                Color.black.ignoresSafeArea()
                VStack(spacing: 40) {
                    Text("Входящий вызов")
                        .foregroundColor(.gray)
                    Text(callerName)
                        .font(.largeTitle)
                        .foregroundColor(.white)
                    Spacer()
                    Button("Сбросить") {
                        player?.stop()
                        showCall = false
                    }
                    .padding()
                    .background(Color.red)
                    .foregroundColor(.white)
                    .clipShape(Capsule())
                }
                .padding(.vertical, 60)
            }
        }
    }

    func playRingtone() {
        // system vibro
        AudioServicesPlaySystemSound(1005)
    }
}
