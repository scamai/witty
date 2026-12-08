import AppKit

struct PreviewError: Error, CustomStringConvertible {
    let description: String
}

struct RGB: Hashable {
    let value: UInt32

    init(_ hex: String) throws {
        guard hex.count == 7, hex.hasPrefix("#"), let value = UInt32(hex.dropFirst(), radix: 16) else {
            throw PreviewError(description: "Invalid RGB color \(hex)")
        }
        self.value = value
    }

    private var components: (Double, Double, Double) {
        (Double((value >> 16) & 255) / 255,
         Double((value >> 8) & 255) / 255,
         Double(value & 255) / 255)
    }

    var color: NSColor {
        let (r, g, b) = components
        return NSColor(srgbRed: r, green: g, blue: b, alpha: 1)
    }

    private var luminance: Double {
        func linear(_ v: Double) -> Double {
            v <= 0.04045 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4)
        }
        let (r, g, b) = components
        return 0.2126 * linear(r) + 0.7152 * linear(g) + 0.0722 * linear(b)
    }

    func contrast(with other: Self) -> Double {
        let a = luminance + 0.05
        let b = other.luminance + 0.05
        return max(a, b) / min(a, b)
    }
}

struct Theme {
    let name: String
    let background: RGB
    let foreground: RGB
    let cursor: RGB
    let cursorText: RGB
    let selection: RGB
    let selectionText: RGB
    let ansi: [RGB]

    init(file: URL) throws {
        name = file.lastPathComponent
        var colors: [String: RGB] = [:]
        var palette: [Int: RGB] = [:]
        for line in try String(contentsOf: file, encoding: .utf8).split(separator: "\n") {
            let line = line.trimmingCharacters(in: .whitespaces)
            if line.isEmpty || line.hasPrefix("#") { continue }
            let fields = line.split(separator: "=", maxSplits: 2).map {
                $0.trimmingCharacters(in: .whitespaces)
            }
            if fields.count == 3, fields[0] == "palette" {
                guard let index = Int(fields[1]), (0..<16).contains(index), palette[index] == nil else {
                    throw PreviewError(description: "\(name) has an invalid or duplicate ANSI index")
                }
                palette[index] = try RGB(fields[2])
            } else if fields.count == 2 {
                let key = fields[0]
                let keys = ["background", "foreground", "cursor-color", "cursor-text",
                            "selection-background", "selection-foreground"]
                guard keys.contains(key), colors[key] == nil else {
                    throw PreviewError(description: "\(name) has an unexpected or duplicate option \(key)")
                }
                colors[key] = try RGB(fields[1])
            } else {
                throw PreviewError(description: "Invalid theme line \(line)")
            }
        }
        guard let background = colors["background"], let foreground = colors["foreground"],
              let cursor = colors["cursor-color"], let cursorText = colors["cursor-text"],
              let selection = colors["selection-background"],
              let selectionText = colors["selection-foreground"], palette.count == 16 else {
            throw PreviewError(description: "\(name) must set all six colors and ANSI 0–15")
        }
        self.background = background
        self.foreground = foreground
        self.cursor = cursor
        self.cursorText = cursorText
        self.selection = selection
        self.selectionText = selectionText
        self.ansi = palette.sorted(by: { $0.key < $1.key }).map(\.value)
    }

    func checkContrast() throws {
        let ratios = ansi.map { $0.contrast(with: background) }
        let minimumANSI = ratios.min() ?? 0
        let ratiosToCheck: [(label: String, ratio: Double, minimum: Double)] = [
            ("text", foreground.contrast(with: background), 4.5),
            ("ANSI minimum", minimumANSI, 4.5),
            ("block cursor", cursor.contrast(with: background), 3),
            ("cursor text", cursorText.contrast(with: cursor), 4.5),
            ("selection fill", selection.contrast(with: background), 3),
            ("selected text", selectionText.contrast(with: selection), 4.5),
        ]
        print(name)
        for (label, ratio, minimum) in ratiosToCheck {
            guard ratio >= minimum else {
                throw PreviewError(description: "\(name) \(label) contrast \(ratio) is below \(minimum)")
            }
            print(String(format: "  %@  %.2f:1", label, ratio))
        }
        print("  ANSI 0–15  " + ratios.map { String(format: "%.2f", $0) }.joined(separator: " "))
    }
}

