// Shows a push of Tapish when no page of it is open. It stores nothing and answers no request.
"use strict";
self.addEventListener("install", () => self.skipWaiting());
self.addEventListener("push", (event) => {
  let said = {};
  try {
    said = event.data.json();
  } catch {
    // A push without words we know still has to show something.
  }
  event.waitUntil(self.registration.showNotification("Tapish", {
    body: said.text || "Something happened in Tapish.",
    icon: "/icons/Icon-192.png",
    tag: said.tag || "tapish",
    data: { path: typeof said.path === "string" && /^\/(?!\/)/.test(said.path) ? said.path : "/notifications" },
  }));
});
self.addEventListener("notificationclick", (event) => {
  event.notification.close();
  const address = new URL(event.notification.data.path, self.location.origin).href;
  event.waitUntil((async () => {
    const pages = await self.clients.matchAll({ type: "window", includeUncontrolled: true });
    const page = pages.find((p) => new URL(p.url).origin === self.location.origin);
    if (!page) return self.clients.openWindow(address);
    // The open app goes there itself, without loading again.
    page.postMessage({ tapish: "open", path: event.notification.data.path });
    return page.focus();
  })());
});
