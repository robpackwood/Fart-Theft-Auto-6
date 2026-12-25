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
        if(build65.length!==4 || build65.flatMap(g=>g[1]).length!==14 || el('#collection').value!=='beta')return 'beta'
        if(build62.length!==8 || build62.flatMap(g=>g[1]).length!==21 || afterHours.length!==8)return 'round'
        const ids=sets.flatMap(([,items])=>items.map(([id])=>id))
        if(new Set(ids).size!==ids.length)return 'duplicate hash'
        for(const value of ['archive','previous','new','beta']){
            el('#collection').value=value
            el('#collection').dispatchEvent(new Event('change'))
            if(group!==starts[value])return 'collection'
            if(el('nav').children[group].hidden)return 'hidden selection'
        }
        for (const groupButton of document.querySelectorAll('nav button')) {
            groupButton.click()
            if(groupButton.hidden || el('#collection').value!==collection(group))return 'category'
            for(const shot of document.querySelectorAll("section button")){
                shot.click()
                if(shot.getAttribute('aria-pressed')!=="true" || pendingHash!=="#"+sets[group][1][index][0])return 'scene'
                if(index===0){
                    updateLink()
                    if(location.hash!=='#'+sets[group][1][0][0])return 'hash'
                }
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
                    self.checkCurrent(view)
                }
            }
        }
    }

    func checkCurrent(_ view: WKWebView) {
        view.callAsyncJavaScript("""
        const ready = async path => {
            const frame = new Image()
            frame.src = path
            await frame.decode()
            return [frame.naturalWidth,frame.naturalHeight].join('x')
        }
        for(const [,items] of [...build65,...build62,...afterHours]) {
            for(const [id] of items) {
                const size = await ready(source(id))
                if(pairs[id] && size!==await ready(pairs[id][0]))return id
            }
        }
        choose(0)
        updateLink()
        await Promise.all([el('#large').decode(),el('#earlier').decode()])
        if(location.hash!=='#65-slider-crossing')return 'beta link'
        choose(starts.new)
        updateLink()
        if(location.hash!=='#62-arcade')return 'earlier link'
        choose(starts.beta)
        updateLink()
        await Promise.all([el('#large').decode(),el('#earlier').decode()])
        return document.documentElement.scrollWidth<=innerWidth && location.hash==='#65-slider-crossing'
        """, in: nil, in: .page) { result in
            guard case .success(let value) = result, (value as? Bool)==true else {print("FAIL current", result);exit(1)}
            print("PASS Beta, Mission and After Hours gallery controls, images and viewport width", Int(web.frame.width))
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
let delegate = Driver()
web.navigationDelegate = delegate
web.loadFileURL(url, allowingReadAccessTo:url.deletingLastPathComponent())
DispatchQueue.main.asyncAfter(deadline:.now()+20) { print("Timeout");exit(2) }
app.run()
