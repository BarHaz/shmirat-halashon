import UIKit
import WebKit
import UserNotifications

/// The screens are the same local page as on Android (assets/index.html).
/// This class gives the page the phone's features, under the same name the page expects: Phone.
final class ViewController: UIViewController, WKNavigationDelegate, WKScriptMessageHandler {
    private static let privacy = "https://sites.google.com/view/shmirat-halashon"
    private static let source = "https://www.sefaria.org/Chafetz_Chaim"
    private static let board = UIColor(red: 0x19 / 255, green: 0x1C / 255, blue: 0x1B / 255, alpha: 1)

    private let store = Store.shared
    private var web: WKWebView!
    private var allowed = true

    override var preferredStatusBarStyle: UIStatusBarStyle { .lightContent }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = Self.board
        store.catchUp()

        let config = WKWebViewConfiguration()
        config.websiteDataStore = .nonPersistent()          // the page keeps nothing of its own
        config.dataDetectorTypes = []
        config.preferences.javaScriptCanOpenWindowsAutomatically = false
        let script = WKUserScript(source: bridgeScript(), injectionTime: .atDocumentStart, forMainFrameOnly: true)
        config.userContentController.addUserScript(script)
        config.userContentController.add(WeakHandler(self), name: "phone")

        web = WKWebView(frame: .zero, configuration: config)
        web.navigationDelegate = self
        web.isOpaque = false
        web.backgroundColor = Self.board
        web.scrollView.backgroundColor = Self.board
        web.scrollView.contentInsetAdjustmentBehavior = .never
        web.allowsLinkPreview = false
        web.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(web)
        let g = view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            web.topAnchor.constraint(equalTo: g.topAnchor),
            web.bottomAnchor.constraint(equalTo: g.bottomAnchor),
            web.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            web.trailingAnchor.constraint(equalTo: view.trailingAnchor),
        ])

        // Back: a swipe from the right edge, as in Hebrew apps on iPhone.
        let edge = UIScreenEdgePanGestureRecognizer(target: self, action: #selector(edgeSwipe(_:)))
        edge.edges = .right
        view.addGestureRecognizer(edge)

        if let page = Bundle.main.url(forResource: "index", withExtension: "html", subdirectory: "assets") {
            web.loadFileURL(page, allowingReadAccessTo: page.deletingLastPathComponent())
        }

        NotificationCenter.default.addObserver(self, selector: #selector(becameActive),
                                               name: UIApplication.didBecomeActiveNotification, object: nil)
    }

    // MARK: State for the page

    private func state() -> String {
        let s: [String: Any] = [
            "started": store.started, "index": store.index, "hour": store.hour, "minute": store.minute,
            "skip": store.skip, "allowed": allowed, "exact": true, "exactOn": true, "saved": store.saved,
            "finish": Int(store.plan.finish(now: Date()).timeIntervalSince1970 * 1000),
        ]
        guard let d = try? JSONSerialization.data(withJSONObject: s), let t = String(data: d, encoding: .utf8) else { return "{}" }
        return t
    }

    /// Phone.* as the page calls it. state() must answer at once, so the page keeps a copy
    /// that the app updates after every change.
    private func bridgeScript() -> String {
        """
        (()=>{let s=\(state());const post=(fn,arg)=>window.webkit.messageHandlers.phone.postMessage({fn:fn,arg:arg===undefined?null:arg});
        window.Phone={state:()=>JSON.stringify(s),
        start(){s.started=true;post("start")},
        pickTime(){post("pickTime")},
        setSkip(v){s.skip=!!v;post("setSkip",!!v)},
        continueFrom(i){s.index=i;post("continueFrom",i)},
        save(i){const a=s.saved?s.saved.split(","):[],k=a.indexOf(""+i);k<0?a.push(""+i):a.splice(k,1);s.saved=a.join(",");post("save",i)},
        test(){post("test")},share(t){post("share",String(t))},appSettings(){post("appSettings")},exact(){},later(){s.exact=true},
        _set(n){s=n}};})();
        """
    }

    private func push(refresh: Bool = true) {
        web.evaluateJavaScript("window.Phone&&Phone._set(\(state()));" + (refresh ? "window.refresh&&refresh()" : ""), completionHandler: nil)
    }

    private func update() {
        Notifier.reschedule(store)
        push()
    }

    @objc private func becameActive() {
        store.catchUp()
        Notifier.reschedule(store)
        UNUserNotificationCenter.current().getNotificationSettings { s in
            DispatchQueue.main.async {
                self.allowed = s.authorizationStatus != .denied
                self.push()
            }
        }
    }

    func showToday() {
        store.catchUp()
        push(refresh: false)
        web?.evaluateJavaScript("window.showToday&&showToday()", completionHandler: nil)
    }

    @objc private func edgeSwipe(_ g: UIScreenEdgePanGestureRecognizer) {
        if g.state == .ended { web.evaluateJavaScript("window.goBack&&goBack()", completionHandler: nil) }
    }

    // MARK: Calls from the page

    func userContentController(_ c: WKUserContentController, didReceive message: WKScriptMessage) {
        guard let body = message.body as? [String: Any], let fn = body["fn"] as? String else { return }
        let arg = body["arg"]
        switch fn {
        case "start":
            store.begin()
            UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { ok, _ in
                DispatchQueue.main.async {
                    self.allowed = ok
                    self.update()
                }
            }
            update()
        case "pickTime":
            let p = TimePicker(hour: store.hour, minute: store.minute) { [weak self] h, m in
                guard let self = self else { return }
                self.store.hour = h
                self.store.minute = m
                self.update()
            }
            present(p, animated: true)
        case "setSkip":
            store.skip = (arg as? Bool) ?? true
            Notifier.reschedule(store)
            push(refresh: false)
        case "continueFrom":
            if let i = arg as? Int { store.continueFrom(i) }
            Notifier.reschedule(store)
            push(refresh: false)
        case "save":
            if let i = arg as? Int, i >= 0, i < store.count { store.saved = Saved.toggle(store.saved, i) }
            push(refresh: false)
        case "test":
            UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { ok, _ in
                DispatchQueue.main.async {
                    self.allowed = ok
                    if ok { Notifier.test(self.store) }
                    self.push()
                }
            }
        case "share":
            guard let t = arg as? String else { return }
            let a = UIActivityViewController(activityItems: [t], applicationActivities: nil)
            a.popoverPresentationController?.sourceView = view
            present(a, animated: true)
        case "appSettings":
            if let u = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(u) }
        default:
            break
        }
    }

    // MARK: Links

    func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction,
                 decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        guard let url = action.request.url else { return decisionHandler(.cancel) }
        if url.isFileURL { return decisionHandler(.allow) }
        // Only the links that the app itself shows. The phone app opens, but nothing is called by itself.
        let s = url.absoluteString
        if s == Self.source || s == Self.privacy || s == "tel:100" || s == "tel:118" {
            UIApplication.shared.open(url)
        }
        decisionHandler(.cancel)
    }
}

