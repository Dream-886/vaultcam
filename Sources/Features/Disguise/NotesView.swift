import SwiftUI

/// 伪装场景 7（可选）：备忘录/文档列表。长按某条笔记触发录像。
struct NotesView: View {
    @EnvironmentObject private var camera: CameraViewModel

    private let notes: [(String, String, String)] = [
        ("购物清单", "牛奶、鸡蛋、面包、水果……", "今天"),
        ("会议纪要", "12 月产品评审：确认 v1.4 范围……", "昨天"),
        ("旅行计划", "寒假去云南，大理、丽江、香格里拉", "12 月 20 日"),
        ("读书笔记", "《原则》第八章：可信度加权决策", "12 月 18 日"),
    ]

    var body: some View {
        List {
            Section("所有笔记（示例数据）") {
                ForEach(notes, id: \.0) { title, preview, date in
                    VStack(alignment: .leading, spacing: 4) {
                        Text(title).font(.system(size: 16, weight: .semibold))
                        Text(preview).font(.system(size: 13)).foregroundStyle(.secondary).lineLimit(1)
                        Text(date).font(.system(size: 11)).foregroundStyle(.tertiary)
                    }
                    .padding(.vertical, 2)
                    .onLongPressGesture(minimumDuration: 0.5) {
                        if !camera.isRecording { camera.startRecording() }
                    } onPressingChanged: { pressing in
                        if !pressing && camera.isRecording { camera.stopRecording() }
                    }
                }
            }
        }
        .navigationTitle("备忘录")
    }
}