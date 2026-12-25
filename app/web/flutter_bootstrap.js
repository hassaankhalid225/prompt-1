{{flutter_js}}
{{flutter_build_config}}

_flutter.loader.load({
  config: {
    // Fonts for other scripts come from our own address, never from a third
    // party. The files join when the app gets its host; until then such text
    // shows boxes on the web.
    fontFallbackBaseUrl: "fallback-fonts/",
  },
});
