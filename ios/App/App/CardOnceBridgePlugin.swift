import Foundation
import UIKit
import WebKit
import Capacitor

/// CardOnceBridgePlugin — iOS counterpart of the Android shell's native surface
/// for CardOnce: `BillingBridge` (Play Billing) + `AndroidBridge` (file export
/// via saveTextFile / saveBlob + setBackDepth). A document-start user script
/// defines both objects with the exact JS-facing names/signatures the shipped
/// web core already calls; StoreKit 2 (product pro_unlock, $0.99
/// non-consumable) backs billing, and state is pushed through
/// `window.__onBilling` as a JSON string in the Android shape:
///   {"owned": <bool>, "status": ..., "price": "...", "debug": "..."}
/// The script also mirrors the Android shell's BLOB_SHIM (blob-anchor
/// downloads — CSV export + backup — are routed to saveBlob) and its inset
/// transport (the real safe-area insets are pushed into the page as the
/// --sat/--sab CSS vars through window.__setInsets). The core's promo-code
/// entry is cut from the iOS copy (Jim's 2026-12-02 ruling: promo-code entry
/// never ships on iOS), so the promo grant path has no writer on this
/// platform.
@objc(CardOnceBridgePlugin)
public class CardOnceBridgePlugin: CAPPlugin, CAPBridgedPlugin {

    public let identifier = "CardOnceBridgePlugin"
    public let jsName = "CardOnceBridge"
    public let pluginMethods: [CAPPluginMethod] = [
        CAPPluginMethod(name: "billingBuy", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "billingRestore", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "billingRefresh", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "saveTextFile", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "saveBlob", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "setBackDepth", returnType: CAPPluginReturnPromise)
    ]

