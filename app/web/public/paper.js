"use strict";
// The client's pages: a proposal (/p/), a contract (/c/), an invoice (/i/) and
// the portal with all of them (/portal/).
{
  const [place, link] = location.pathname.split("/").filter(Boolean);
  const rpc = (name, body) => ask(`/rest/v1/rpc/${name}`, body);
  const lost = () => navigator.onLine === false;
  const names = { proposal: "Proposal", contract: "Contract", invoice: "Invoice" };
  const letters = { proposal: "p", contract: "c", invoice: "i" };
  const sentences = {
    accept: "I accept this proposal and the prices in it.",
    sign: "I agree to sign this contract electronically, and I mean my electronic signature to have the same effect as one on paper. I can ask for a paper copy and can stop at any time before I sign.",
  };

  // Written as on the PDF (packages/paper/lib/src/writing.dart).
  const signs = { pointComma: [".", ","], spaceComma: ["\u00a0", ","], apostrophePoint: ["'", "."] };
  const writer = (style, dates, decimals, currency) => {
    const [group, point] = signs[style] ?? [",", "."];
    const number = (value, places) => {
      const digits = String(Math.abs(value)).padStart(places + 1, "0");
      const whole = digits.slice(0, digits.length - places).replace(/\B(?=(\d{3})+$)/g, group);
      return (value < 0 ? "-" : "") + whole + (places ? point + digits.slice(-places) : "");
    };
    const short = (value, places) => {
      while (places > 0 && value % 10 === 0) [value, places] = [value / 10, places - 1];
      return number(value, places);
    };
    const months = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"];
    return {
      amount: (minor) => number(minor, decimals),
      money: (minor) => `${currency}\u00a0${number(minor, decimals)}`,
      quantity: (n) => short(n, 3),
      rate: (n) => `${short(n, 3)}%`,
      percent: (n) => `${short(n, 2)}%`,
      hours: (n) => `${Math.floor(n / 60)}:${String(n % 60).padStart(2, "0")}`,
      day: (day) => {
        const [y, m, d] = day.slice(0, 10).split("-").map(Number);
        return ["monthNameDay", "monthDaySlash"].includes(dates) ? `${months[m - 1]} ${d}, ${y}` : dates === "iso" ? `${y} ${months[m - 1]} ${d}` : `${d} ${months[m - 1]} ${y}`;
      },
    };
  };

  const failed = (again) => show(lost() ? "You are offline" : "Something went wrong",
    h("p", null, lost() ? "Connect to the internet and try again." : "Nothing was changed. Please try again."), press("Try again", again, "main"));
  const wait = () => show("Too many tries", h("p", null, "Please wait a minute and load the page again."));
  const unknown = () => show("This link is not valid", h("p", null, "Check the link in the email, or ask the person who sent it for a new one."));

  /** Plain text: an empty line starts a paragraph, "- " a point of a list. */
  function text(words) {
    const out = [];
    let lines = [];
    let points = [];
    const end = () => {
      if (lines.length) out.push(h("p", null, lines.flatMap((l, i) => i ? [h("br"), l] : [l])));
      if (points.length) out.push(h("ul", null, points.map((p) => h("li", null, p))));
      [lines, points] = [[], []];
    };
    for (const line of String(words ?? "").split("\n")) {
      if (!line.trim()) end();
      else if (line.trimStart().startsWith("- ")) { if (lines.length) end(); points.push(line.trimStart().slice(2)); }
      else { if (points.length) end(); lines.push(line); }
    }
    end();
    return out;
  }

  /** A labelled field with room for what is wrong. */
  function field(id, label, node, help) {
    node.id = id;
    node.setAttribute("aria-describedby", `${id}-problem`);
    const problem = h("p", { class: "problem", id: `${id}-problem`, role: "alert" });
    node.addEventListener("input", () => mark(null));
    const mark = (words) => {
      problem.textContent = words || "";
      if (words) { node.setAttribute("aria-invalid", "true"); node.focus(); } else node.removeAttribute("aria-invalid");
      return Boolean(words);
    };
    const check = node.type === "checkbox";
    return { node, mark, view: check ? [h("label", { class: "check" }, node, h("span", null, label)), problem] : [h("label", { for: id }, label), help && h("p", { class: "soft" }, help), node, problem] };
  }

  /** A field to draw in. */
  function pad() {
    const canvas = h("canvas", { width: 600, height: 200, class: "pad", "aria-label": "Draw your signature here", role: "img" });
    let strokes = [];
    let stroke = null;
    const draw = () => {
      const c = canvas.getContext("2d");
      c.clearRect(0, 0, 600, 200);
      c.lineWidth = 3;
      c.lineCap = c.lineJoin = "round";
      c.strokeStyle = "#14181f";
      for (const s of strokes) {
        c.beginPath();
        c.moveTo(s[0], s[1]);
        for (let i = 2; i < s.length; i += 2) c.lineTo(s[i], s[i + 1]);
        c.stroke();
      }
    };
    const at = (e) => {
      const box = canvas.getBoundingClientRect();
      const fit = (n, most) => Math.min(most, Math.max(0, Math.round(n)));
      return [fit((e.clientX - box.left) * 600 / box.width, 600), fit((e.clientY - box.top) * 200 / box.height, 200)];
    };
    canvas.addEventListener("pointerdown", (e) => {
      e.preventDefault();
      canvas.setPointerCapture(e.pointerId);
      if (strokes.length < 100) strokes.push(stroke = at(e));
    });
    canvas.addEventListener("pointermove", (e) => {
      if (!stroke || strokes.flat().length > 8000) return;
      const [x, y] = at(e);
      if (Math.hypot(x - stroke.at(-2), y - stroke.at(-1)) < 2) return;
      stroke.push(x, y);
      draw();
    });
    for (const end of ["pointerup", "pointercancel"]) canvas.addEventListener(end, () => { stroke = null; });
    return { view: canvas, clear: () => { strokes = []; draw(); }, strokes: () => strokes.filter((s) => s.length >= 4) };
  }

  // One paper ------------------------------------------------------------------------

  function draw(d, note) {
    const name = names[d.kind];
    const title = `${name} ${d.number}`;
    const from = h("p", { class: "soft" }, `From ${d.business}`);
    const files = d.files.map((f) => h("p", null, h("a", { href: fileUrl("signed") }, `Download the signed contract${f.version > 1 ? ` (version ${f.version})` : ""}`)));
    if (d.state === "updating") return show(`${title} is being changed`, from, h("p", null, `${d.person} is working on a new version. You will get it when it is ready. This link stays the same.`));
    if (d.state === "void") return show(`${title} is cancelled`, from, h("p", null, d.kind === "invoice" ? "Please do not pay it." : "Nothing is asked of you."), d.reason && h("p", null, `The reason: ${d.reason}`));
    if (d.state === "old") {
      return show(title, from, h("p", null, `${words(d)} on ${writer(null, null, 2, "").day(d.date)}. The document is no longer shown here. ${d.person} can send you a copy.`));
    }

    const p = d.paper;
    const c = p.content;
    const w = writer(p.number_style, p.date_style, p.decimals, p.currency);
    const canAnswer = ["sent", "viewed"].includes(d.status) && d.kind !== "invoice";
    const picks = new Set((d.picked ?? c.items ?? []).filter((i) => i.optional && i.picked).map((i) => i.id));
    let totals = d.totals ?? p.totals;
    const totalBox = h("div", { "aria-live": "polite" });
    const drawTotals = () => totalBox.replaceChildren(sums(d, p, w, totals));

    const reckon = async () => {
      drawTotals();
      const now = [...picks].join();
      const found = await rpc("paper_total", { link, picks: [...picks] });
      if (now !== [...picks].join()) return;
      if (!found) return load();
      totals = found;
      drawTotals();
    };
    const state = {
      accepted: ["good", `Accepted on ${w.day(d.date)}. Thank you. ${d.person} has been told.`],
      declined: ["", `Declined on ${w.day(d.date)}.`],
      expired: ["", `This ${d.kind} was open until ${w.day(p.ends)}. Ask ${d.person} if you still want it.`],
      signed: ["good", `You signed this on ${w.day(d.date)}. ${d.person} signs next, and then you can get the finished contract here.`],
      complete: ["good", `Signed by everyone on ${w.day(d.date)}.`],
      paid: ["good", "This invoice is paid. Thank you."],
      overdue: ["bad", `${w.money(d.balance)} was due on ${w.day(p.ends ?? d.date)}.`],
      partial: ["", `${w.money(d.paid)} is paid. ${w.money(d.balance)} is due on ${w.day(p.ends ?? d.date)}.`],
    }[d.status];

    const lines = (side, ours) => [side.name, !ours && side.company !== side.name && side.company, ...(side.address ?? "").split("\n"), side.tax_id && `${side.tax_label || "Tax ID"} ${side.tax_id}`, side.email, side.phone].filter((l) => l && String(l).trim());
    const block = (label, all) => h("div", null, h("p", { class: "soft" }, label), h("p", null, all.flatMap((l, i) => i ? [h("br"), l] : [h("strong", null, l)])));

    const items = c.items ?? [];
    const amounts = totals.lines ?? [];
    show(p.title && d.kind !== "invoice" ? p.title : title,
      h("p", { class: "soft" }, [d.kind !== "invoice" && title, d.version > 1 && `version ${d.version}`, `from ${d.business}`].filter(Boolean).join(" · ")),
      note && h("p", { class: "note", role: "status" }, note),
      state && h("p", { class: `note ${state[0]}` }, state[1]),
      d.kind === "invoice" && !["paid", "partial", "overdue"].includes(d.status) && h("p", { class: "big" }, w.money(d.balance), p.ends && h("span", { class: "soft" }, ` due on ${w.day(p.ends)}`)),
      h("div", { class: "row" }, h("a", { class: "button", href: fileUrl(d.status === "complete" ? "signed" : "sent") }, d.status === "complete" ? "Download the signed contract" : "Download as PDF")),
      h("div", { class: "sides" }, block("From", lines(p.from, true)), block(d.kind === "invoice" ? "Bill to" : "For", lines(p.to)),
        h("div", null, p.issued && [h("p", { class: "soft" }, "Date"), h("p", null, w.day(p.issued))], p.ends && [h("p", { class: "soft" }, { proposal: "Valid until", contract: "Sign by", invoice: "Due" }[d.kind]), h("p", null, w.day(p.ends))],
          c.reference && [h("p", { class: "soft" }, "Reference"), h("p", null, c.reference)])),
      (c.sections ?? []).filter((s) => s.body || s.title).map((s, n) => [s.title && h("h2", null, d.kind === "contract" ? `${n + 1}. ${s.title}` : s.title), text(s.body)]),
      items.length > 0 && [h("h2", null, d.kind === "invoice" ? "What it is for" : "Price"),
        h("ul", { class: "items" }, items.map((item, n) => {
          const quantity = item.minutes != null ? `${w.hours(item.minutes)} hours × ${w.amount(item.price)}` : (item.qty ?? 1000) !== 1000 ? `${w.quantity(item.qty)}${item.unit ? ` ${item.unit}` : ""} × ${w.amount(item.price)}` : null;
          const about = h("span", null, h("strong", null, item.name), item.details && h("span", { class: "soft lines" }, item.details),
            [quantity, item.discount && (item.discount.percent != null ? `less ${w.percent(item.discount.percent)}` : `less ${w.amount(item.discount.minor)}`)].filter(Boolean).map((t) => h("span", { class: "soft lines" }, t)),
            item.optional && !(canAnswer && d.kind === "proposal") && h("span", { class: "soft lines" }, picks.has(item.id) ? "Option, chosen" : "Option, not included"));
          const price = h("span", { class: "price" }, w.amount(amounts[n] ?? 0));
          return h("li", null, item.optional && canAnswer && d.kind === "proposal"
            ? h("label", { class: "item" }, h("input", { type: "checkbox", checked: picks.has(item.id), onchange: (e) => { picks[e.target.checked ? "add" : "delete"](item.id); reckon().catch(() => failed(load)); } }), about, price)
            : h("div", { class: "item" }, about, price));
        })), totalBox],
      d.kind === "invoice" && !["paid"].includes(d.status) && pay(d, p, w),
      d.payments?.length > 0 && [h("h2", null, "Payments"), h("ul", { class: "items" }, d.payments.map((x) => h("li", null, h("div", { class: "item" }, h("span", null, `${{ payment: "Received", refund: "Paid back", writeOff: "Taken off" }[x.kind]} on ${w.day(x.on)}`), h("span", { class: "price" }, w.amount(x.minor))))))],
      c.notes && [h("h2", null, "Notes"), text(c.notes)],
      c.terms && [h("h2", null, "Terms"), text(c.terms)],
      d.signed.length > 0 && [h("h2", null, "Signatures"), d.signed.map((s) => h("p", null, h("strong", null, s.name), h("br"), h("span", { class: "soft" }, `signed on ${w.day(s.at)}`)))],
      files.length > 0 && d.status !== "complete" && files,
      canAnswer && (d.kind === "proposal" ? accept(d, w, () => totals, picks) : sign(d)),
      question(d), p.free && h("p", { class: "soft" }, "Sent with Tapish"));
    drawTotals();
  }

  const words = (d) => ({ accepted: "Accepted", declined: "Declined", complete: "Signed by everyone", paid: "Paid" })[d.status] ?? "Closed";
  const fileUrl = (want) => `${window.tapishServer.url}/functions/v1/papers?key=${link}&want=${want}`;

  function sums(d, p, w, t) {
    const c = p.content;
    const row = (label, value, big) => h("div", { class: big ? "item total" : "item" }, h("span", null, label), h("span", { class: "price" }, value));
    const taxes = t.taxes ?? [];
    return h("div", { class: "sums" },
      (t.discount > 0 || taxes.length > 0) && row("Subtotal", w.amount(t.subtotal)),
      t.discount > 0 && row(`Discount${c.discount?.percent != null ? ` ${w.percent(c.discount.percent)}` : ""}`, w.amount(-t.discount)),
      taxes.filter((x) => !x.withheld).map((x) => row(`${x.label} ${w.rate(x.rate)}`, w.amount(x.minor))),
      c.reverse && h("p", { class: "soft" }, c.reverse_note),
      row("Total", w.money(t.total), !(t.withheld || t.deducted)),
      taxes.filter((x) => x.withheld).map((x) => row(`${x.label} ${w.rate(x.rate)}, withheld by you`, w.amount(-x.minor))),
      (c.deducts ?? []).map((x) => row(`Less deposit paid (${x.number})`, w.amount(-x.minor))),
      Boolean(t.withheld || t.deducted) && row("Due", w.money(t.due), true),
      t.deposit > 0 && row("Deposit to begin", w.money(t.deposit)));
  }

  function pay(d, p, w) {
    const how = p.content.pay;
    const said = h("p", { role: "status" });
    const copy = (value) => press("Copy", () => navigator.clipboard.writeText(value).then(() => { said.textContent = `Copied: ${value}`; }, () => { said.textContent = "Copying is not allowed here."; }), "plain");
    const note = h("input", { type: "text", maxlength: 300 });
    const told = field("paid-note", "How and when did you pay? (optional)", note);
    const problem = h("p", { class: "problem", role: "alert" });
    return [how && h("h2", null, "How to pay"),
      how && h("div", { class: "card" }, (how.lines ?? []).map((l) => h("div", { class: "item" }, h("span", null, h("span", { class: "soft lines" }, l.label), l.value), copy(l.value))),
        h("div", { class: "item" }, h("span", null, h("span", { class: "soft lines" }, "Reference"), d.number), copy(d.number)), how.note && text(how.note)),
      how?.link && h("p", null, h("a", { class: "button", href: /^https:\/\//.test(how.link) ? how.link : null, target: "_blank", rel: "noopener noreferrer" }, "Pay online"), h("span", { class: "soft lines" }, `Opens ${host(how.link)}`)), said,
      d.says_paid ? h("p", { class: "soft" }, `You told ${d.person} on ${w.day(d.says_paid)} that this is paid.`)
        : h("details", null, h("summary", null, "I have paid this"), told.view, h("div", { class: "row" }, press(`Tell ${d.person}`, async () => {
          try {
            const next = await rpc("answer_paper", { link, action: "paid", details: { text: note.value, name: d.to_name } });
            if (next.result === "tooOften") return wait();
            draw(next, `${d.person} has been told and will check it.`);
          } catch { problem.textContent = lost() ? "You are offline." : "It was not sent. Please try again."; }
        }, "main")), problem)];
  }
  const host = (url) => { try { return new URL(url).host; } catch { return "another page"; } };

  function question(d) {
    const node = h("textarea", { rows: 3, maxlength: 2000 });
    const box = field("question", `Your question to ${d.person}`, node);
    const said = h("p", { role: "status" });
    return h("details", null, h("summary", null, "Ask a question"), box.view, h("div", { class: "row" }, press("Send the question", async () => {
      if (box.mark(!node.value.trim() && "Please write your question.")) return;
      try {
        const next = await rpc("answer_paper", { link, action: "ask", details: { text: node.value, name: d.to_name } });
        if (next.result !== "ok") return box.mark("You have asked several questions today. Please write an email.");
        node.value = "";
        said.textContent = `Your question is on its way to ${d.person}.`;
      } catch { box.mark(lost() ? "You are offline." : "It was not sent. Please try again."); }
    })), said);
  }

  /** What went wrong with an answer, or the new view of the paper. */
  function after(next, problem) {
    if (next.state === "unknown") return unknown();
    const said = {
      tooOften: "Too many tries. Please wait a minute and try again.", form: "Please fill in everything above.", signature: "Please type or draw your signature.",
      who: "This is not the email address this contract was sent to.", codeWrong: "This code is not right. Please check it.", codeOver: "This code has run out. Please ask for a new one.",
      noCode: "We could not send a code. Please write to the person who sent this.",
    }[next.result];
    if (said) { problem.textContent = said; return false; }
    if (next.result === "changed") return draw(next, "This document has changed since you opened it. Please read it again."), false;
    if (next.result === "state") return draw(next), false;
    return true;
  }
  const trouble = (problem) => { problem.textContent = lost() ? "You are offline. Nothing was sent." : "Something went wrong and nothing was sent. Please try again."; };

  function decline(d, more) {
    const reason = h("select", null, ["The price", "The timing", "I chose someone else", "I no longer need it", "Another reason"].map((o) => h("option", null, o)));
    const note = h("textarea", { rows: 2, maxlength: 500 });
    const problem = h("p", { class: "problem", role: "alert" });
    return h("details", null, h("summary", null, `Decline this ${d.kind}`), field("reason", "Reason", reason).view, field("reason-note", "Anything else? (optional)", note).view, problem,
      h("div", { class: "row" }, press("Decline", async () => {
        const who = more?.();
        if (who === null) return;
        try {
          const next = await rpc("answer_paper", { link, action: "decline", details: { version: d.version, name: d.to_name, reason: reason.value, text: note.value, ...who } });
          if (after(next, problem)) draw(next);
        } catch { trouble(problem); }
      })));
  }

  function accept(d, w, totals, picks) {
    const name = field("name", "Your full name", h("input", { type: "text", autocomplete: "name", maxlength: 120, value: d.to_name }));
    const agree = field("agree", sentences.accept, h("input", { type: "checkbox" }));
    const problem = h("p", { class: "problem", role: "alert" });
    return [h("h2", null, "Accept this proposal"), h("div", { class: "card" }, name.view, agree.view, problem,
      h("div", { class: "row" }, press("Accept", async () => {
        if (name.mark(name.node.value.trim().length < 2 && "Please enter your name.") || agree.mark(!agree.node.checked && "Please tick this to accept.")) return;
        try {
          const next = await rpc("answer_paper", { link, action: "accept", details: { version: d.version, name: name.node.value, agree: true, picks: [...picks], total: totals().total, sentence: sentences.accept } });
          if (after(next, problem)) draw(next);
        } catch { trouble(problem); }
      }, "main"))), decline(d)];
  }

  function sign(d) {
    let proof = null;
    const name = field("name", "Your full name", h("input", { type: "text", autocomplete: "name", maxlength: 120, value: d.to_name }));
    const email = field("email", "Your email address", h("input", { type: "email", autocomplete: "email", maxlength: 254 }), `The one this contract was sent to: ${d.to}`);
    const code = field("code", "The code from the email", h("input", { type: "text", inputmode: "numeric", autocomplete: "one-time-code", maxlength: 7 }));
    const codeSaid = h("p", { role: "status" });
    const typed = field("typed", "Type your name as your signature", h("input", { type: "text", maxlength: 100, class: "signature", autocomplete: "off" }));
    const drawn = pad();
    let drawing = false;
    const how = h("div");
    const read = field("read", "I have read the whole contract.", h("input", { type: "checkbox" }));
    const agree = field("agree", sentences.sign, h("input", { type: "checkbox" }));
    const problem = h("p", { class: "problem", role: "alert" });
    const put = () => how.replaceChildren(...(drawing ? [h("p", null, "Draw your signature"), drawn.view, h("div", { class: "row" }, press("Clear", () => drawn.clear()), press("Type it instead", () => { drawing = false; put(); }, "plain"))]
      : [typed.view, press("Draw it instead", () => { drawing = true; put(); }, "plain")]).flat(Infinity).filter(Boolean));
    put();
    const say = (action, details) => rpc("answer_paper", { link, action, details: { version: d.version, name: name.node.value, ...details } });
    const who = () => {
      if (d.code) { if (!proof) { code.mark("Please get a code and check it first."); return null; } return { proof }; }
      if (email.mark(!/^[^@\s]+@[^@\s]+\.[^@\s.]+$/.test(email.node.value.trim()) && "Please enter your email address.")) return null;
      return { email: email.node.value };
    };
    const whoView = d.code
      ? h("div", null, h("p", null, `To show that it is you, we send a code to ${d.to}.`), h("div", { class: "row" }, press("Send me a code", async () => {
        try { if (after(await say("code"), problem)) { problem.textContent = ""; codeSaid.textContent = "A code is on its way. It works for 10 minutes."; code.node.focus(); } } catch { trouble(problem); }
      })), code.view, h("div", { class: "row" }, press("Check the code", async () => {
        try {
          const next = await say("check", { code: code.node.value });
          if (after(next, problem)) { proof = next.proof; problem.textContent = ""; codeSaid.textContent = "The code is right."; whoView.querySelectorAll("button, input").forEach((n) => { n.disabled = true; }); }
        } catch { trouble(problem); }
      })), codeSaid)
      : h("div", null, email.view);
    return [h("h2", null, "Sign this contract"), h("div", { class: "card" }, name.view, whoView, how, read.view, agree.view,
      h("p", { class: "soft" }, "Your name, the time, your network address and your browser are kept with the contract as a record."), problem,
      h("div", { class: "row" }, press("Sign the contract", async () => {
        if (name.mark(name.node.value.trim().length < 2 && "Please enter your name.")) return;
        const me = who();
        if (!me) return;
        if (!drawing && typed.mark(typed.node.value.trim().length < 2 && "Please type your signature.")) return;
        if (read.mark(!read.node.checked && "Please tick this to sign.") || agree.mark(!agree.node.checked && "Please tick this to sign.")) return;
        try {
          const next = await say("sign", { ...me, read: true, agree: true, sentence: sentences.sign, signature: drawing ? { strokes: drawn.strokes() } : { typed: typed.node.value } });
          if (after(next, problem)) draw(next);
        } catch { trouble(problem); }
      }, "main"))), decline(d, who)];
  }

  async function load() {
    try {
      const d = await rpc("open_paper", { link });
      if (d.state === "tooOften") return wait();
      if (d.state === "unknown") return unknown();
      draw(d);
      // A person looks at it: seen for two seconds in front.
      let seen = 0;
      const timer = setInterval(() => {
        if (document.visibilityState !== "visible" || ++seen < 2) return;
        clearInterval(timer);
        rpc("answer_paper", { link, action: "seen" }).catch(() => {});
      }, 1000);
    } catch { failed(load); }
  }

  // The portal -------------------------------------------------------------------------

  const states = {
    sent: "Waiting for you", viewed: "Waiting for you", accepted: "Accepted", declined: "Declined", expired: "Out of date", signed: "Signed by you",
    complete: "Signed by everyone", partial: "Partly paid", paid: "Paid", overdue: "Overdue",
  };
  async function portal() {
    let d;
    try { d = await rpc("open_portal", { link }); } catch { return failed(portal); }
    if (d.state === "tooOften") return wait();
    if (d.state !== "open") return unknown();
    const w = (p) => writer(d.number_style, d.date_style, p?.decimals ?? 2, p?.currency ?? "");
    const open = ["sent", "viewed", "partial", "overdue"];
    const card = (p) => h("a", { class: "card", href: `/${letters[p.kind]}/${p.key}` },
      h("p", null, h("strong", null, p.kind === "invoice" ? `Invoice ${p.number}` : p.title), h("span", { class: "soft lines" }, `${p.kind === "invoice" ? "" : `${names[p.kind]} ${p.number} · `}${w().day(p.date)}`)),
      h("p", null, [p.kind === "invoice" ? w(p).money(open.includes(p.status) ? p.balance : p.total) : p.total > 0 && w(p).money(p.total), p.kind === "invoice" && open.includes(p.status) && p.ends && p.status !== "overdue" ? `due on ${w().day(p.ends)}` : states[p.status]].filter(Boolean).join(" · ")));
    const now = d.papers.filter((p) => open.includes(p.status));
    const rest = d.papers.filter((p) => !open.includes(p.status));
    show(d.business, h("p", { class: "soft" }, `The page of ${d.client}`),
      now.length > 0 && [h("h2", null, "Waiting for you"), now.map(card)],
      d.projects.length > 0 && [h("h2", null, "Projects"), d.projects.map((p) => h("div", { class: "card" },
        h("p", null, h("strong", null, p.name), h("span", { class: "soft lines" }, { active: "In progress", onHold: "On hold", completed: "Finished" }[p.status] + (p.ends && p.status === "active" ? ` · planned until ${w().day(p.ends)}` : ""))),
        h("progress", { max: 100, value: p.progress, "aria-label": `${p.name}, ${p.progress}% done` }), h("span", { class: "soft lines" }, `${p.progress}% done`),
        p.milestones.length > 0 && h("ul", { class: "steps" }, p.milestones.map((m) => h("li", null, `${m.done ? "✓ " : ""}${m.name}`, h("span", { class: "soft" }, m.done ? " · done" : m.due ? ` · ${w().day(m.due)}` : ""))))))],
      rest.length > 0 && [h("h2", null, "Earlier"), rest.map(card)],
      !d.papers.length && !d.projects.length && h("p", null, "There is nothing here yet."),
      (d.email || d.phone) && [h("h2", null, "Contact"), d.email && h("p", null, h("a", { href: `mailto:${d.email}` }, d.email)), d.phone && h("p", null, d.phone)],
      d.free && h("p", { class: "soft" }, "Sent with Tapish"));
  }

  if (!link) unknown();
  else if (place === "portal") portal();
  else {
    load();
    reportable("paper", link, "Report this document");
  }
}
