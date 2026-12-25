import SwiftUI

/// 伪装场景 1：计算器（外观完全仿 iOS 计算器，真实可用）。
/// 隐藏手势：长按 `=`（默认）触发拍照/录像；连点数字 7 三次也可触发（备选）。
struct CalculatorView: View {
    @EnvironmentObject private var camera: CameraViewModel
    @State private var display = "0"
    @State private var accumulator: Double? = nil
    @State private var pendingOp: String? = nil
    @State private var typing = false
    @State private var tapCount7 = 0

    private let keys: [[String]] = [
        ["AC", "±", "%", "÷"],
        ["7", "8", "9", "×"],
        ["4", "5", "6", "−"],
        ["1", "2", "3", "+"],
        ["0", ".", "="],
    ]

    var body: some View {
        VStack(spacing: 0) {
            Spacer()
            Text(display)
                .font(.system(size: 72, weight: .light))
                .foregroundStyle(.white)
                .lineLimit(1).minimumScaleFactor(0.4)
                .padding(.horizontal, 24)
                .frame(height: 120, alignment: .bottomTrailing)

            VStack(spacing: 12) {
                ForEach(keys, id: \.self) { row in
                    HStack(spacing: 12) {
                        ForEach(row, id: \.self) { key in
                            KeyButton(label: key) { press(key) }
                                .frame(width: key == "0" ? 168 : 78, height: 78)
                                // 隐藏手势：长按 = 切换录像（拍照模式拍一张）
                                .modifier(EqualsGesture(key: key))
                        }
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 24)
        }
        .background(Color.black.ignoresSafeArea())
    }

    private struct KeyButton: View {
        let label: String
        let action: () -> Void
        var body: some View {
            Button(action: action) {
                Text(label)
                    .font(.system(size: 32, weight: .medium))
                    .foregroundStyle(color)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(bg, in: Circle())
            }
            .buttonStyle(.plain)
        }
        private var color: Color {
            if label == "AC" { return .black }
            if ["÷", "×", "−", "+", "="].contains(label) { return .white }
            return .black
        }
        private var bg: Color {
            if label == "AC" { return Color(white: 0.75) }
            if ["÷", "×", "−", "+", "="].contains(label) { return .orange }
            if label == "0" { return Color(white: 0.2) }
            return Color(white: 0.35)
        }
    }

    private func press(_ key: String) {
        // 隐藏触发：长按 = 已在 KeyButton 外部处理；这里处理连点 7 三次
        if key == "7" {
            tapCount7 += 1
            if tapCount7 >= 3 { tapCount7 = 0; camera.capturePhoto() }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { tapCount7 = 0 }
        } else { tapCount7 = 0 }

        switch key {
        case "AC": display = "0"; accumulator = nil; pendingOp = nil; typing = false
        case "±": if let v = Double(display) { display = format(-v) }
        case "%": if let v = Double(display) { display = format(v / 100) }
        case "0", "1", "2", "3", "4", "5", "6", "8", "9":
            if typing { display += key } else { display = key; typing = true }
        case ".":
            if !display.contains(".") { display += "."; typing = true }
        case "÷", "×", "−", "+":
            computeThenStore(op: key)
        case "=":
            computeThenStore(op: nil)
            pendingOp = nil; accumulator = nil; display = display == "Error" ? "Error" : display
        default: break
        }
    }

    private func computeThenStore(op: String?) {
        guard let current = Double(display) else { return }
        if let acc = accumulator, let op = pendingOp ?? op {
            let result: Double
            switch op {
            case "÷": result = current == 0 ? .nan : acc / current
            case "×": result = acc * current
            case "−": result = acc - current
            case "+": result = acc + current
            default: result = current
            }
            accumulator = result
            display = format(result)
        } else {
            accumulator = current
        }
        pendingOp = op
        typing = false
    }

    private func format(_ v: Double) -> String {
        if v.isNaN || v.isInfinite { return "Error" }
        if v == v.rounded() && abs(v) < 1e15 { return String(Int(v)) }
        return String(format: "%g", v)
    }
}

/// 长按 `=` 的隐藏手势修饰器：长按开始录像，松手停止；轻点仍是普通按键。
private struct EqualsGesture: ViewModifier {
    let key: String
    @EnvironmentObject private var camera: CameraViewModel

    @ViewBuilder
    func body(content: Content) -> some View {
        if key == "=" {
            content.onLongPressGesture(minimumDuration: 0.5) {
                if !camera.isRecording { camera.startRecording() }
            } onPressingChanged: { pressing in
                if !pressing && camera.isRecording { camera.stopRecording() }
            }
        } else {
            content
        }
    }
}