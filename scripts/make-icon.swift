// Рисует иконку приложения (1024×1024): светлый и тёмный варианты.
// Запуск: swift scripts/make-icon.swift <папка AppIcon.appiconset>
// Рисуем сами, без SF Symbols: их нельзя использовать в иконках приложений.
import AppKit

let outDir = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "."
let size: CGFloat = 1024

func color(_ hex: UInt32, _ alpha: CGFloat = 1) -> CGColor {
    CGColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255, alpha: alpha)
}

func render(dark: Bool, to outputPath: String) {
    let space = CGColorSpace(name: CGColorSpace.sRGB)!
    let ctx = CGContext(data: nil, width: Int(size), height: Int(size), bitsPerComponent: 8,
                        bytesPerRow: 0, space: space,
                        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!

    // Фон: тёплый градиент (в тёмной версии — почти чёрный).
    let colors = dark ? [color(0x2A2420), color(0x14110F)] : [color(0xE8896B), color(0xC9583D)]
    let gradient = CGGradient(colorsSpace: space, colors: colors as CFArray, locations: [0, 1])!
    ctx.drawLinearGradient(gradient, start: CGPoint(x: 0, y: size), end: CGPoint(x: size, y: 0), options: [])

    // Пузырь сообщения с хвостиком.
    let bubbleColor = dark ? color(0xE07A5F) : color(0xFFFFFF)
    let bubble = CGRect(x: 212, y: 330, width: 600, height: 440)
    let path = CGMutablePath()
    path.addRoundedRect(in: bubble, cornerWidth: 190, cornerHeight: 190)
    path.move(to: CGPoint(x: 330, y: 380))
    path.addLine(to: CGPoint(x: 250, y: 240))
    path.addLine(to: CGPoint(x: 460, y: 340))
    path.closeSubpath()
    ctx.addPath(path)
    ctx.setFillColor(bubbleColor)
    ctx.fillPath()

    // Четырёхконечная «искра» внутри пузыря.
    let sparkColor = dark ? color(0x14110F) : color(0xD96C4F)
    let center = CGPoint(x: bubble.midX, y: bubble.midY)
    let r: CGFloat = 150, w: CGFloat = 38
    let spark = CGMutablePath()
    spark.move(to: CGPoint(x: center.x, y: center.y + r))
    spark.addQuadCurve(to: CGPoint(x: center.x + r, y: center.y), control: CGPoint(x: center.x + w, y: center.y + w))
    spark.addQuadCurve(to: CGPoint(x: center.x, y: center.y - r), control: CGPoint(x: center.x + w, y: center.y - w))
    spark.addQuadCurve(to: CGPoint(x: center.x - r, y: center.y), control: CGPoint(x: center.x - w, y: center.y - w))
    spark.addQuadCurve(to: CGPoint(x: center.x, y: center.y + r), control: CGPoint(x: center.x - w, y: center.y + w))
    ctx.addPath(spark)
    ctx.setFillColor(sparkColor)
    ctx.fillPath()

    let image = ctx.makeImage()!
    let rep = NSBitmapImageRep(cgImage: image)
    try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: outputPath))
}

render(dark: false, to: "\(outDir)/AppIcon.png")
render(dark: true, to: "\(outDir)/AppIcon-Dark.png")
print("Иконки записаны в \(outDir)")
