#!/usr/bin/env swift
// Regenerates WiBar/Assets.xcassets/AppIcon.appiconset from code.
// Run from the repo root:  swift scripts/generate-appicon.swift [--preview <path>]

import AppKit

// MARK: - Palette

let bgTop = NSColor(srgbRed: 1.0, green: 1.0, blue: 1.0, alpha: 1)            // #FFFFFF
let bgBottom = NSColor(srgbRed: 0.945, green: 0.945, blue: 0.953, alpha: 1)   // #F1F1F3
let markColor = NSColor(srgbRed: 0.125, green: 0.125, blue: 0.137, alpha: 1)  // #202023
let edgeColor = NSColor.black.withAlphaComponent(0.10)

// MARK: - Mark geometry

/// Outline of the "W" glyph in `font`, with the path origin at the glyph's own origin.
func wGlyphPath(font: NSFont) -> NSBezierPath {
    var ch: UniChar = 0x57 // "W"
    var glyph = CGGlyph(0)
    CTFontGetGlyphsForCharacters(font, &ch, &glyph, 1)
    let path = NSBezierPath()
    path.move(to: .zero)
    path.append(withCGGlyph: glyph, in: font)
    return path
}

/// Draws the lettermark: a "W" with an underscore bar beneath it, centred in `area`.
/// `weight` picks the font weight; the whole group scales so the W is `capRatio` of the area height.
func drawMark(in area: NSRect, weight: NSFont.Weight, capRatio: CGFloat,
              barThicknessRatio: CGFloat, gapRatio: CGFloat, barWidthRatio: CGFloat,
              color: NSColor) {
    // Measure at a nominal size, then scale to the requested cap height.
    let probe = NSFont.systemFont(ofSize: 100, weight: weight)
    let probeBounds = wGlyphPath(font: probe).bounds
    let targetCap = capRatio * area.height
    let fontSize = 100 * targetCap / probeBounds.height

    let font = NSFont.systemFont(ofSize: fontSize, weight: weight)
    let w = wGlyphPath(font: font)
    let wb = w.bounds

    let barH = barThicknessRatio * wb.height
    let gap = gapRatio * wb.height
    let barW = barWidthRatio * wb.width
    let groupH = wb.height + gap + barH

    let groupBottom = area.midY - groupH / 2
    let barRect = NSRect(x: area.midX - barW / 2, y: groupBottom, width: barW, height: barH)

    let shift = AffineTransform(translationByX: area.midX - wb.midX,
                                byY: groupBottom + barH + gap - wb.minY)
    w.transform(using: shift)

    color.setFill()
    w.fill()
    if barH > 0 {
        NSBezierPath(roundedRect: barRect, xRadius: barH * 0.25, yRadius: barH * 0.25).fill()
    }
}

// MARK: - Drawing

func drawIcon(size s: CGFloat) {
    let full = NSRect(x: 0, y: 0, width: s, height: s)
    let small = s <= 32

    // macOS squircle canvas: artwork inset ~9.8% per side.
    let inset = 0.098 * s
    let art = full.insetBy(dx: inset, dy: inset)
    let squircle = NSBezierPath(roundedRect: art, xRadius: 0.225 * art.width, yRadius: 0.225 * art.width)

    NSGradient(starting: bgTop, ending: bgBottom)!.draw(in: squircle, angle: -90)

    if !small {
        // Hairline edge so the white tile keeps its shape on light backgrounds.
        NSGraphicsContext.current!.saveGraphicsState()
        squircle.addClip()
        edgeColor.setStroke()
        squircle.lineWidth = 0.008 * s
        squircle.stroke()
        NSGraphicsContext.current!.restoreGraphicsState()
    }

    // Light "W" over an underscore. Thin strokes vanish at small sizes, so the
    // weight steps up as the icon shrinks.
    let weight: NSFont.Weight = s >= 128 ? .light : (s >= 48 ? .regular : (s > 16 ? .medium : .bold))
    let capRatio: CGFloat = small ? 0.52 : 0.44
    drawMark(in: art, weight: weight, capRatio: capRatio,
             barThicknessRatio: small ? 0.16 : 0.11,
             gapRatio: small ? 0.22 : 0.26,
             barWidthRatio: 1.0,
             color: markColor)
}

// Monochrome "W" mark (no underscore) for the menu-bar status item. Drawn in solid black;
// the asset catalog marks it as a template so macOS tints it for light/dark menu bars.
func drawMenuBarIcon(size s: CGFloat) {
    let area = NSRect(x: 0, y: 0, width: s, height: s).insetBy(dx: 0.04 * s, dy: 0.10 * s)
    drawMark(in: area, weight: .bold, capRatio: 0.72,
             barThicknessRatio: 0, gapRatio: 0, barWidthRatio: 0,
             color: .black)
}

