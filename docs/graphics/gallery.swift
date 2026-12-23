import Cocoa
import WebKit
let app = NSApplication.shared
app.setActivationPolicy(.prohibited)
let url = URL(fileURLWithPath: FileManager.default.currentDirectoryPath).appendingPathComponent("docs/graphics/index.html")
let config = WKWebViewConfiguration()
config.websiteDataStore = WKWebsiteDataStore.nonPersistent()
let narrow = CommandLine.arguments.contains("--phone")
let web = WKWebView(frame: NSRect(x:0,y:0,width:narrow ? 390 : 1366,height:narrow ? 844 : 970), configuration:config)
final class Driver: NSObject, WKNavigationDelegate {
    func webView(_ view: WKWebView,didFinish navigation: WKNavigation!) {
        view.evaluateJavaScript("""
        (() => {
        if(document.querySelectorAll('nav button').length!==sets.length) return 'nav'
        for (const groupButton of document.querySelectorAll('nav button')) {
            groupButton.click()
            for(const shot of document.querySelectorAll("section button")){
                shot.click()
                if(shot.getAttribute('aria-pressed')!=="true" || location.hash!=="#"+sets[group][1][index][0])return 'scene'
                const id=sets[group][1][index][0]
                if(pairs[id]){
                    if(el('#compare').hidden || el('#split').value!=="50")return 'comparison'
                    for(const value of [100,0,50]){
                        el('#split').value=value
                        el('#split').dispatchEvent(new Event('input'))
                        if(el('#frame').href!==(value>50?el('#earlier'):el('#large')).src)return 'split'
                    }
                }else if(!el('#compare').hidden)return 'single view'
            }
            el("#next").click()
            if(index!==0)return 'next'
            el("#prev").click()
            if(index!==sets[group][1].length-1)return 'prev'
            window.dispatchEvent(new KeyboardEvent("keydown",{key:"ArrowRight"}))
            if(index!==0)return 'keyboard'
            window.dispatchEvent(new KeyboardEvent("keydown",{key:"ArrowLeft"}))
            if(index!==sets[group][1].length-1)return 'keyboard'
        }
        choose(sets.length-1)
        return "passed"
        })()
        """){ value,error in
            guard value as? String == "passed" else {print("FAIL",String(describing:value),String(describing:error));exit(1)}
            DispatchQueue.main.asyncAfter(deadline:.now()+1.0) {
                view.evaluateJavaScript("['large','earlier'].every(id=>document.getElementById(id).naturalWidth===2560) && document.documentElement.scrollWidth<=innerWidth"){ value,error in
                    guard (value as? Bool)==true else {print("FAIL images",String(describing:error));exit(1)}
                    print("PASS Mission gallery controls, images and viewport width", Int(web.frame.width))
                    if !CommandLine.arguments.contains("--snapshot") { exit(0) }
                    view.takeSnapshot(with:nil) { image, error in
                        guard let data=image?.tiffRepresentation,let bitmap=NSBitmapImageRep(data:data),
                            let png=bitmap.representation(using:.png, properties:[:]) else {exit(2)}
                        let path=".build-tools/graphics/gallery-\(Int(web.frame.width)).png"
                        do {try png.write(to:URL(fileURLWithPath:path))} catch {print(error);exit(2)}
                        exit(0)
                    }
                }
            }
        }
    }
}
let delegate = Driver()
web.navigationDelegate = delegate
web.loadFileURL(url, allowingReadAccessTo:url.deletingLastPathComponent())
DispatchQueue.main.asyncAfter(deadline:.now()+20) { print("Timeout");exit(2) }
app.run()
