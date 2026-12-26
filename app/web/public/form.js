"use strict";
// The contact form of a business (/f/key), also inside its own website (?embed=1).
{
  const link = decodeURIComponent(location.pathname.split("/").filter(Boolean)[1] ?? "");
  const query = new URLSearchParams(location.search);
  const embedded = query.get("embed") === "1";
  const opened = performance.now();
  const lost = () => navigator.onLine === false;
  if (embedded) {
    document.body.classList.add("embedded");
    if (parent !== window) {
      new ResizeObserver(() => parent.postMessage({ tapishHeight: Math.ceil(document.body.getBoundingClientRect().height) + 4 }, "*")).observe(document.body);
    }
  }

  // In a page of somebody else the focus stays where the visitor is.
  const view = (title, ...children) => embedded && !document.querySelector("form")
    ? document.getElementById("page").replaceChildren(h("h1", { tabindex: "-1" }, title), ...children.flat(Infinity).filter(Boolean))
    : show(title, ...children);

  const mistakes = {
    empty: "Please fill this in.", email: "Please check this email address.", name: "Please write your name without a link or address.", choice: "Please choose one from the list.",
    long: "This is too long.", number: "Please enter a number.", date: "Please enter a date.",
  };
  const input = { email: ["email", "email"], phone: ["tel", "tel"], name: ["text", "name"], company: ["text", "organization"], website: ["url", "url"], date: ["date", "off"] };
  const lines = (words) => String(words ?? "").split(/\n+/).filter((l) => l.trim()).map((l) => h("p", null, l));

  function build(page) {
    const { form, business } = page;
    const fields = form.fields.map((f) => {
      const id = `f-${f.id}`;
      const needed = f.required || f.kind === "name" || f.kind === "email";
      const problem = h("p", { class: "problem", id: `${id}-problem`, role: "alert" });
      const about = [f.help && `${id}-help`, `${id}-problem`].filter(Boolean).join(" ");
      const given = { id, "aria-describedby": about, "aria-required": needed ? "true" : null };
      const label = [f.label, !needed && h("span", { class: "soft" }, " (optional)")];
      const help = f.help && h("p", { class: "soft", id: `${id}-help` }, f.help);
      let node;
      let box;
      let read;
      if (f.kind === "tick") {
        node = h("input", { type: "checkbox", ...given });
        read = () => node.checked ? "Yes" : "";
        box = h("div", null, h("label", { class: "check", for: id }, node, h("span", null, label)), help, problem);
      } else if (f.kind === "choices") {
        const ticks = f.options.map((o) => h("input", { type: "checkbox", value: o }));
        node = ticks[0];
        read = () => ticks.filter((t) => t.checked).map((t) => t.value);
        box = h("fieldset", { "aria-describedby": about }, h("legend", null, label), help, ticks.map((t) => h("label", { class: "check" }, t, h("span", null, t.value))), problem);
      } else {
        if (f.options) {
          const names = f.kind === "budget" ? f.options.map((o, i) => [String(i), o.label]) : f.options.map((o) => [o, o]);
          node = h("select", given, h("option", { value: "" }, "Choose"), names.map(([value, name]) => h("option", { value }, name)));
        } else if (f.kind === "message" || f.kind === "long") node = h("textarea", { ...given, rows: 5, maxlength: 5000 });
        else {
          const [type, fill] = input[f.kind] ?? ["text", "off"];
          node = h("input", { ...given, type, autocomplete: fill, maxlength: 300, inputmode: f.kind === "number" ? "decimal" : null });
        }
        read = () => node.value.trim();
        box = h("div", null, h("label", { for: id }, label), help, node, problem);
      }
      const tell = (why) => {
        problem.textContent = why ? mistakes[why] ?? "Please check this." : "";
        node.setAttribute("aria-invalid", why ? "true" : "false");
      };
      // While typing: a line that goes away on leaving the field would move the button under the pointer.
      for (const event of ["input", "change"]) box.addEventListener(event, () => { if (problem.textContent) tell(""); });
      return { f, box, node, read, tell, needed };
    });
    const trap = h("input", { type: "text", name: "website2", tabindex: "-1", autocomplete: "off", "aria-hidden": "true" });
    const news = form.news && h("input", { type: "checkbox" });
    const failed = h("p", { class: "problem", role: "alert" });
    const check = page.check && h("div", { class: "person" });
    let person = "";
    let widget;
    if (check) {
      const script = h("script", { src: "https://challenges.cloudflare.com/turnstile/v0/api.js?render=explicit", async: true });
      script.addEventListener("load", () => {
        widget = window.turnstile.render(check, { sitekey: page.check, callback: (t) => { person = t; }, "expired-callback": () => { person = ""; } });
      });
      document.head.append(script);
    }
    const send = h("button", { type: "submit", class: "main" }, form.button);

    async function submit(event) {
      event.preventDefault();
      if (send.disabled) return;
      failed.textContent = "";
      const answers = {};
      let first;
      for (const field of fields) {
        const value = field.read();
        const why = field.needed && !value.length ? "empty" : field.node.type === "email" && !/^[^@\s]+@[^@\s]+\.[^@\s.]+$/.test(value) ? "email" : "";
        field.tell(why);
        if (why) first ??= field.node;
        if (value.length) answers[field.f.id] = value;
      }
      if (first) return first.focus();
      send.disabled = true;
      try {
        const { url, key } = window.tapishServer;
        const response = await fetch(`${url}/functions/v1/leads/form`, {
          method: "POST",
          headers: { "content-type": "application/json", apikey: key },
          body: JSON.stringify({ form: link, check: person, entry: {
            answers, website2: trap.value, seconds: Math.floor((performance.now() - opened) / 1000), news: !!news?.checked,
            utm: { campaign: query.get("utm_campaign") ?? "" },
          } }),
          signal: AbortSignal.timeout(20000),
        });
        if (!response.ok) throw new Error(String(response.status));
        const result = await response.json();
        if (result.state === "thanks") {
          return show(form.thanks_title, lines(form.thanks), form.link && h("p", null, h("a", { class: "button", href: form.link, rel: "noopener", target: embedded ? "_top" : null }, form.link_label)));
        }
        if (result.state === "closed") return closed();
        if (result.state === "tries") failed.textContent = "You have sent this form a few times already. Please try again later.";
        for (const field of fields) {
          const why = result.wrong?.[field.f.id];
          if (!why) continue;
          field.tell(why);
          first ??= field.node;
        }
        first?.focus();
      } catch {
        failed.textContent = lost() ? "You are offline. Your answers are still here. Try again when you are connected." : "This did not work. Your answers are still here. Please try again.";
      } finally {
        send.disabled = false;
        if (widget !== undefined) { person = ""; window.turnstile.reset(widget); }
      }
    }

    view(form.heading, lines(form.intro),
      h("form", { novalidate: true, onsubmit: submit }, fields.map((f) => f.box),
        h("div", { class: "extra", "aria-hidden": "true" }, h("label", null, "Leave this empty", trap)),
        news && h("label", { class: "check" }, news, h("span", null, form.news)), check, failed,
        h("div", { class: "row" }, send)),
      h("p", { class: "soft" }, `Your details go to ${business}. Tapish stores them for ${business}.${page.ai ? " They may be read by an AI service to sort this request." : ""}`),
      form.note && h("p", { class: "soft" }, form.note),
      form.privacy && h("p", { class: "soft" }, h("a", { href: form.privacy, rel: "noopener", target: "_blank" }, `Privacy policy of ${business}`)),
      page.tapish && h("p", { class: "soft" }, "Made with Tapish"));
    document.title = `${form.heading} · ${business}`;
    if (!embedded) reportable("form", link, "Report this form");
  }

  const closed = () => view("This form is closed", h("p", null, "It takes no messages at the moment. Please contact the business another way."));

  async function start() {
    const { url, key } = window.tapishServer;
    try {
      if (!link || !url) throw new Error("none");
      const response = await fetch(`${url}/functions/v1/leads/form?key=${encodeURIComponent(link)}`, { headers: { apikey: key }, signal: AbortSignal.timeout(20000) });
      if (response.status === 404) return view("This form does not exist", h("p", null, "Check the address, or ask the business for a new one."));
      if (!response.ok) throw new Error(String(response.status));
      const page = await response.json();
      if (page.state === "open") build(page);
      else closed();
    } catch {
      if (!url) return view("This form does not exist", h("p", null, "Check the address, or ask the business for a new one."));
      view(lost() ? "You are offline" : "Something went wrong", h("p", null, lost() ? "Connect to the internet and try again." : "The form could not be loaded."), press("Try again", start, "main"));
    }
  }
  start();
}
