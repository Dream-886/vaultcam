import SwiftUI

/// 伪装场景 5：拼图（假拼图界面：网格色块 + 进度）。点击色块拼格，连点同一块 3 次触发拍照。
struct PuzzleView: View {
    @EnvironmentObject private var camera: CameraViewModel
    @State private var grid: [Int] = Array(0..<9).shuffled()
    @State private var taps: [Int: Int] = [:]

    private let cols = 3
    private let colors: [Color] = [
        .pink, .orange, .yellow, .mint, .teal, .blue, .indigo, .purple, .gray,
    ]

    var body: some View {
        VStack(spacing: 16) {
            Text("拼图挑战")
                .font(.system(size: 22, weight: .bold))
                .foregroundStyle(.primary)
            Text("把打乱的色块点回原位（示例数据）")
                .font(.system(size: 13)).foregroundStyle(.secondary)

            VStack(spacing: 6) {
                ForEach(0..<3, id: \.self) { row in
                    HStack(spacing: 6) {
                        ForEach(0..<3, id: \.self) { col in
                            let idx = row * cols + col
                            RoundedRectangle(cornerRadius: 10)
                                .fill(colors[idx])
                                .frame(width: 92, height: 92)
                                .overlay(Text("\(grid[idx] + 1)")
                                    .font(.system(size: 18, weight: .bold))
                                    .foregroundStyle(.white.opacity(0.9)))
                                .onTapGesture { tapTile(idx) }
                        }
                    }
                }
            }

            Button("重新打乱") {
                grid = Array(0..<9).shuffled()
                taps.removeAll()
            }
            .font(.system(size: 14))
            .padding(.horizontal, 20).padding(.vertical, 8)
            .background(Color(.systemGray5), in: Capsule())

            Spacer()
        }
        .padding(.top, 30)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.systemGroupedBackground).ignoresSafeArea())
    }

    private func tapTile(_ idx: Int) {
        // 连点同一块 3 次 = 隐藏拍照触发
        let count = (taps[idx] ?? 0) + 1
        taps[idx] = count
        if count >= 3 { taps[idx] = 0; camera.capturePhoto() }

        // 普通拼图逻辑：与下一块交换
        let next = idx + 1
        if next < 9 {
            grid.swapAt(idx, next)
        }
    }
}