func render(size: Int, draw: (CGFloat) -> Void) -> NSBitmapImageRep {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: size, pixelsHigh: size,
                               bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                               colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    rep.size = NSSize(width: size, height: size)
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    NSRect(x: 0, y: 0, width: size, height: size).fill(using: .clear)
    draw(CGFloat(size))
    NSGraphicsContext.current!.flushGraphics()
    NSGraphicsContext.restoreGraphicsState()
    return rep
}

// MARK: - Output

let scriptDir = URL(fileURLWithPath: CommandLine.arguments[0]).deletingLastPathComponent()
let iconset = scriptDir.deletingLastPathComponent()
    .appendingPathComponent("WiBar/Assets.xcassets/AppIcon.appiconset")

struct Entry { let points: Int; let scale: Int }
let entries = [Entry(points: 16, scale: 1), Entry(points: 16, scale: 2),
               Entry(points: 32, scale: 1), Entry(points: 32, scale: 2),
               Entry(points: 128, scale: 1), Entry(points: 128, scale: 2),
               Entry(points: 256, scale: 1), Entry(points: 256, scale: 2),
               Entry(points: 512, scale: 1), Entry(points: 512, scale: 2)]

var images: [[String: String]] = []
for e in entries {
    let name = "icon_\(e.points)x\(e.points)" + (e.scale == 2 ? "@2x" : "") + ".png"
    let rep = render(size: e.points * e.scale) { drawIcon(size: $0) }
    try! rep.representation(using: .png, properties: [:])!
        .write(to: iconset.appendingPathComponent(name))
    images.append(["idiom": "mac", "size": "\(e.points)x\(e.points)",
                   "scale": "\(e.scale)x", "filename": name])
    print("wrote \(name)")
}

let contents: [String: Any] = ["images": images, "info": ["author": "xcode", "version": 1]]
let json = try! JSONSerialization.data(withJSONObject: contents,
                                       options: [.prettyPrinted, .sortedKeys])
try! json.write(to: iconset.appendingPathComponent("Contents.json"))
print("wrote Contents.json")

// Menu-bar status item template image (18 pt).
let menubarSet = iconset.deletingLastPathComponent().appendingPathComponent("MenuBarIcon.imageset")
try! FileManager.default.createDirectory(at: menubarSet, withIntermediateDirectories: true)
for scale in [1, 2] {
    let name = "menubar_18" + (scale == 2 ? "@2x" : "") + ".png"
    let rep = render(size: 18 * scale) { drawMenuBarIcon(size: $0) }
    try! rep.representation(using: .png, properties: [:])!
        .write(to: menubarSet.appendingPathComponent(name))
    print("wrote \(name)")
}
let menubarContents: [String: Any] = [
    "images": [["idiom": "universal", "filename": "menubar_18.png", "scale": "1x"],
               ["idiom": "universal", "filename": "menubar_18@2x.png", "scale": "2x"]],
    "info": ["author": "xcode", "version": 1],
    "properties": ["template-rendering-intent": "template"],
]
try! JSONSerialization.data(withJSONObject: menubarContents, options: [.prettyPrinted, .sortedKeys])
    .write(to: menubarSet.appendingPathComponent("Contents.json"))
print("wrote MenuBarIcon Contents.json")

// Optional contact sheet for eyeballing all sizes at native resolution.
if let i = CommandLine.arguments.firstIndex(of: "--preview"), i + 1 < CommandLine.arguments.count {
    let sizes = [512, 128, 64, 32, 16]
    let pad = 24
    let sheetW = sizes.reduce(0, +) + pad * (sizes.count + 1)
    let sheetH = 512 + 2 * pad
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: sheetW, pixelsHigh: sheetH,
                               bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                               colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    rep.size = NSSize(width: sheetW, height: sheetH)
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    NSColor(white: 0.55, alpha: 1).setFill()
    NSRect(x: 0, y: 0, width: sheetW, height: sheetH).fill()
    var x = pad
    for s in sizes {
        let icon = NSImage(size: NSSize(width: s, height: s))
        icon.addRepresentation(render(size: s) { drawIcon(size: $0) })
        icon.draw(in: NSRect(x: x, y: pad, width: s, height: s),
                  from: .zero, operation: .sourceOver, fraction: 1)
        x += s + pad
    }
    for s in [36, 18] {
        let mark = NSImage(size: NSSize(width: s, height: s))
        mark.addRepresentation(render(size: s) { drawMenuBarIcon(size: $0) })
        mark.draw(in: NSRect(x: x, y: pad, width: s, height: s),
                  from: .zero, operation: .sourceOver, fraction: 1)
        x += s + pad
    }
    NSGraphicsContext.current!.flushGraphics()
    NSGraphicsContext.restoreGraphicsState()
    try! rep.representation(using: .png, properties: [:])!
        .write(to: URL(fileURLWithPath: CommandLine.arguments[i + 1]))
    print("wrote preview")
}
