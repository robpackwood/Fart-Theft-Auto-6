import Cocoa
import WebKit
let app = NSApplication.shared
app.setActivationPolicy(.prohibited)
let expressions = CommandLine.arguments.contains("--expressions")
let folder = expressions ? "Gas City - Expressions" : "Gas City - Cast"
let url = URL(fileURLWithPath: FileManager.default.currentDirectoryPath).appendingPathComponent("dist/"+folder+"/index.html")
let config = WKWebViewConfiguration()
config.websiteDataStore = WKWebsiteDataStore.nonPersistent()
let web = WKWebView(frame: NSRect(x:0,y:0,width:1366,height:970), configuration:config)
final class Driver: NSObject, WKNavigationDelegate {
    func webView(_ view: WKWebView,didFinish navigation: WKNavigation!) {
        view.evaluateJavaScript("""
        (() => {
        const get = key=>document.getElementById(key)
        if(get('lead')) {
            if(get('lead').children.length!==3 || get('shot').value!=='heartsSmile')return 'initial view'
            get('half').click()
            if(get('divider').hidden || get('slide').value!=='50')return 'expression slider'
            get('earlier').click()
            if(get('old').textContent!=='First fit' || !get('now').hidden)return 'fit labels'
            get('lead').value='The Finger'
            get('lead').dispatchEvent(new Event('change'))
            if(get('shot').value!=='fingerSmile' || !get('compare').hidden)return 'single pose'
            get('next').click()
            if(get('shot').value!=='fingerGlance')return 'glance'
            get('reference').click()
            if(get('art').hidden || get('art').naturalWidth!==3840)return 'illustration'
            get('play').click()
            if(get('clip').hidden || !get('art').hidden)return 'movie'
            get('play').click()
            get('shot').value='fingerFront'
            get('shot').dispatchEvent(new Event('change'))
            get('later').click()
            if(get('compare').hidden || !get('clip').hidden || !get('old').hidden)return 'return'
            return 'passed'
        }
        if(get('title').textContent!=='Back to back')return 'title'
        if(get('groups').children.length!==7 || frames.length!==63)return 'view count '+frames.length
        get('reference').click()
        if(get('art').hidden || get('art').naturalWidth!==3840)return 'reference'
        document.querySelector('[data-value="50"]').click()
        if(get('divider').hidden || get('slide').value!=='50')return 'slider'
        get('groups').children[1].click()
        if(get('title').textContent!=='On foot')return 'groups'
        get('next').click()
        if(get('title').textContent!=='Sunset run')return 'next'
        get('prev').click()
        if(get('title').textContent!=='On foot')return 'previous'
        get('play').click()
        if(get('clip').hidden)return 'video'
        get('play').click()
        if(!get('clip').hidden)return 'video exit'
        if(get('summary').rows.length!==3 || get('runs').rows.length<12)return 'report'
        get('groups').children[0].click()
        document.querySelector('[data-value="0"]').click()
        return "passed"
        })()
        """){ value,error in
            guard value as? String == "passed" else {print("FAIL",String(describing:value),String(describing:error));exit(1)}
            DispatchQueue.main.asyncAfter(deadline:.now()+1.0) {
                view.evaluateJavaScript("document.getElementById('before').naturalWidth===2560 && document.getElementById('after').naturalWidth===2560 && Array.from(document.querySelectorAll('#fullset img')).every(x=>x.naturalWidth===3024 && x.naturalHeight===1701) && document.documentElement.scrollWidth<=1366"){ value,error in
                    guard (value as? Bool)==true else {print("FAIL images",String(describing:error));exit(1)}
                    print("PASS title art, comparison labels, gallery controls, images and video toggle in",folder)
                    exit(0)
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
