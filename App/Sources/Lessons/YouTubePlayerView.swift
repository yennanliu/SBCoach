import SBCoachKit
import SwiftUI
import WebKit

/// The official YouTube embed player (privacy-enhanced mode). Videos are streamed, never downloaded.
struct YouTubePlayerView: UIViewRepresentable {
    let video: Video

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        let webView = WKWebView(frame: .zero, configuration: config)
        webView.scrollView.isScrollEnabled = false
        webView.isOpaque = false
        // The embed player expects an embedding origin, so wrap it in a tiny page.
        let html = """
        <!DOCTYPE html><html><head><meta name="viewport" content="width=device-width,initial-scale=1">
        <style>html,body{margin:0;height:100%;background:#000}iframe{border:0;width:100%;height:100%}</style>
        </head><body><iframe src="\(video.embedURL.absoluteString)"
        allow="autoplay; encrypted-media; picture-in-picture; fullscreen" allowfullscreen
        referrerpolicy="strict-origin-when-cross-origin"></iframe></body></html>
        """
        webView.loadHTMLString(html, baseURL: URL(string: "https://sbcoach.app"))
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {}
}
