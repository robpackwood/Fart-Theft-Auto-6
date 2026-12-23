// Original subtitle ribbon for the logo animation, drawn over the movie.
import Foundation
import CoreGraphics
import CoreText
import ImageIO
import UniformTypeIdentifiers
let space = CGColorSpace(name: CGColorSpace.sRGB)!
let cg = CGContext(data:nil,width:1416,height:1111,bitsPerComponent:8,bytesPerRow:0,space:space,bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!
let fontURL = URL(fileURLWithPath:"assets/type/BarlowCondensed-BlackItalic.ttf")
let face = CGFont(CGDataProvider(url:fontURL as CFURL)!)!
let type = CTFontCreateWithGraphicsFont(face,62,nil,nil)
func color(_ rgb:Int) -> CGColor {
    CGColor(srgbRed:CGFloat((rgb>>16)&255)/255,green:CGFloat((rgb>>8)&255)/255,blue:CGFloat(rgb&255)/255,alpha:1)
}
let ink = color(0x43082b)
func edge(_ x:CGFloat)->CGFloat {let u=(x-329)/221;return 89-25*u*u}
func band(_ low:CGFloat,_ high:CGFloat, _ left:CGFloat,_ right:CGFloat) ->CGPath{
    let path = CGMutablePath()
    for i in 0...120 {
        let x=left+(right-left)*CGFloat(i)/120
        let pt=CGPoint(x:x,y:edge(x)+high)
        if i==0 {path.move(to:pt)}else{path.addLine(to:pt)}
    }
    for i in (0...120).reversed() {
        let x=left-10+(right-left-11)*CGFloat(i)/120
        path.addLine(to:CGPoint(x:x,y:edge(x)+low))
    }
    path.closeSubpath()
    return path
}
cg.scaleBy(x:1416/700,y:1111/549)
cg.setLineJoin(.round)
cg.addPath(band(-55,1,108,561))
cg.setFillColor(ink)
cg.setStrokeColor(ink)
cg.setLineWidth(8)
cg.drawPath(using:.fillStroke)
cg.saveGState()
cg.addPath(band(-51,0,108,561))
cg.clip()
let grad=CGGradient(colorsSpace:space,colors:[color(0x00a59f),color(0x1bfcd1),color(0x91ffed)] as CFArray,locations:[0,0.7,1])!
cg.drawLinearGradient(grad,start:CGPoint(x:250,y:4),end:CGPoint(x:250,y:89),options:[.drawsBeforeStartLocation,.drawsAfterEndLocation])
cg.restoreGState()
cg.addPath(band(-4,-2,115,553))
cg.setFillColor(color(0xeafffa))
cg.fillPath()
let text=Array("THE FINAL CUT".utf16)
var glyphs=[CGGlyph](repeating:0,count:text.count)
_ = CTFontGetGlyphsForCharacters(type,text,&glyphs,glyphs.count)
var sizes=[CGSize](repeating:.zero,count:glyphs.count)
let advance=CTFontGetAdvancesForGlyphs(type,.horizontal,glyphs,&sizes,glyphs.count)
let step=(359-advance)/CGFloat(glyphs.count-1)
var x:CGFloat=137
cg.setFillColor(ink)
for (i,glyph) in glyphs.enumerated(){
    if let path=CTFontCreatePathForGlyph(type,glyph,nil) {
        cg.saveGState()
        cg.translateBy(x:x,y:edge(x)-46)
        cg.rotate(by:atan(-50*(x-329)/(221*221)))
        cg.addPath(path)
        cg.fillPath()
        cg.restoreGState()
    }
    x+=sizes[i].width+step
}
for x:CGFloat in [124,515]{
    cg.move(to:CGPoint(x:x-7,y:edge(x)-26))
    cg.addLine(to:CGPoint(x:x+2,y:edge(x)-17))
    cg.addLine(to:CGPoint(x:x+7,y:edge(x)-26))
    cg.addLine(to:CGPoint(x:x-2,y:edge(x)-35))
    cg.fillPath()
}
let file=URL(fileURLWithPath:".build-tools/overnight/film/ribbon.png")
let output=CGImageDestinationCreateWithURL(file as CFURL,UTType.png.identifier as CFString,1,nil)!
CGImageDestinationAddImage(output,cg.makeImage()!,nil)
precondition(CGImageDestinationFinalize(output))