func render(_ theme: Theme, to output: URL) throws {
    let width: CGFloat = 1200
    let height: CGFloat = 670
    let image = NSImage(size: NSSize(width: width, height: height), flipped: true) { area in
        let fg = theme.foreground.color
        let bg = theme.background.color
        let muted = theme.ansi[8].color
        let label = NSFont.systemFont(ofSize: 20, weight: .medium)
        let title = NSFont.systemFont(ofSize: 22, weight: .semibold)
        let mono = NSFont.monospacedSystemFont(ofSize: 24, weight: .regular)
        let monoBold = NSFont.monospacedSystemFont(ofSize: 24, weight: .semibold)
        let swatch = NSFont.monospacedSystemFont(ofSize: 19, weight: .semibold)

        @discardableResult
        func text(_ value: String, _ color: NSColor, _ x: CGFloat, _ y: CGFloat, _ font: NSFont) -> CGFloat {
            let attributes: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: color]
            (value as NSString).draw(at: NSPoint(x: x, y: y), withAttributes: attributes)
            return (value as NSString).size(withAttributes: attributes).width
        }

        func fill(_ rect: NSRect, _ color: NSColor, radius: CGFloat = 0) {
            color.setFill()
            NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius).fill()
        }

        func prompt(_ y: CGFloat) {
            var x: CGFloat = 58
            x += text("❯ ", theme.ansi[10].color, x, y, monoBold)
            x += text("~/witty", theme.ansi[6].color, x, y, monoBold)
            text("  main", theme.ansi[12].color, x, y, mono)
        }

        fill(area, fg.blended(withFraction: 0.91, of: bg) ?? bg)
        fill(NSRect(x: 18, y: 18, width: width - 36, height: height - 36), bg, radius: 19)
        text(theme.name, fg, 58, 43, title)
        text("Palette preview", muted, 984, 44, label)
        let ruleColor = fg.blended(withFraction: 0.81, of: bg) ?? muted
        fill(NSRect(x: 58, y: 84, width: width - 116, height: 1), ruleColor)

        prompt(110)
        text("  git diff -- docs/witty-install.md", fg, 58, 142, mono)
        text("diff --git a/docs/witty-install.md b/docs/witty-install.md", fg, 58, 193, monoBold)
        text("@@ -65,2 +65,2 @@ First launch", theme.ansi[6].color, 58, 226, mono)
        text("-Press Cmd+, to open your config.", theme.ansi[1].color, 58, 259, mono)
        text("+Press Cmd+, to open your Witty config.", theme.ansi[2].color, 58, 292, mono)
        text(" Press Cmd+Shift+, to reload.", fg, 58, 325, mono)

        prompt(380)
        let beforeSelection = text("  git switch ", fg, 58, 413, mono)
        let selected = "feature/"
        let selectedWidth = (selected as NSString).size(withAttributes: [.font: mono]).width
        let selectionStart = 58 + beforeSelection
        fill(NSRect(x: selectionStart, y: 410, width: selectedWidth, height: 32), theme.selection.color)
        text(selected, theme.selectionText.color, selectionStart, 413, mono)
        let cellWidth = (" " as NSString).size(withAttributes: [.font: mono]).width
        let ordinaryStart = selectionStart + selectedWidth
        let cursorStart = ordinaryStart + text("clove", fg, ordinaryStart, 413, mono)
        fill(NSRect(x: cursorStart, y: 410, width: cellWidth, height: 32), theme.cursor.color)
        text("r", theme.cursorText.color, cursorStart, 413, mono)

        fill(NSRect(x: 58, y: 469, width: width - 116, height: 1), ruleColor)
        text("ANSI 0–15", muted, 58, 489, label)
        for index in theme.ansi.indices {
            let x = 58 + CGFloat(index % 8) * 138
            let y: CGFloat = index < 8 ? 536 : 578
            let color = theme.ansi[index].color
            fill(NSRect(x: x, y: y + 2, width: 23, height: 21), color, radius: 4)
            text(String(format: "%02d Aa", index), color, x + 35, y, swatch)
        }
        return true
    }
    guard let tiff = image.tiffRepresentation,
          let bitmap = NSBitmapImageRep(data: tiff),
          let png = bitmap.representation(using: .png, properties: [:]) else {
        throw PreviewError(description: "Could not render \(theme.name)")
    }
    try png.write(to: output, options: .atomic)
}

let directory = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
for appearance in ["Light", "Dark"] {
    let theme = try Theme(file: directory.appendingPathComponent("Witty Clover \(appearance)"))
    try theme.checkContrast()
    if !CommandLine.arguments.contains("--check") {
        try render(theme, to: directory.appendingPathComponent("clover-\(appearance.lowercased()).png"))
    }
}
