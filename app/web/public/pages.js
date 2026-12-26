"use strict";
// Shared by the pages for people without an account. Words of others only ever
// go in as text, never as HTML.

function h(tag, given, ...children) {
  const node = document.createElement(tag);
  for (const [name, value] of Object.entries(given ?? {})) {
    if (value == null || value === false) continue;
    if (name.startsWith("on")) node.addEventListener(name.slice(2), value);
    else if (name === "value") node.value = value;
    else node.setAttribute(name, value === true ? "" : value);
  }
  node.append(...children.flat(Infinity).filter((c) => c != null && c !== false));
  return node;
}

/** Shows a view and reads its title first. */
function show(title, ...children) {
  document.title = title;
  const heading = h("h1", { tabindex: "-1" }, title);
  document.getElementById("page").replaceChildren(heading, ...children.flat(Infinity).filter(Boolean));
  heading.focus();
}

async function ask(path, body) {
  const { url, key } = window.tapishServer;
  if (!url) throw new Error("no server");
  const response = await fetch(url + path, {
    method: "POST",
    headers: { "content-type": "application/json", apikey: key },
    body: JSON.stringify(body),
    signal: AbortSignal.timeout(20000),
  });
  if (!response.ok) throw new Error(String(response.status));
  const text = await response.text();
  return text ? JSON.parse(text) : null;
}

/** Runs what a button does once at a time. */
function press(label, run, kind) {
  const button = h("button", { type: "button", class: kind }, label);
  button.addEventListener("click", async () => {
    if (button.disabled) return;
    button.disabled = true;
    try {
      await run();
    } finally {
      button.disabled = false;
    }
  });
  return button;
}

/** Under the page: tells us about an unwanted email or a bad page. The link says whose it is. */
function reportable(kind, link, title) {
  if (!link || !window.tapishServer.url) return;
  const words = h("textarea", { id: "report", maxlength: 2000, rows: 4 });
  const problem = h("p", { class: "problem", role: "alert" });
  const box = h("details", null,
    h("summary", null, title),
    h("label", { for: "report" }, "What is wrong with it?"), words,
    h("p", { class: "soft" }, "This goes to the people who run Tapish, not to the sender."), problem,
    press("Send report", async () => {
      problem.textContent = "";
      if (!words.value.trim()) {
        problem.textContent = "Please write a few words.";
        return words.focus();
      }
      try {
        await ask("/rest/v1/rpc/report_abuse", { kind, link, words: words.value });
        box.replaceWith(h("p", { role: "status" }, "Thank you. A person at Tapish looks at it."));
      } catch {
        problem.textContent = "This did not work. Please try again later.";
      }
    }));
  document.body.append(h("footer", { class: "report" }, box));
}
