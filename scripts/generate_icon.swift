// Generuje ikonę aplikacji 1024x1024 (nieprzezroczysty PNG) czystym CoreGraphics.
// Użycie: swift scripts/generate_icon.swift <ścieżka.png>
import Foundation
import CoreGraphics
import ImageIO

let side = 1024
let S = CGFloat(side)
let outPath = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "AppIcon.png"
let cs = CGColorSpaceCreateDeviceRGB()

guard let ctx = CGContext(data: nil, width: side, height: side, bitsPerComponent: 8, bytesPerRow: 0,
                          space: cs, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) else {
    fputs("Nie można utworzyć kontekstu graficznego\n", stderr)
    exit(1)
}
// układ współrzędnych jak w UIKit (y w dół)
ctx.translateBy(x: 0, y: S)
ctx.scaleBy(x: 1, y: -1)

func rgb(_ r: Int, _ g: Int, _ b: Int, _ a: CGFloat = 1) -> CGColor {
    CGColor(colorSpace: cs, components: [CGFloat(r) / 255, CGFloat(g) / 255, CGFloat(b) / 255, a])!
}
func gradient(_ colors: [CGColor], _ locs: [CGFloat]) -> CGGradient {
    CGGradient(colorsSpace: cs, colors: colors as CFArray, locations: locs)!
}
func glow(_ c: CGPoint, _ r: CGFloat, _ color: CGColor) {
    let g = gradient([color, color.copy(alpha: 0)!], [0, 1])
    ctx.drawRadialGradient(g, startCenter: c, startRadius: 0, endCenter: c, endRadius: r, options: [])
}
func sparkle(_ c: CGPoint, _ r: CGFloat, _ color: CGColor) {
    let p = CGMutablePath()
    p.move(to: CGPoint(x: c.x, y: c.y - r))
    p.addQuadCurve(to: CGPoint(x: c.x + r, y: c.y), control: c)
    p.addQuadCurve(to: CGPoint(x: c.x, y: c.y + r), control: c)
    p.addQuadCurve(to: CGPoint(x: c.x - r, y: c.y), control: c)
    p.addQuadCurve(to: CGPoint(x: c.x, y: c.y - r), control: c)
    ctx.addPath(p)
    ctx.setFillColor(color)
    ctx.fillPath()
}
func heartPath(_ cx: CGFloat, _ cy: CGFloat, _ w: CGFloat) -> CGPath {
    let p = CGMutablePath()
    p.move(to: CGPoint(x: cx, y: cy + w * 0.38))
    p.addCurve(to: CGPoint(x: cx - w * 0.5, y: cy - w * 0.08),
               control1: CGPoint(x: cx - w * 0.12, y: cy + w * 0.25),
               control2: CGPoint(x: cx - w * 0.5, y: cy + w * 0.12))
    p.addCurve(to: CGPoint(x: cx, y: cy - w * 0.22),
               control1: CGPoint(x: cx - w * 0.5, y: cy - w * 0.38),
               control2: CGPoint(x: cx - w * 0.12, y: cy - w * 0.38))
    p.addCurve(to: CGPoint(x: cx + w * 0.5, y: cy - w * 0.08),
               control1: CGPoint(x: cx + w * 0.12, y: cy - w * 0.38),
               control2: CGPoint(x: cx + w * 0.5, y: cy - w * 0.38))
    p.addCurve(to: CGPoint(x: cx, y: cy + w * 0.38),
               control1: CGPoint(x: cx + w * 0.5, y: cy + w * 0.12),
               control2: CGPoint(x: cx + w * 0.12, y: cy + w * 0.25))
    p.closeSubpath()
    return p
}
func glassHeart(_ cx: CGFloat, _ cy: CGFloat, _ w: CGFloat, _ tint: (Int, Int, Int)) {
    let path = heartPath(cx, cy, w)
    glow(CGPoint(x: cx, y: cy + w * 0.45), w * 0.65, rgb(18, 8, 56, 0.55))
    glow(CGPoint(x: cx, y: cy), w * 0.9, rgb(tint.0, tint.1, tint.2, 0.45))
    ctx.saveGState()
    ctx.addPath(path)
    ctx.clip()
    let fill = gradient([rgb(255, 255, 255, 0.93), rgb(tint.0, tint.1, tint.2, 0.80), rgb(176, 120, 255, 0.84)], [0, 0.5, 1])
    ctx.drawLinearGradient(fill, start: CGPoint(x: cx - w * 0.3, y: cy - w * 0.35),
                           end: CGPoint(x: cx + w * 0.3, y: cy + w * 0.4), options: [])
    ctx.setFillColor(rgb(255, 255, 255, 0.40))
    ctx.fillEllipse(in: CGRect(x: cx - w * 0.38, y: cy - w * 0.33, width: w * 0.34, height: w * 0.17))
    ctx.restoreGState()
    ctx.addPath(path)
    ctx.setStrokeColor(rgb(255, 255, 255, 0.78))
    ctx.setLineWidth(w * 0.012)
    ctx.strokePath()
}

