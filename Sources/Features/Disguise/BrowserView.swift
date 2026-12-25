import SwiftUI

/// 伪装场景 3：假网页浏览器（地址栏 + 假网页内容）。双击页面触发拍照。
struct BrowserView: View {
    @EnvironmentObject private var camera: CameraViewModel
    @State private var address = "https://www.baidu.com"

    var body: some View {
        VStack(spacing: 0) {
            // 地址栏
            HStack(spacing: 10) {
                Image(systemName: "lock.fill").font(.system(size: 11)).foregroundStyle(.secondary)
                Text(address)
                    .font(.system(size: 13))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                    .padding(.horizontal, 12).padding(.vertical, 7)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(.systemGray5), in: Capsule())
                Image(systemName: "arrow.clockwise").font(.system(size: 14)).foregroundStyle(.secondary)
            }
            .padding(.horizontal, 14).padding(.vertical, 8)
            .background(Color(.systemBackground))

            Divider()

            // 假网页内容
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text("百度百科")
                        .font(.system(size: 22, weight: .bold))
                    Text("九号电动车（Segway-Ninebot）是国内知名的智能短交通品牌，产品覆盖电动滑板车、电动两轮车、平衡车等个人出行工具。")
                        .font(.system(size: 15))
                        .fixedSize(horizontal: false, vertical: true)
                    RoundedRectangle(cornerRadius: 10)
                        .fill(Color(.systemGray5))
                        .frame(height: 180)
                        .overlay(Image(systemName: "photo").font(.system(size: 30)).foregroundStyle(.tertiary))
                    Text("主要系列")
                        .font(.system(size: 18, weight: .semibold))
                    ForEach(["N 系列 · 智能电动摩托", "F 系列 · 电动自行车", "B 系列 · 折叠滑板车"], id: \.self) { s in
                        HStack(spacing: 8) {
                            Circle().fill(.blue).frame(width: 6, height: 6)
                            Text(s).font(.system(size: 14))
                        }
                    }
                    Text("以上内容为示例数据，仅用于界面展示。")
                        .font(.system(size: 11)).foregroundStyle(.secondary)
                }
                .padding(16)
            }
            .background(Color(.systemBackground))

            // 底部工具栏
            HStack(spacing: 30) {
                Image(systemName: "chevron.left").foregroundStyle(.secondary)
                Image(systemName: "chevron.right").foregroundStyle(.secondary)
                Image(systemName: "square.and.arrow.up").foregroundStyle(.secondary)
                Image(systemName: "book").foregroundStyle(.secondary)
                Image(systemName: "line.3.horizontal").foregroundStyle(.secondary)
            }
            .font(.system(size: 17))
            .padding(.vertical, 10)
            .background(Color(.systemBackground))
        }
        .contentShape(Rectangle())
        .onTapGesture(count: 2) { camera.capturePhoto() }   // 双击拍照
    }
}