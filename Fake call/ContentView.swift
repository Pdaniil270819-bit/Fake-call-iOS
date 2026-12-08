import SwiftUI
import AudioToolbox

struct ContentView: View {
    @State private var callerName = "Мама"
    @State private var callerSubtitle = "сотовый"
    @State private var delaySeconds = 5
    @State private var showCall = false

    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Данные звонящего")) {
                    TextField("Имя абонента", text: $callerName)
                    TextField("Подпись (например: сотовый)", text: $callerSubtitle)
                }

                Section(header: Text("Задержка перед звонком")) {
                    Picker("Таймер", selection: $delaySeconds) {
                        Text("Сразу").tag(0)
                        Text("5 сек").tag(5)
                        Text("15 сек").tag(15)
                        Text("30 сек").tag(30)
                    }
                    .pickerStyle(.segmented)
                }

                Section {
                    Button(action: {
                        DispatchQueue.main.asyncAfter(deadline: .now() + .seconds(delaySeconds)) {
                            showCall = true
                        }
                    }) {
                        HStack {
                            Spacer()
                            Image(systemName: "phone.fill")
                            Text("Запустить фейк-звонок")
                                .fontWeight(.semibold)
                            Spacer()
                        }
                    }
                    .foregroundColor(.green)
                }
            }
            .navigationTitle("Фейк-звонок")
        }
        .fullScreenCover(isPresented: $showCall) {
            IncomingCallView(
                callerName: callerName.isEmpty ? "Неизвестный" : callerName,
                subtitle: callerSubtitle,
                isPresented: $showCall
            )
        }
    }
}

struct IncomingCallView: View {
    let callerName: String
    let subtitle: String
    @Binding var isPresented: Bool

    @State private var isAnswered = false
    @State private var secondsElapsed = 0
    @State private var isMuted = false
    @State private var isSpeaker = false
    @State private var ringTimer: Timer?
    @State private var callTimer: Timer?

    var body: some View {
        ZStack {
            LinearGradient(
                gradient: Gradient(colors: [Color(red: 0.12, green: 0.14, blue: 0.18), Color.black]),
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            VStack {
                // Верхняя часть: имя и статус
                VStack(spacing: 8) {
                    Text(isAnswered ? formatTime(secondsElapsed) : subtitle)
                        .font(.title3)
                        .foregroundColor(.gray)

                    Text(callerName)
                        .font(.system(size: 38, weight: .regular))
                        .foregroundColor(.white)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                }
                .padding(.top, 60)

                Spacer()

                if isAnswered {
                    // Сетка кнопок активного разговора iOS
                    VStack(spacing: 24) {
                        HStack(spacing: 32) {
                            CallActionButton(icon: isMuted ? "mic.slash.fill" : "mic.fill", label: "выкл. звук", isActive: isMuted) {
                                isMuted.toggle()
                            }
                            CallActionButton(icon: "circle.grid.3x3.fill", label: "клавиши", isActive: false) {}
                            CallActionButton(icon: isSpeaker ? "speaker.wave.3.fill" : "speaker.wave.2.fill", label: "аудио", isActive: isSpeaker) {
                                isSpeaker.toggle()
                            }
                        }
                        HStack(spacing: 32) {
                            CallActionButton(icon: "plus", label: "добавить", isActive: false) {}
                            CallActionButton(icon: "video.fill", label: "FaceTime", isActive: false) {}
                            CallActionButton(icon: "person.crop.circle", label: "контакты", isActive: false) {}
                        }
                    }
                    .padding(.bottom, 50)

                    // Кнопка завершения вызова
                    Button(action: endCall) {
                        Image(systemName: "phone.down.fill")
                            .font(.system(size: 30))
                            .foregroundColor(.white)
                            .frame(width: 76, height: 76)
                            .background(Color.red)
                            .clipShape(Circle())
                    }
                    .padding(.bottom, 50)
                } else {
                    // Дополнительные кнопки до ответа
                    HStack(spacing: 70) {
                        VStack(spacing: 8) {
                            Image(systemName: "alarm.fill")
                                .font(.title2)
                            Text("Напомнить")
                                .font(.caption)
                        }
                        .foregroundColor(.white.opacity(0.85))

                        VStack(spacing: 8) {
                            Image(systemName: "message.fill")
                                .font(.title2)
                            Text("Сообщение")
                                .font(.caption)
                        }
                        .foregroundColor(.white.opacity(0.85))
                    }
                    .padding(.bottom, 45)

                    // Кнопки Отклонить / Ответить
                    HStack(spacing: 85) {
                        VStack(spacing: 10) {
                            Button(action: endCall) {
                                Image(systemName: "phone.down.fill")
                                    .font(.system(size: 30))
                                    .foregroundColor(.white)
                                    .frame(width: 76, height: 76)
                                    .background(Color.red)
                                    .clipShape(Circle())
                            }
                            Text("Отклонить")
                                .font(.subheadline)
                                .foregroundColor(.white)
                        }

                        VStack(spacing: 10) {
                            Button(action: answerCall) {
                                Image(systemName: "phone.fill")
                                    .font(.system(size: 30))
                                    .foregroundColor(.white)
                                    .frame(width: 76, height: 76)
                                    .background(Color.green)
                                    .clipShape(Circle())
                            }
                            Text("Ответить")
                                .font(.subheadline)
                                .foregroundColor(.white)
                        }
                    }
                    .padding(.bottom, 50)
                }
            }
        }
        .onAppear {
            startRinging()
        }
        .onDisappear {
            stopTimers()
        }
    }

    func startRinging() {
        playRingAndVibrate()
        ringTimer = Timer.scheduledTimer(withTimeInterval: 2.2, repeats: true) { _ in
            playRingAndVibrate()
        }
    }

    func playRingAndVibrate() {
        AudioServicesPlaySystemSound(kSystemSoundID_Vibrate)
        AudioServicesPlaySystemSound(1005)
    }

    func answerCall() {
        ringTimer?.invalidate()
        ringTimer = nil
        isAnswered = true
        callTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { _ in
            secondsElapsed += 1
        }
    }

    func endCall() {
        stopTimers()
        isPresented = false
    }

    func stopTimers() {
        ringTimer?.invalidate()
        ringTimer = nil
        callTimer?.invalidate()
        callTimer = nil
    }

    func formatTime(_ totalSeconds: Int) -> String {
        let minutes = totalSeconds / 60
        let seconds = totalSeconds % 60
        return String(format: "%02d:%02d", minutes, seconds)
    }
}

struct CallActionButton: View {
    let icon: String
    let label: String
    let isActive: Bool
    let action: () -> Void

    var body: some View {
        VStack(spacing: 8) {
            Button(action: action) {
                Image(systemName: icon)
                    .font(.system(size: 26))
                    .foregroundColor(isActive ? .black : .white)
                    .frame(width: 72, height: 72)
                    .background(isActive ? Color.white : Color.white.opacity(0.16))
                    .clipShape(Circle())
            }
            Text(label)
                .font(.caption)
                .foregroundColor(.white)
        }
    }
}
