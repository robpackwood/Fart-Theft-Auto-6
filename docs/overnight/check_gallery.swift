import Foundation
import ImageIO

// Read all local pairs, including images outside the first thumbnail row.
// Decoding one JPEG at a time keeps the memory budget independent of size.
let base = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
let folder = base.appendingPathComponent("dist/Gas City - Street Details")
let html = try String(contentsOf: folder.appendingPathComponent("index.html"), encoding: .utf8)
let payload = html.components(separatedBy: "const groups=")[1].components(separatedBy: ", el=id=>")[0]
let groups = try JSONSerialization.jsonObject(with: Data(payload.utf8)) as! [[Any]]
var ids = Set<String>()
let options = [kCGImageSourceShouldCacheImmediately: true] as CFDictionary
for group in groups {
    for item in group[1] as! [[String]] {
        let key = item[0]
        precondition(ids.insert(key).inserted, "Duplicate bookmark " + key)
        for end in ["-old.jpg", "-new.jpg"] {
            try autoreleasepool {
                let url = folder.appendingPathComponent("Views").appendingPathComponent(key + end)
                let data = try Data(contentsOf: url)
                guard data.suffix(2) == Data([0xff,0xd9]),
                      let input = CGImageSourceCreateWithData(data as CFData, nil),
                      let picture = CGImageSourceCreateImageAtIndex(input, 0, options),
                      picture.width == 2560 && picture.height == 1440,
                      CGImageSourceGetStatusAtIndex(input, 0) == .statusComplete else {
                    fatalError("Invalid image " + url.lastPathComponent)
                }
            }
        }
    }
}
let sources = html.components(separatedBy: "href=\"Source/").dropFirst()
var names = Set<String>()
for link in sources {
    let filename = String(link.prefix(while: { $0 != "\"" })).removingPercentEncoding!
    let url = folder.appendingPathComponent("Source").appendingPathComponent(filename)
    let bytes = try url.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0
    precondition(bytes>100 && filename.hasSuffix(".blend") && names.insert(filename).inserted, filename)
}
let readme = try String(contentsOf: base.appendingPathComponent("README.md"), encoding: .utf8)
let links = readme.components(separatedBy: "Gas%20City%20-%20Street%20Details/index.html#").dropFirst()
for link in links {
    let key = String(link.prefix(while: { $0 != ")" }))
    precondition(ids.contains(key), "Invalid README bookmark " + key)
}
print("PASS",groups.count,"collections,",ids.count*2,"decoded 1440p frames,",names.count,"Blender files and",links.count,"README bookmarks")
