import SwiftUI

/// 伪装场景 6：收款码（仿微信/支付宝收款页）。双击二维码区域触发拍照。
struct PaymentCodeView: View {
    @EnvironmentObject private var camera: CameraViewModel
    @State private var amount = "¥ 0.01"

    var body: some View {
        VStack(spacing: 0) {
            Spacer()

            Text("向TA付款")
                .font(.system(size: 15)).foregroundStyle(.secondary)

            Text(amount)
                .font(.system(size: 44, weight: .light))
                .foregroundStyle(.primary)
                .padding(.top, 6)

            // 假二维码：用随机色块网格拼一个像二维码的图案（示例数据）
            QRPlaceholder()
                .frame(width: 210, height: 210)
                .padding(14)
                .background(.white, in: RoundedRectangle(cornerRadius: 12))
                .shadow(color: .black.opacity(0.08), radius: 8, y: 3)
                .contentShape(Rectangle())
                .onTapGesture(count: 2) { camera.capturePhoto() }   // 双击拍照

            Text("扫一扫上面的二维码图案，向此账户付款")
                .font(.system(size: 12)).foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.top, 12)

            HStack(spacing: 24) {
                labelItem("保存到手机", "square.and.arrow.down")
                labelItem("赞赏码", "star")
                labelItem("设置金额", "yen.sign")
            }
            .padding(.top, 26)

            Spacer()

            Text("示例数据 · 仅用于界面展示")
                .font(.system(size: 10)).foregroundStyle(.quaternary)
                .padding(.bottom, 16)
        }
        .frame(maxWidth: .infinity)
        .background(Color(.systemGroupedBackground).ignoresSafeArea())
    }

    private func labelItem(_ title: String, _ icon: String) -> some View {
        VStack(spacing: 6) {
            Image(systemName: icon).font(.system(size: 20)).foregroundStyle(.blue)
            Text(title).font(.system(size: 12)).foregroundStyle(.primary)
        }
    }
}

/// 二维码占位：确定性伪随机色块网格（不用外部素材，也不用真二维码）。
private struct QRPlaceholder: View {
    var body: some View {
        GeometryReader { geo in
            let n = 21
            let cell = min(geo.size.width, geo.size.height) / CGFloat(n)
            Canvas { ctx, size in
                var seed: UInt64 = 0x5EED
                func next() -> UInt64 { seed = seed &* 6364136223846793005 &+ 1442695040888963407; return seed }
                for y in 0..<n {
                    for x in 0..<n {
                        let r = next() % 100
                        // 三个定位角留白，其余按伪随机填充
                        let inFinder = (x < 7 && y < 7) || (x >= n - 7 && y < 7) || (x < 7 && y >= n - 7)
                        if inFinder { continue }
                        if r < 46 {
                            ctx.fill(Path(CGRect(x: CGFloat(x) * cell, y: CGFloat(y) * cell,
                                                 width: cell, height: cell)),
                                     with: .color(.black))
                        }
                    }
                }
                // 定位角
                for origin in [CGPoint(x: 0, y: 0), CGPoint(x: CGFloat(n - 7) * cell, y: 0),
                               CGPoint(x: 0, y: CGFloat(n - 7) * cell)] {
                    ctx.stroke(Path(CGRect(x: origin.x, y: origin.y, width: cell * 7, height: cell * 7)),
                               with: .color(.black), lineWidth: cell)
                    ctx.fill(Path(CGRect(x: origin.x + cell * 2, y: origin.y + cell * 2,
                                         width: cell * 3, height: cell * 3)),
                             with: .color(.black))
                }
            }
        }
    }
}