// 1) tło: różowo-fioletowo-granatowy gradient
let bg = gradient([rgb(255, 143, 177), rgb(150, 90, 225), rgb(28, 22, 74)], [0, 0.52, 1])
ctx.drawLinearGradient(bg, start: .zero, end: CGPoint(x: S, y: S), options: [])

// 2) poświaty aurory
glow(CGPoint(x: 220, y: 190), 640, rgb(255, 120, 185, 0.70))
glow(CGPoint(x: 860, y: 230), 540, rgb(140, 110, 255, 0.55))
glow(CGPoint(x: 280, y: 900), 620, rgb(255, 150, 120, 0.32))
glow(CGPoint(x: 800, y: 880), 560, rgb(70, 60, 200, 0.50))

// 3) mini-konstelacja
let stars: [CGPoint] = [
    CGPoint(x: 140, y: 230), CGPoint(x: 250, y: 130), CGPoint(x: 430, y: 90), CGPoint(x: 640, y: 140),
    CGPoint(x: 860, y: 110), CGPoint(x: 930, y: 320), CGPoint(x: 110, y: 560), CGPoint(x: 180, y: 830),
    CGPoint(x: 880, y: 810)
]
ctx.setStrokeColor(rgb(255, 255, 255, 0.30))
ctx.setLineWidth(4)
ctx.setLineCap(.round)
for (a, b) in [(0, 1), (1, 2), (2, 3), (3, 4), (4, 5), (6, 7), (7, 8)] {
    ctx.move(to: stars[a])
    ctx.addLine(to: stars[b])
    ctx.strokePath()
}
for (i, p) in stars.enumerated() {
    let r: CGFloat = 7 + CGFloat(i % 3) * 2.5
    glow(p, 44, rgb(255, 255, 255, 0.55))
    ctx.setFillColor(rgb(255, 255, 255, 0.95))
    ctx.fillEllipse(in: CGRect(x: p.x - r, y: p.y - r, width: r * 2, height: r * 2))
}

// 4) połączone szklane serca
glassHeart(500, 570, 560, (255, 150, 200))
glassHeart(770, 330, 220, (255, 190, 150))
ctx.setStrokeColor(rgb(255, 255, 255, 0.35))
ctx.setLineWidth(4)
ctx.move(to: CGPoint(x: 770, y: 330))
ctx.addLine(to: stars[4])
ctx.strokePath()

// 5) błyski
sparkle(CGPoint(x: 250, y: 440), 46, rgb(255, 255, 255, 0.95))
sparkle(CGPoint(x: 860, y: 600), 34, rgb(255, 255, 255, 0.85))
sparkle(CGPoint(x: 330, y: 820), 26, rgb(255, 255, 255, 0.75))

guard let image = ctx.makeImage(),
      let dest = CGImageDestinationCreateWithURL(URL(fileURLWithPath: outPath) as CFURL, "public.png" as CFString, 1, nil) else {
    fputs("Nie można zapisać obrazu\n", stderr)
    exit(1)
}
CGImageDestinationAddImage(dest, image, nil)
if !CGImageDestinationFinalize(dest) {
    fputs("Zapis PNG nie powiódł się\n", stderr)
    exit(1)
}
print("Zapisano \(outPath)")
