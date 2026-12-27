// The web app's fonts are woff2, which Flutter does not read. The Mac reads them, so this writes the same tables back as plain .ttf.
// swift tools/fonts.swift <in.woff2> <out.ttf> [<in> <out> …]; run again only when a font of codes/frontend/src/fonts changes.
import CoreText
import Foundation

func bytes(_ value: UInt32) -> Data { withUnsafeBytes(of: value.bigEndian) { Data($0) } }
func bytes(_ value: UInt16) -> Data { withUnsafeBytes(of: value.bigEndian) { Data($0) } }

func checksum(_ data: Data) -> UInt32 {
  var sum: UInt32 = 0
  let whole = data + Data(count: (4 - data.count % 4) % 4)
  for at in stride(from: 0, to: whole.count, by: 4) {
    sum = sum &+ whole[at..<at + 4].reduce(UInt32(0)) { $0 << 8 | UInt32($1) }
  }
  return sum
}

func plain(_ font: CTFont) -> Data {
  // the list holds bare numbers in the place of pointers
  let found = CTFontCopyAvailableTables(font, [])!
  let tags = (0..<CFArrayGetCount(found)).map { UInt32(UInt(bitPattern: CFArrayGetValueAtIndex(found, $0))) }.sorted()
  let tables: [(UInt32, Data)] = tags.compactMap { tag in CTFontCopyTable(font, tag, []).map { (tag, $0 as Data) } }
  var power = 1, log = 0
  while power * 2 <= tables.count { power *= 2; log += 1 }
  var head = bytes(UInt32(0x0001_0000)) + bytes(UInt16(tables.count)) + bytes(UInt16(power * 16)) + bytes(UInt16(log)) + bytes(UInt16(tables.count * 16 - power * 16))
  var body = Data()
  let start = 12 + tables.count * 16
  for (tag, table) in tables {
    head += bytes(tag) + bytes(checksum(table)) + bytes(UInt32(start + body.count)) + bytes(UInt32(table.count))
    body += table + Data(count: (4 - table.count % 4) % 4)
  }
  return head + body
}

let names = Array(CommandLine.arguments.dropFirst())
for at in stride(from: 0, to: names.count - 1, by: 2) {
  let data = try Data(contentsOf: URL(fileURLWithPath: names[at]))
  guard let found = CTFontManagerCreateFontDescriptorFromData(data as CFData) else { print("cannot read \(names[at])"); exit(1) }
  let font = CTFontCreateWithFontDescriptor(found, 16, nil)
  let out = plain(font)
  try out.write(to: URL(fileURLWithPath: names[at + 1]))
  let axes = (CTFontCopyVariationAxes(font) as? [[CFString: Any]] ?? []).map { "\($0[kCTFontVariationAxisNameKey] ?? "") \($0[kCTFontVariationAxisMinimumValueKey] ?? "")–\($0[kCTFontVariationAxisMaximumValueKey] ?? "")" }
  print(names[at + 1], out.count, "bytes,", CTFontGetGlyphCount(font), "glyphs", axes)
}
