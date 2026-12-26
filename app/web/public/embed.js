"use strict";
// Puts a form of Tapish into another website, where this script stands:
// <script src="https://…/public/embed.js" data-form="key" async></script>
{
  const script = document.currentScript;
  const home = new URL(script.src).origin;
  const frame = document.createElement("iframe");
  // Only the name of the campaign goes along. The rest of an address can hold private things.
  const campaign = new URLSearchParams(location.search).get("utm_campaign");
  frame.src = `${home}/f/${encodeURIComponent(script.dataset.form)}?embed=1${campaign ? `&utm_campaign=${encodeURIComponent(campaign)}` : ""}`;
  frame.title = script.dataset.title || "Contact form";
  frame.style.cssText = "width:100%;height:640px;border:0;color-scheme:light dark";
  script.after(frame);
  addEventListener("message", (event) => {
    if (event.origin !== home || event.source !== frame.contentWindow) return;
    const height = Number(event.data?.tapishHeight);
    if (height > 0 && height < 10000) frame.style.height = `${height}px`;
  });
}