/// Keeps the page from holding the screen in memory.
private final class WeakHandler: NSObject, WKScriptMessageHandler {
    weak var target: WKScriptMessageHandler?
    init(_ t: WKScriptMessageHandler) { target = t }
    func userContentController(_ c: WKUserContentController, didReceive m: WKScriptMessage) {
        target?.userContentController(c, didReceive: m)
    }
}

/// Choosing the time of the daily halacha.
final class TimePicker: UIViewController {
    private let picker = UIDatePicker()
    private let done: (Int, Int) -> Void

    init(hour: Int, minute: Int, done: @escaping (Int, Int) -> Void) {
        self.done = done
        super.init(nibName: nil, bundle: nil)
        var c = Calendar.current
        c.timeZone = .current
        picker.date = c.date(bySettingHour: hour, minute: minute, second: 0, of: Date()) ?? Date()
        if let sheet = sheetPresentationController { sheet.detents = [.medium()] }
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        view.semanticContentAttribute = .forceRightToLeft

        let title = UILabel()
        title.text = "שעת ההלכה היומית"
        title.font = .preferredFont(forTextStyle: .headline)
        title.textAlignment = .center

        picker.datePickerMode = .time
        picker.preferredDatePickerStyle = .wheels
        picker.locale = Locale(identifier: "he_IL")

        let save = UIButton(type: .system)
        save.setTitle("שמירה", for: .normal)
        save.titleLabel?.font = .preferredFont(forTextStyle: .headline)
        save.addTarget(self, action: #selector(saveTapped), for: .touchUpInside)

        let stack = UIStackView(arrangedSubviews: [title, picker, save])
        stack.axis = .vertical
        stack.spacing = 16
        stack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 24),
            stack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24),
            stack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24),
        ])
    }

    @objc private func saveTapped() {
        let c = Calendar.current.dateComponents([.hour, .minute], from: picker.date)
        done(c.hour ?? 7, c.minute ?? 30)
        dismiss(animated: true)
    }
}
