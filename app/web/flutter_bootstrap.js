{{flutter_js}}
{{flutter_build_config}}

_flutter.loader.load({
  config: {
    // Fonts for other scripts come from our own address, never from a third
    // party: the host fetches them (vercel.json). On a computer without that
    // host such text shows boxes.
    fontFallbackBaseUrl: "fallback-fonts/",
  },
});

addEventListener("flutter-first-frame", () => document.getElementById("start")?.remove());
