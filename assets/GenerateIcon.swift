import AppKit

let canvas = NSImage(size: NSSize(width: 1024, height: 1024), flipped: false) { _ in
    let tile = NSBezierPath(roundedRect: NSRect(x: 100,y: 100,width: 824,height: 824), xRadius: 186,yRadius: 186)
    NSGraphicsContext.saveGraphicsState()
    let shadow = NSShadow()
    shadow.shadowColor = NSColor.black.withAlphaComponent(0.22)
    shadow.shadowBlurRadius = 35
    shadow.shadowOffset = NSSize(width: 0,height: -15)
    shadow.set()
    NSColor(calibratedWhite: 0.85, alpha: 1).setFill()
    tile.fill()
    NSGraphicsContext.restoreGraphicsState()
    NSGradient(starting: NSColor(calibratedWhite: 0.98, alpha: 1), ending: NSColor(calibratedWhite: 0.68, alpha: 1))!.draw(in: tile, angle: -90)
    NSColor.white.withAlphaComponent(0.8).setStroke()
    tile.lineWidth = 3
    tile.stroke()
    let band = NSBezierPath()
    band.move(to: NSPoint(x: 285,y: 467))
    band.curve(to: NSPoint(x: 739,y: 467), controlPoint1: NSPoint(x: 285,y: 815), controlPoint2: NSPoint(x: 739,y: 815))
    band.lineWidth = 49
    band.lineCapStyle = .round
    NSColor(calibratedWhite: 0.19, alpha: 1).setStroke()
    band.stroke()
    for x in [252.0, 674.0] {
        let cup = NSBezierPath(roundedRect: NSRect(x: x,y: 339,width: 98,height: 189), xRadius: 43,yRadius: 43)
        NSGradient(starting: NSColor(calibratedWhite: 0.34, alpha: 1), ending: NSColor(calibratedWhite: 0.12, alpha: 1))!.draw(in: cup, angle: -90)
    }
    let wave = NSBezierPath()
    for (i,h) in [28.0, 60.0, 92.0, 60.0, 28.0].enumerated() {
        let x = 440.0 + Double(i)*36
        wave.move(to: NSPoint(x:x,y: 413-h/2))
        wave.line(to: NSPoint(x:x,y: 413+h/2))
    }
    wave.lineWidth = 16
    wave.lineCapStyle = .round
    NSColor(calibratedRed: 0.16,green: 0.42,blue: 0.72,alpha: 1).setStroke()
    wave.stroke()
    return true
}
let out = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
for size in [16,32,128,256,512] {
    for scale in [1,2] {
        let n = size * scale
        let bitmap = NSBitmapImageRep(bitmapDataPlanes:nil,pixelsWide:n,pixelsHigh:n,bitsPerSample:8,samplesPerPixel:4,hasAlpha:true,isPlanar:false,colorSpaceName:.deviceRGB,bytesPerRow:0,bitsPerPixel:0)!
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep:bitmap)
        canvas.draw(in:NSRect(x:0,y:0,width:n,height:n))
        NSGraphicsContext.restoreGraphicsState()
        let name = "icon_\(size)x\(size)\(scale == 2 ? "@2x" : "").png"
        try bitmap.representation(using:.png,properties:[:])!.write(to:out.appendingPathComponent(name))
    }
}
