import AppKit

let directory = CommandLine.arguments[1]
let image = NSImage(size: NSSize(width: 1024, height: 1024))
image.lockFocus()
let background = NSBezierPath(roundedRect: NSRect(x: 40, y: 40, width: 944, height: 944), xRadius: 215, yRadius: 215)
NSColor(calibratedRed: 1.00, green: 0.14, blue: 0.26, alpha: 1).setFill()
background.fill()
let cream = NSColor.white
cream.setStroke()
let outer = NSBezierPath(ovalIn: NSRect(x: 205, y: 205, width: 614, height: 614)); outer.lineWidth = 15; outer.stroke()
let inner = NSBezierPath(ovalIn: NSRect(x: 300, y: 300, width: 424, height: 424)); inner.lineWidth = 40; inner.stroke()
cream.setFill()
let center = NSBezierPath(ovalIn: NSRect(x: 440, y: 440, width: 144, height: 144)); center.fill()
let star = NSBezierPath()
star.move(to: NSPoint(x: 770, y: 845)); star.line(to: NSPoint(x: 792, y: 787)); star.line(to: NSPoint(x: 850, y: 765)); star.line(to: NSPoint(x: 792, y: 743)); star.line(to: NSPoint(x: 770, y: 685)); star.line(to: NSPoint(x: 748, y: 743)); star.line(to: NSPoint(x: 690, y: 765)); star.line(to: NSPoint(x: 748, y: 787)); star.close(); star.fill()
image.unlockFocus()
let data = image.tiffRepresentation!
let bitmap = NSBitmapImageRep(data: data)!
try bitmap.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: directory).appendingPathComponent("icon_512x512@2x.png"))
