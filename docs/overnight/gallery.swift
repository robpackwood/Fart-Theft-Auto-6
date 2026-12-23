import Cocoa
import WebKit
let app = NSApplication.shared
app.setActivationPolicy(.prohibited)
let url = URL(fileURLWithPath: FileManager.default.currentDirectoryPath).appendingPathComponent("dist/Gas City - Street Details/index.html")
let config = WKWebViewConfiguration()
config.websiteDataStore = WKWebsiteDataStore.nonPersistent()
let narrow = CommandLine.arguments.contains("--phone")
let web = WKWebView(frame: NSRect(x:0,y:0,width:narrow ? 390 : 1366,height:narrow ? 844 : 970), configuration:config)
final class Driver: NSObject, WKNavigationDelegate {
    func webView(_ view: WKWebView,didFinish navigation: WKNavigation!) {
        view.evaluateJavaScript("""
        (() => {
        const get = key=>document.getElementById(key)
        const subjects = document.querySelectorAll("#nav button")
        const menu=get("chapters")
        if(menu.options.length!==groups.length || !subjects.length || subjects.length>7)return 'navigation'
        const pick=i=>{menu.value=String(i);menu.dispatchEvent(new Event('change'))}
        for(const btn of subjects) {
            btn.click()
            if(btn.getAttribute("aria-pressed")!=="true" || menu.selectedOptions[0].parentElement.label!==btn.textContent)return 'topic'
        }
        if(get("stage").getBoundingClientRect().bottom>innerHeight)return "stage cropped"
        if(get("nav").scrollWidth>get("nav").clientWidth)return "subject overflow"
        if(groups.some(([name])=>name==="Gust Avenue · Day")){
            goToScene("avenuewalk")
            if(menu.selectedOptions[0].textContent!=="Gust Avenue · Day")return 'walking view'
            goToScene("stormnose02")
            if(get("name").textContent!=="Vortex V12")return 'rain lamp'
            pick(groups.findIndex(([name])=>name==='Wheels'))
            if(location.hash!=='#rim02')return 'car selection not preserved'
        }
        if(groups.some(([name])=>name==="River · Red tender")){
            goToScene("tenderhull")
            if(get("name").textContent!=="Alongside" || menu.selectedOptions[0].textContent!=="River · Red tender")return 'boat bookmark'
        }
        if(get("total").textContent!==groups.reduce((n,[,items])=>n+items.length,0)+' comparisons')return 'total'
        if(new Set(groups.flatMap(([,scenes])=>scenes.map(([id])=>id))).size!==groups.reduce((sum,[,s])=>sum+s.length,0))return 'duplicate view'
        if(groups.some(([name])=>name==='Rooftops')){
            goToScene('reserve')
            if(get('name').textContent!=='Rain reserve'||location.hash!=='#reserve')return 'scene link'
            goToScene('marinepier')
            if(!get('new').src.endsWith('marinepier-new.jpg'))return 'tower link'
            goToScene('invalid')
            if(get("name").textContent!==groups[0][1][0][1])return 'fallback'
        }
        const sources=get("sources").querySelectorAll("a")
        if(!sources.length||!Array.from(sources).every(link=>link.href.endsWith(".blend")))return "source links"
        for(let i=0;i<groups.length;i++){
            pick(i)
            if(menu.selectedOptions[0].textContent!==groups[i][0])return 'collection'
            if(document.querySelectorAll('#nav [aria-pressed="true"]').length!==1)return 'active subject'
            if(get("list").children.length!==groups[i][1].length)return "scene count"
            if(i===0 && get("name").textContent!==groups[i][1][0][1])return "opening view"
        }
        if(groups.some(([name])=>name==="Buildings") && sources.length<10)return "models"
        pick(groups.length-1)
        if(get("name").textContent!=="City Sedan") return "heading"
        if(get("list").children.length!==11) return "thumbnails"
        get("prev").click()
        if(get("name").textContent!=="Grocery Getaway")return "wrap backward"
        get("next").click()
        if(get("name").textContent!=="City Sedan")return "wrap forward"
        document.querySelector("[data-n='100']").click()
        if(get("slider").value!=="100" || !get("right").hidden) return "before"
        document.querySelector("[data-n='0']").click()
        if(get("slider").value!=="0" || !get("left").hidden) return "after"
        document.querySelector("[data-n='50']").click()
        if(get("stem").hidden || get("left").hidden || get("right").hidden)return "handle"
        get("list").children[2].click()
        if(get("name").textContent!=="Vortex V12")return "thumbnail selection"
        if(!get("open").href.endsWith("rim02-new.jpg"))return "full size"
        return "passed"
        })()
        """){ value,error in
            guard value as? String == "passed" else {print("FAIL",String(describing:value),String(describing:error));exit(1)}
            DispatchQueue.main.asyncAfter(deadline:.now()+1.0) {
                view.evaluateJavaScript("document.getElementById('old').naturalWidth===2560 && document.getElementById('new').naturalWidth===2560 && document.documentElement.scrollWidth<=innerWidth"){ value,error in
                    guard (value as? Bool)==true else {print("FAIL images",String(describing:error));exit(1)}
                    print("PASS Street Details gallery controls, matching 1440p images and viewport width", Int(web.frame.width))
                    if !CommandLine.arguments.contains("--snapshot") { exit(0) }
                    view.takeSnapshot(with:nil) { image, error in
                        guard let data=image?.tiffRepresentation,let bitmap=NSBitmapImageRep(data:data),
                            let png=bitmap.representation(using:.png, properties:[:]) else {exit(2)}
                        let path=".build-tools/overnight/gallery-\(Int(web.frame.width)).png"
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
