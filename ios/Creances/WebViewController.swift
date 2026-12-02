//  WebViewController.swift
//  Affiche l'application (Web/index.html, incluse dans l'appli) dans un WKWebView.
//  Les données restent sur l'iPhone (stockage local du WebView, persistant).

import UIKit
import WebKit
import UserNotifications

/// Sert les fichiers du dossier « Web » sous l'adresse app://local/…
/// (une vraie origine : le stockage local fonctionne et persiste entre les lancements).
final class LocalSchemeHandler: NSObject, WKURLSchemeHandler {
    static let scheme = "app"

    func webView(_ webView: WKWebView, start urlSchemeTask: WKURLSchemeTask) {
        guard let url = urlSchemeTask.request.url,
              let webDir = Bundle.main.resourceURL?.appendingPathComponent("Web") else {
            urlSchemeTask.didFailWithError(URLError(.badURL)); return
        }
        var path = url.path
        if path.isEmpty || path == "/" { path = "/index.html" }
        let fileURL = webDir.appendingPathComponent(String(path.dropFirst())).standardizedFileURL
        guard fileURL.path.hasPrefix(webDir.standardizedFileURL.path),
              let data = try? Data(contentsOf: fileURL) else {
            urlSchemeTask.didFailWithError(URLError(.fileDoesNotExist)); return
        }
        let mime: String
        switch fileURL.pathExtension.lowercased() {
        case "html": mime = "text/html"
        case "js":   mime = "application/javascript"
        case "css":  mime = "text/css"
        case "png":  mime = "image/png"
        case "json": mime = "application/json"
        default:     mime = "application/octet-stream"
        }
        let resp = HTTPURLResponse(url: url, statusCode: 200, httpVersion: "HTTP/1.1",
                                   headerFields: ["Content-Type": mime + "; charset=utf-8",
                                                  "Content-Length": String(data.count),
                                                  "Cache-Control": "no-cache"])!
        urlSchemeTask.didReceive(resp)
        urlSchemeTask.didReceive(data)
        urlSchemeTask.didFinish()
    }

    func webView(_ webView: WKWebView, stop urlSchemeTask: WKURLSchemeTask) {}
}

final class WebViewController: UIViewController, WKScriptMessageHandler, WKNavigationDelegate, WKUIDelegate {

    private var webView: WKWebView!
    private let red = UIColor(red: 0.78, green: 0.20, blue: 0.24, alpha: 1)

    /// Pont JavaScript : la page appelle déjà window.AndroidApp.notify / clearNotif / exit.
    /// On fournit le même objet, relié au code iOS.
    private let bridgeJS = """
    window.__APK = true; window.__IOS = true;
    (function(){
      var post = function(m){ try { window.webkit.messageHandlers.app.postMessage(m); } catch(e){} };
      window.AndroidApp = {
        notify: function(t, x){ post({cmd:'notify', title:String(t), text:String(x)}); },
        clearNotif: function(){ post({cmd:'clearNotif'}); },
        exit: function(){ post({cmd:'exit'}); }
      };
    })();
    """

    override func loadView() {
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .default()                 // stockage persistant
        config.setURLSchemeHandler(LocalSchemeHandler(), forURLScheme: LocalSchemeHandler.scheme)
        config.mediaTypesRequiringUserActionForPlayback = []  // sonnerie à l'ouverture
        config.allowsInlineMediaPlayback = true

        let ucc = WKUserContentController()
        ucc.addUserScript(WKUserScript(source: bridgeJS, injectionTime: .atDocumentStart, forMainFrameOnly: true))
        ucc.add(WeakHandler(self), name: "app")
        config.userContentController = ucc

        webView = WKWebView(frame: .zero, configuration: config)
        webView.navigationDelegate = self
        webView.uiDelegate = self
        webView.allowsBackForwardNavigationGestures = true   // balayage = retour (ferme les fenêtres)
        webView.scrollView.contentInsetAdjustmentBehavior = .never
        webView.isOpaque = false
        webView.backgroundColor = red
        webView.scrollView.backgroundColor = UIColor.systemBackground
        if #available(iOS 16.4, *) { webView.isInspectable = true }
        view = webView
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        webView.load(URLRequest(url: URL(string: "app://local/index.html")!))
    }

    override var preferredStatusBarStyle: UIStatusBarStyle { .lightContent }

    // MARK: messages venant de la page
    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        guard let body = message.body as? [String: Any], let cmd = body["cmd"] as? String else { return }
        switch cmd {
        case "notify":
            notify(title: body["title"] as? String ?? "Créances", text: body["text"] as? String ?? "")
        case "clearNotif":
            let c = UNUserNotificationCenter.current()
            c.removeAllDeliveredNotifications()
            setBadge(0)
        case "exit":
            // iOS ne permet pas de « quitter » : on renvoie à l'écran d'accueil (la page est déjà verrouillée).
            UIControl().sendAction(#selector(URLSessionTask.suspend), to: UIApplication.shared, for: nil)
        default: break
        }
    }

    private func notify(title: String, text: String) {
        let c = UNUserNotificationCenter.current()
        c.requestAuthorization(options: [.alert, .sound, .badge]) { ok, _ in
            guard ok else { return }
            c.getDeliveredNotifications { list in
                let content = UNMutableNotificationContent()
                content.title = title
                content.body = text
                content.sound = .default
                content.badge = NSNumber(value: list.count + 1)
                c.add(UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil))
            }
        }
    }

    private func setBadge(_ n: Int) {
        DispatchQueue.main.async {
            if #available(iOS 16.0, *) {
                UNUserNotificationCenter.current().setBadgeCount(n)
            } else {
                UIApplication.shared.applicationIconBadgeNumber = n
            }
        }
    }

    // MARK: liens externes (WhatsApp, téléphone, sites) → ouverts hors de l'appli
    func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction,
                 decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        guard let url = navigationAction.request.url else { decisionHandler(.allow); return }
        if url.scheme == LocalSchemeHandler.scheme || url.scheme == "about" || url.scheme == "data" || url.scheme == "blob" {
            decisionHandler(.allow); return
        }
        if navigationAction.navigationType == .linkActivated || navigationAction.targetFrame == nil {
            UIApplication.shared.open(url)
            decisionHandler(.cancel); return
        }
        decisionHandler(.allow)
    }

    // Recharge si le WebView a été arrêté par le système (mémoire)
    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) { webView.reload() }

    // Boîtes de dialogue JavaScript (alert / confirm)
    func webView(_ webView: WKWebView, runJavaScriptAlertPanelWithMessage message: String,
                 initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping () -> Void) {
        let a = UIAlertController(title: nil, message: message, preferredStyle: .alert)
        a.addAction(UIAlertAction(title: "OK", style: .default) { _ in completionHandler() })
        present(a, animated: true)
    }

    func webView(_ webView: WKWebView, runJavaScriptConfirmPanelWithMessage message: String,
                 initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping (Bool) -> Void) {
        let a = UIAlertController(title: nil, message: message, preferredStyle: .alert)
        a.addAction(UIAlertAction(title: "Annuler", style: .cancel) { _ in completionHandler(false) })
        a.addAction(UIAlertAction(title: "OK", style: .default) { _ in completionHandler(true) })
        present(a, animated: true)
    }
}

/// Évite une référence circulaire entre le WebView et le contrôleur.
private final class WeakHandler: NSObject, WKScriptMessageHandler {
    weak var target: WKScriptMessageHandler?
    init(_ t: WKScriptMessageHandler) { target = t }
    func userContentController(_ c: WKUserContentController, didReceive m: WKScriptMessage) {
        target?.userContentController(c, didReceive: m)
    }
}
