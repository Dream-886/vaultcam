import SwiftUI

/// 解锁页：首次启动先设置 6 位 PIN；之后支持 PIN / 图案 / Face ID·Touch ID / 假密码诱饵。
struct UnlockView: View {
    @EnvironmentObject private var lock: AppLockManager
    @State private var pin = ""
    @State private var setupFirstPin = ""
    @State private var isConfirmingSetup = false
    @State private var showingPattern = false
    @State private var didAutoBiometric = false

    var body: some View {
        ZStack {
            LinearGradient(colors: [.indigo, .purple], startPoint: .topLeading, endPoint: .bottomTrailing)
                .ignoresSafeArea()
            if lock.needsSetup {
                setupView
            } else {
                unlockView
            }
        }
        .onAppear {
            if !lock.needsSetup && !didAutoBiometric {
                didAutoBiometric = true
                Task { await lock.unlockWithBiometrics() }
            }
        }
    }

    // MARK: - 首次设置 PIN

    private var setupView: some View {
        VStack(spacing: 22) {
            Spacer()
            Image(systemName: "lock.shield.fill").font(.system(size: 56)).foregroundStyle(.white)
            Text("设置解锁密码").font(.largeTitle.bold()).foregroundStyle(.white)
            Text(isConfirmingSetup ? "请再次输入 6 位 PIN 确认" : "首次使用，请设置 6 位数字 PIN").font(.subheadline).foregroundStyle(.white.opacity(0.75))
            PinDots(count: pin.count)
            PinKeypad(pin: $pin) { entered in
                handleSetupEnter(entered)
            }
            if let message = lock.errorMessage { Text(message).font(.footnote).foregroundStyle(.yellow) }
            Spacer()
        }.padding()
    }

    private func handleSetupEnter(_ entered: String) {
        if !isConfirmingSetup {
            setupFirstPin = entered
            pin = ""
            isConfirmingSetup = true
        } else {
            if entered == setupFirstPin {
                lock.completeSetup(pin: entered)
                pin = ""
                isConfirmingSetup = false
            } else {
                lock.errorMessage = "两次输入不一致，请重新设置"
                pin = ""
                setupFirstPin = ""
                isConfirmingSetup = false
            }
        }
    }

    // MARK: - 解锁

    private var unlockView: some View {
        VStack(spacing: 22) {
            Spacer()
            Image(systemName: "lock.shield.fill").font(.system(size: 56)).foregroundStyle(.white)
            Text("私密相册").font(.largeTitle.bold()).foregroundStyle(.white)
            Text(showingPattern ? "连接 4 个以上点后点「确认」" : "输入 6 位 PIN 解锁")
                .font(.subheadline).foregroundStyle(.white.opacity(0.75))

            if showingPattern {
                PatternLockView()
            } else {
                PinDots(count: pin.count)
                PinKeypad(pin: $pin) { entered in
                    lock.unlock(pin: entered)
                    pin = ""
                }
            }

            if let message = lock.errorMessage {
                Text(message).font(.footnote).foregroundStyle(.yellow)
            }

            HStack(spacing: 16) {
                Button {
                    Task { await lock.unlockWithBiometrics() }
                } label: {
                    Label("面容 / 指纹解锁", systemImage: "faceid")
                        .font(.system(size: 14, weight: .medium))
                }
                .buttonStyle(.borderedProminent)

                Button(showingPattern ? "切换 PIN 解锁" : "切换图案解锁") {
                    showingPattern.toggle()
                    pin = ""
                    lock.errorMessage = nil
                }
                .font(.system(size: 14))
                .foregroundStyle(.white)
            }
            Spacer()
        }.padding()
    }
}

// MARK: - 组件

struct PinDots: View {
    let count: Int
    var body: some View {
        HStack(spacing: 14) {
            ForEach(0..<6, id: \.self) { i in
                Circle()
                    .fill(i < count ? Color.white : Color.white.opacity(0.25))
                    .frame(width: 14, height: 14)
            }
        }
    }
}

struct PinKeypad: View {
    @Binding var pin: String
    let onComplete: (String) -> Void
    private let columns = Array(repeating: GridItem(.flexible()), count: 3)

    var body: some View {
        LazyVGrid(columns: columns, spacing: 12) {
            ForEach(1...9, id: \.self) { number in key("\(number)") }
            Color.clear.frame(height: 52)
            key("0")
            Button("⌫") { if !pin.isEmpty { pin.removeLast() } }
                .font(.title2)
                .frame(maxWidth: .infinity)
                .frame(height: 52)
                .foregroundStyle(.white)
        }
        .padding(.horizontal, 36)
    }

    private func key(_ value: String) -> some View {
        Button(value) {
            guard pin.count < 6 else { return }
            pin.append(value)
            if pin.count == 6 {
                let entered = pin
                pin = ""
                onComplete(entered)
            }
        }
        .font(.title2)
        .frame(maxWidth: .infinity)
        .frame(height: 52)
        .background(.white.opacity(0.18), in: .circle)
        .foregroundStyle(.white)
    }
}

/// 图案解锁：点选 3×3 九宫格（至少 4 点），点「确认」后校验。
struct PatternLockView: View {
    @EnvironmentObject private var lock: AppLockManager
    @State private var selected: [Int] = []

    var body: some View {
        VStack(spacing: 12) {
            Text(selected.isEmpty ? "连接至少 4 个点" : "已选择 \(selected.count) 个点")
                .foregroundStyle(.white.opacity(0.8))
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 3), spacing: 18) {
                ForEach(0..<9, id: \.self) { index in
                    Button {
                        if !selected.contains(index) { selected.append(index) }
                    } label: {
                        Circle()
                            .fill(selected.contains(index) ? .white : .white.opacity(0.25))
                            .frame(width: 42, height: 42)
                    }
                }
            }
            .padding(.horizontal, 48)
            HStack(spacing: 20) {
                Button("清除") { selected.removeAll() }.foregroundStyle(.white)
                Button("确认") {
                    let pattern = selected
                    selected.removeAll()
                    lock.unlock(pattern: pattern)
                }
                .buttonStyle(.borderedProminent)
                .disabled(selected.count < 4)
            }
        }
    }
}