    private static let shimJS = #"""
(function(){
  if (window.BillingBridge) return;
  function plugin(){ return window.Capacitor && window.Capacitor.Plugins && window.Capacitor.Plugins.CardOnceBridge; }
  function callNative(name, opts){ var p = plugin(); if (p && p[name]) { try { var r = p[name](opts || {}); if (r && r.catch) r.catch(function(){}); } catch(e){} } }
  window.__prBillingState = '';
  window.BillingBridge = {
    getState: function(){ callNative('billingRefresh', {}); return window.__prBillingState || ''; },
    refresh: function(){ callNative('billingRefresh', {}); },
    buy: function(){ callNative('billingBuy', {}); },
    restore: function(){ callNative('billingRestore', {}); }
  };
  window.AndroidBridge = {
    saveTextFile: function(name, content){ callNative('saveTextFile', {name: name || 'cardonce-export.txt', content: content || ''}); },
    saveBlob: function(b64, name){ callNative('saveBlob', {base64: b64 || '', name: name || 'cardonce-export.txt'}); },
    setBackDepth: function(d){ window.__backDepth = d; }
  };
  function blobToB64(blob, cb){ var r = new FileReader(); r.onload = function(){ cb(String(r.result).split(',')[1]); }; r.readAsDataURL(blob); }
  document.addEventListener('click', function(e){
    var a = e.target.closest ? e.target.closest('a[download]') : null;
    if (!a) return;
    var href = a.getAttribute('href') || '';
    if (href.indexOf('blob:') === 0) {
      e.preventDefault();
      fetch(href).then(function(r){ return r.blob(); }).then(function(b){
        blobToB64(b, function(b64){ try { window.AndroidBridge.saveBlob(b64, a.getAttribute('download') || 'cardonce-export.txt'); } catch(x){} });
      }).catch(function(){});
    }
  }, true);
  function pushInsets(){
    try {
      var probe = document.createElement('div');
      probe.style.cssText = 'position:fixed;left:0;top:0;width:0;padding-top:env(safe-area-inset-top);padding-bottom:env(safe-area-inset-bottom);visibility:hidden;pointer-events:none';
      document.documentElement.appendChild(probe);
      var cs = getComputedStyle(probe);
      var t = parseInt(cs.paddingTop, 10) || 0, b = parseInt(cs.paddingBottom, 10) || 0;
      probe.remove();
      if (window.__setInsets) window.__setInsets(t, b);
    } catch(e){}
  }
  document.addEventListener('DOMContentLoaded', pushInsets);
  window.addEventListener('resize', pushInsets);
  window.addEventListener('orientationchange', function(){ setTimeout(pushInsets, 300); });
})();
"""#

    private let store = StoreKitManager()

    override public func load() {
        if let webView = bridge?.webView {
            webView.configuration.userContentController.addUserScript(
                WKUserScript(source: CardOnceBridgePlugin.shimJS, injectionTime: .atDocumentStart, forMainFrameOnly: true))
        }
        store.onState = { [weak self] json in self?.pushBilling(json) }
        store.onToast = { [weak self] msg in self?.toast(msg) }
        store.refresh()
        NotificationCenter.default.addObserver(self, selector: #selector(appDidBecomeActive),
                                               name: UIApplication.didBecomeActiveNotification, object: nil)
        for delay in [2.0, 5.0] {
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
                guard let self else { return }
                self.pushBilling(self.store.stateJSON())
            }
        }
    }

    @objc private func appDidBecomeActive() {
        store.refresh()
        eval("window.__onNativeResume&&window.__onNativeResume()")
    }

    private func eval(_ js: String) {
        DispatchQueue.main.async { [weak self] in
            self?.bridge?.webView?.evaluateJavaScript(js, completionHandler: nil)
        }
    }

    private func jsStringLiteral(_ s: String) -> String {
        guard let data = try? JSONSerialization.data(withJSONObject: [s]),
              let arr = String(data: data, encoding: .utf8),
              arr.count >= 2 else { return "\"\"" }
        return String(arr.dropFirst().dropLast())
    }

    private func pushBilling(_ json: String) {
        eval("window.__prBillingState=\(jsStringLiteral(json));window.__onBilling&&window.__onBilling(\(jsStringLiteral(json)))")
    }

    private func toast(_ msg: String) {
        eval("window.toast&&window.toast(\(jsStringLiteral(msg)))")
    }

    @objc func billingBuy(_ call: CAPPluginCall) { store.buy(); call.resolve() }
    @objc func billingRestore(_ call: CAPPluginCall) { store.restore(); call.resolve() }
    @objc func billingRefresh(_ call: CAPPluginCall) { store.refresh(); call.resolve() }
    @objc func setBackDepth(_ call: CAPPluginCall) { call.resolve() }

    private func presentShare(items: [Any], _ call: CAPPluginCall) {
        DispatchQueue.main.async { [weak self] in
            guard let vc = self?.bridge?.viewController else { call.resolve(); return }
            let activity = UIActivityViewController(activityItems: items, applicationActivities: nil)
            if let pop = activity.popoverPresentationController {
                pop.sourceView = vc.view
                pop.sourceRect = CGRect(x: vc.view.bounds.midX, y: vc.view.bounds.midY, width: 0, height: 0)
            }
            vc.present(activity, animated: true, completion: nil)
            call.resolve()
        }
    }

    @objc func saveTextFile(_ call: CAPPluginCall) {
        let name = call.getString("name") ?? "cardonce-export.txt"
        let content = call.getString("content") ?? ""
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(name)
        do {
            try content.write(to: url, atomically: true, encoding: .utf8)
            presentShare(items: [url], call)
        } catch {
            presentShare(items: [content], call)
        }
    }

    @objc func saveBlob(_ call: CAPPluginCall) {
        let name = call.getString("name") ?? "cardonce-export.txt"
        let base64 = call.getString("base64") ?? ""
        guard let data = Data(base64Encoded: base64) else {
            presentShare(items: [base64], call)
            return
        }
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(name)
        do {
            try data.write(to: url, options: .atomic)
            presentShare(items: [url], call)
        } catch {
            call.resolve()
        }
    }
}
