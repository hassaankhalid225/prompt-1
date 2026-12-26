"use strict";
{
  const parts = location.pathname.split("/").filter(Boolean).slice(1).map(decodeURIComponent);
  const rpc = (name, body) => ask(`/rest/v1/rpc/${name}`, body);
  const lost = () => navigator.onLine === false;
  const zones = Intl.supportedValuesOf?.("timeZone") ?? [];
  const ownZone = Intl.DateTimeFormat().resolvedOptions().timeZone;
  let zone = ownZone;

  // Days are kept as "2027-01-12" in the visitor's zone.
  const dayOf = (at) => new Intl.DateTimeFormat("en-CA", { timeZone: zone, year: "numeric", month: "2-digit", day: "2-digit" }).format(new Date(at));
  const clock = (at) => new Intl.DateTimeFormat(undefined, { timeZone: zone, hour: "numeric", minute: "2-digit" }).format(new Date(at));
  const dayWords = (day) => new Intl.DateTimeFormat("en-GB", { timeZone: "UTC", weekday: "long", day: "numeric", month: "long" }).format(new Date(`${day}T00:00Z`));
  const moment = (at) => `${dayWords(dayOf(at))}, ${clock(at)}`;
  const zoneWords = () => zone.replaceAll("_", " ");
  const add = (day, days) => new Date(Date.parse(`${day}T00:00Z`) + days * 864e5).toISOString().slice(0, 10);
  const places = { video: "Video call", phone: "Phone call", person: "In person", later: "Details follow" };

  const failed = (again, words = "Something went wrong. Please try again.") =>
    show(lost() ? "You are offline" : "Something went wrong",
      h("p", null, lost() ? "Connect to the internet and try again." : words), press("Try again", again, "main"));

  /** The calendar and the times of a day. */
  function picker({ times, ahead, pick, chosen }) {
    const box = h("div");
    let month = null;
    let day = chosen ? dayOf(chosen) : null;
    let free = null;

    async function load(first) {
      month = first;
      free = null;
      draw();
      const last = add(first, 42);
      const found = await times(add(first, -1), last);
      if (month !== first) return;
      free = Map.groupBy ? Map.groupBy(found, dayOf) : found.reduce((m, t) => m.set(dayOf(t), [...(m.get(dayOf(t)) ?? []), t]), new Map());
      return free;
    }
    const open = async (first, focus) => {
      try {
        await load(first);
        if (!day || !free.has(day)) day = [...free.keys()].filter((d) => d.slice(0, 7) === month.slice(0, 7)).sort()[0] ?? null;
        draw(focus);
      } catch {
        box.replaceChildren(h("p", { class: "problem", role: "alert" }, lost() ? "You are offline. Connect to the internet to book." : "The times could not be loaded."),
          press("Try again", () => open(first), "main"));
      }
    };
    const step = (n) => {
      const d = new Date(`${month}T00:00Z`);
      d.setUTCMonth(d.getUTCMonth() + n);
      day = null;
      return open(d.toISOString().slice(0, 10), n < 0 ? "earlier" : "later");
    };

    function draw(focus) {
      const name = new Intl.DateTimeFormat("en-GB", { timeZone: "UTC", month: "long", year: "numeric" }).format(new Date(`${month}T00:00Z`));
      const today = dayOf(Date.now());
      const end = add(today, ahead + 1);
      const offset = (new Date(`${month}T00:00Z`).getUTCDay() + 6) % 7;
      const next = new Date(`${month}T00:00Z`);
      next.setUTCMonth(next.getUTCMonth() + 1);
      const count = Math.round((next - Date.parse(`${month}T00:00Z`)) / 864e5);
      const cells = [...Array(offset).fill(null), ...Array.from({ length: count }, (_, i) => add(month, i))];
      const rows = [];
      for (let i = 0; i < cells.length; i += 7) rows.push(cells.slice(i, i + 7));
      const select = (d, keep) => { day = d; draw(keep); };
      const move = (event, d) => {
        const by = { ArrowLeft: -1, ArrowRight: 1, ArrowUp: -7, ArrowDown: 7 }[event.key];
        if (!by) return;
        event.preventDefault();
        for (let to = add(d, by); to.slice(0, 7) === month.slice(0, 7); to = add(to, Math.sign(by) * (Math.abs(by) === 7 ? 7 : 1))) {
          if (free?.has(to)) return select(to, to);
        }
      };
      const earlier = h("button", { type: "button", "aria-label": "Earlier month", "data-k": "earlier", disabled: month <= today.slice(0, 7) + "-01", onclick: () => step(-1) }, "‹");
      const later = h("button", { type: "button", "aria-label": "Later month", "data-k": "later", disabled: next.toISOString().slice(0, 10) > end, onclick: () => step(1) }, "›");
      const zonePick = h("details", null, h("summary", null, `Times are shown in ${zoneWords()}. Change`),
        h("label", { for: "zone" }, "Your time zone"),
        h("select", { id: "zone", onchange: (e) => { zone = e.target.value; day = null; open(`${dayOf(Date.now()).slice(0, 7)}-01`); } },
          [...new Set([zone, ownZone, ...zones])].map((z) => h("option", { value: z, selected: z === zone }, z.replaceAll("_", " ")))));
      const slots = free && day && free.get(day);
      box.replaceChildren(
        h("div", { class: "month" }, earlier, h("strong", { "aria-live": "polite" }, name), later),
        h("table", null,
          h("thead", null, h("tr", null, ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"].map((w) => h("th", { scope: "col" }, w)))),
          h("tbody", null, rows.map((row) => h("tr", null, row.map((d) => h("td", null, d && h("button", {
            type: "button", "data-k": d, disabled: !free?.has(d), "aria-pressed": free?.has(d) ? String(d === day) : null,
            "aria-label": `${dayWords(d)}${free?.has(d) ? "" : ", no free times"}`, onclick: () => select(d, d), onkeydown: (e) => move(e, d),
          }, String(Number(d.slice(8)))))))))),
        zonePick,
        !free ? h("p", { class: "soft" }, "Loading the free times…")
          : !slots ? h("p", { role: "status" }, month.slice(0, 7) === today.slice(0, 7) && free.size === 0 && ahead < 28 ? "No times are free right now. Please check again later." : "No times are free in this month.")
          : h("div", null, h("h2", null, dayWords(day)), h("ul", { class: "times" }, slots.map((t) => h("li", null, h("button", {
            type: "button", "aria-label": `${dayWords(day)}, ${clock(t)}`, onclick: () => pick(t),
          }, clock(t)))))),
      );
      if (focus) box.querySelector(`[data-k="${focus}"]`)?.focus();
    }
    open(`${(chosen ? dayOf(chosen) : dayOf(Date.now())).slice(0, 7)}-01`);
    return box;
  }

  // The page of a person ----------------------------------------------------------

  const gone = () => show("This booking page is not available.");

  async function start(name, slug) {
    try {
      const page = await rpc("booking_page", { name });
      if (!page) return gone();
      const kind = slug ? page.types.find((t) => t.slug === slug) : page.types.length === 1 ? page.types[0] : null;
      if (slug && !kind) {
        return show("This meeting type is not available.", h("p", null, h("a", { href: `/b/${page.name}` }, "See other meeting types")));
      }
      if (kind) return book(page, kind);
      show(page.person, page.business !== page.person && h("p", { class: "soft" }, page.business), page.intro && h("p", null, page.intro),
        h("h2", null, "Choose a meeting"),
        page.types.map((t) => h("a", { class: "card", href: `/b/${page.name}/${t.slug}` }, h("p", null, h("strong", null, t.name)),
          h("p", { class: "soft" }, `${t.minutes} minutes · ${places[t.place]}`), t.about && h("p", null, t.about))), foot(page));
    } catch {
      failed(() => start(name, slug));
    }
  }

  const foot = (page) => page.free && h("p", { class: "soft" }, "Sent with Tapish");

  function book(page, kind, typed = {}, problem) {
    const times = (first_day, last_day) => rpc("booking_times", { name: page.name, type: kind.slug, first_day, last_day }).then((t) => t ?? []);
    show(`${kind.name} with ${page.person}`,
      h("p", { class: "soft" }, `${kind.minutes} minutes · ${places[kind.place]}${kind.where ? ` · ${kind.where}` : ""}`),
      kind.about && h("p", null, kind.about),
      page.types.length > 1 && h("p", null, h("a", { href: `/b/${page.name}` }, "See other meeting types")),
      problem && h("p", { class: "problem", role: "alert" }, problem),
      h("h2", null, "Pick a time"),
      picker({ times, ahead: kind.ahead, chosen: typed.at, pick: (at) => details(page, kind, { ...typed, at }) }), foot(page));
  }

  function details(page, kind, typed) {
    const fields = {};
    const problems = {};
    const field = (id, label, node, required = true) => {
      node.id = id;
      if (typed[id] != null) node.value = typed[id];
      if (required) node.setAttribute("aria-required", "true");
      fields[id] = node;
      problems[id] = h("p", { class: "problem", id: `${id}-problem`, role: "alert" });
      node.setAttribute("aria-describedby", `${id}-problem`);
      node.addEventListener("input", () => mark(id, null));
      return [h("label", { for: id }, required ? label : `${label} (optional)`), node, problems[id]];
    };
    const extra = kind.questions.map((q, i) => field(`q${i}`, q.label,
      q.kind === "long" ? h("textarea", { rows: 4, maxlength: 2000 })
        : q.kind === "choice" ? h("select", null, h("option", { value: "" }, "Choose one"), q.options.map((o) => h("option", { value: o }, o)))
        : h("input", { type: q.kind === "phone" ? "tel" : "text", maxlength: 300 }), q.required));
    const trap = h("input", { type: "text", tabindex: "-1", autocomplete: "off", id: "website" });
    const general = h("p", { class: "problem", role: "alert" });
    const read = () => ({ at: typed.at, ...Object.fromEntries(Object.entries(fields).map(([id, node]) => [id, node.value])) });
    const mark = (id, words) => {
      problems[id].textContent = words ?? "";
      fields[id].toggleAttribute("aria-invalid", false);
      if (words) fields[id].setAttribute("aria-invalid", "true");
      return Boolean(words);
    };

    const send = async () => {
      const now = read();
      const wrong = [
        ["name", !now.name.trim() && "Please enter your name."],
        ["email", !/^[^@\s]+@[^@\s]+\.[^@\s.]+$/.test(now.email.trim()) && "Please enter a valid email address."],
        ...(kind.place === "phone" ? [["phone", now.phone.trim().length < 5 && "Please enter your phone number."]] : []),
        ["need", !now.need.trim() && `Please tell ${page.person} what you need.`],
        ...kind.questions.map((q, i) => [`q${i}`, q.required && !now[`q${i}`].trim() && "Please answer this question."]),
      ].filter(([id, words]) => mark(id, words || null));
      if (wrong.length) return fields[wrong[0][0]].focus();
      general.textContent = "";
      let answer;
      try {
        answer = await rpc("make_booking", {
          name: page.name, type: kind.slug, starts: now.at, zone,
          details: { name: now.name, email: now.email, phone: now.phone, need: now.need, website: trap.value, answers: kind.questions.map((_, i) => now[`q${i}`]) },
        });
      } catch {
        general.textContent = lost() ? "You are offline. Connect to the internet to book." : "Something went wrong and your booking was not made. Please try again.";
        return;
      }
      switch (answer.state) {
        case "sent": return sent(page, kind, now);
        case "booked":
          history.replaceState(null, "", `/b/manage/${answer.link}`);
          return manage(answer.link, "You are booked");
        case "taken": return book(page, kind, now, "That time was just taken. Please pick another.");
        case "off": return gone();
        case "form": return mark(answer.field in fields ? answer.field : "need", answer.field === "name" ? "Please write your name without a link or address." : "Please check this answer.");
        default: general.textContent = {
          most: `This email address already has the most bookings it can hold with ${page.person}. Change or cancel one first.`,
          tries: "Too many tries. Please wait a few minutes and try again.",
          person: "We could not confirm that you are a person. Please try again.",
          cap: "No more times can be booked today. Please try again tomorrow.",
        }[answer.state] ?? "Something went wrong and your booking was not made. Please try again.";
      }
    };

    show("Your details",
      h("div", { class: "card" }, h("p", null, h("strong", null, `${kind.name} with ${page.person}`)), h("p", null, moment(typed.at)), h("p", { class: "soft" }, zoneWords())),
      press("Change time", () => book(page, kind, read()), "plain"),
      h("form", { novalidate: true, onsubmit: (e) => { e.preventDefault(); submit.click(); } },
        field("name", "Name", h("input", { type: "text", autocomplete: "name", maxlength: 120 })),
        field("email", "Email", h("input", { type: "email", autocomplete: "email", maxlength: 254 })),
        kind.place === "phone" && field("phone", `Phone number. ${page.person} calls you on it`, h("input", { type: "tel", autocomplete: "tel", maxlength: 40 })),
        field("need", "What do you need?", h("textarea", { rows: 4, maxlength: 2000 })), extra,
        h("div", { class: "extra", "aria-hidden": "true" }, h("label", { for: "website" }, "Leave this empty"), trap)),
      h("p", { class: "soft" }, `Your details go to ${page.person} so they can prepare for the meeting.`,
        page.privacy && " ", page.privacy && h("a", { href: page.privacy, rel: "noopener noreferrer", target: "_blank" }, "Privacy policy")),
      general, foot(page));
    const submit = press("Book", send, "main");
    general.after(h("div", { class: "row" }, submit));
  }

  // The same words for every visitor: they never say whether an address is known.
  const sent = (page, kind, typed) => show("Check your email",
    h("div", { class: "card" }, h("p", null, h("strong", null, `${kind.name} with ${page.person}`)), h("p", null, moment(typed.at)), h("p", { class: "soft" }, zoneWords())),
    h("p", null, `Look for a message at ${typed.email.trim()}. It holds your booking details, or a link to confirm your booking. If it asks you to confirm, press the link within 30 minutes. After that the time is given up.`),
    h("p", { class: "soft" }, "No email? Check your spam folder, then book again."));

  // One booking --------------------------------------------------------------------

  const icsTime = (at) => new Date(at).toISOString().replace(/[-:]|\.\d+/g, "");
  const icsText = (text) => text.replace(/\\/g, "\\\\").replace(/\r\n?|\n/g, "\\n").replace(/([,;])/g, "\\$1");
  function saveFile(b) {
    const lines = ["BEGIN:VCALENDAR", "VERSION:2.0", "PRODID:-//Tapish//Booking//EN", "METHOD:PUBLISH", "BEGIN:VEVENT", `UID:${b.uid}@tapish`, `SEQUENCE:${b.moves}`,
      `DTSTAMP:${icsTime(Date.now())}`, `DTSTART:${icsTime(b.starts)}`, `DTEND:${icsTime(b.ends)}`, `SUMMARY:${icsText(`${b.title} with ${b.person}`)}`,
      `LOCATION:${icsText(whereWords(b))}`, "END:VEVENT", "END:VCALENDAR", ""];
    // A line holds at most 75 bytes. The next one starts with a space.
    const size = (letter) => new TextEncoder().encode(letter).length;
    const text = lines.map((line) => {
      let out = "", length = 0;
      for (const letter of line) {
        if (length + size(letter) > 74) [out, length] = [`${out}\r\n `, 0];
        out += letter;
        length += size(letter);
      }
      return out;
    }).join("\r\n");
    const url = URL.createObjectURL(new Blob([text], { type: "text/calendar" }));
    h("a", { href: url, download: "meeting.ics" }).click();
    setTimeout(() => URL.revokeObjectURL(url), 1000);
  }
  const whereWords = (b) => ({ video: b.where, phone: `${b.person} will call you on ${b.where}`, person: b.where, later: `${b.person} will send you the details` })[b.place];
  const again = (b) => b.page && h("p", null, h("a", { href: `/b/${b.page}` }, "Book another time"));
  const card = (b) => h("div", { class: "card" }, h("p", null, h("strong", null, `${b.title} with ${b.person}`)), h("p", null, moment(b.starts)), h("p", { class: "soft" }, zoneWords()));

  async function manage(link, title, view) {
    const act = async (action, more, title, after) => {
      let b;
      try {
        b = await rpc("booking_link", { link, action, ...more });
      } catch {
        return failed(() => manage(link), "Nothing was changed. Please try again.");
      }
      if (after?.(b)) return;
      draw(b, title);
    };
    const notMe = (b) => show(`Did you not book this meeting with ${b.person} on ${moment(b.starts)}?`,
      h("div", { class: "row" }, press("I did not book this", () => act("notMe", {}, "Done"), "main")));

    function draw(b, title) {
      switch (b.state) {
        case "unknown": return show("This link is not valid", h("p", null, "Check the link in your confirmation email."));
        case "expired": return show("This link has expired", h("p", null, "The time was not booked. You can book again."), again(b));
        case "lifted": return show("Thank you", h("p", null, `${b.person} can email this address again. The booking stays cancelled.`));
        case "notMe": return show(title ?? "This booking is already cancelled",
          h("p", null, `${title ? "The booking is cancelled, and " : ""}${b.person} will not email this address${title ? " again" : ""}.`),
          press("This was a mistake.", () => act("undoNotMe", {}), "plain"));
        case "cancelled": return show(title ?? "This booking was cancelled",
          h("p", null, `${b.title} with ${b.person}, ${moment(b.starts)}.`),
          !title && h("p", { class: "soft" }, `Cancelled on ${dayWords(dayOf(b.cancelled_at))}${b.cancelled_by === "member" ? ` by ${b.person}` : ""}.`), again(b));
        case "past": return show("This meeting has already taken place.", card(b), again(b));
        case "held": return show("Confirm your booking", card(b),
          b.held_moved && h("p", null, "You chose a new time after this email was sent. This is the time you are confirming."),
          h("div", { class: "row" }, press("Confirm my booking", () => act("confirm", {}, "You are booked", (b) => { if (b.link) { link = b.link; history.replaceState(null, "", `/b/manage/${b.link}`); } }), "main")));
      }
      if (b.link) link = b.link;
      const result = h("div");
      const minutes = Math.round((Date.parse(b.ends) - Date.parse(b.starts)) / 6e4);
      show(title ?? "Your booking", card(b),
        h("p", null, `${minutes} minutes`), h("p", null, b.place === "video" && /^https:\/\//.test(b.where) ? h("a", { href: b.where, rel: "noopener noreferrer" }, b.where) : whereWords(b)),
        b.note && h("p", null, b.note), b.email && h("p", { class: "soft" }, `We sent these details to ${b.email}.`),
        b.screen && h("p", null, "Save this page's link. You need it to change or cancel. ", press("Copy link", () => navigator.clipboard.writeText(`${location.origin}/b/manage/${link}`).then(() => { result.replaceChildren(h("p", { role: "status" }, "Copied.")); }), "plain")),
        b.can === "nothing" && h("p", null, `It is too late to change this booking online. To reach ${b.person}, reply to your confirmation email.`),
        b.can === "cancel" && h("p", null, "This booking has been moved 3 times. To change it again, reply to your confirmation email."),
        h("div", { class: "row" }, press("Add to calendar", () => saveFile(b)),
          b.can === "all" && b.type && press("Change time", () => move(b)),
          b.can !== "nothing" && press("Cancel booking", () => cancel(b))), result);
    }

    function move(b, problem) {
      const times = (first_day, last_day) => rpc("booking_times", { name: "", type: "", first_day, last_day, link }).then((t) => t ?? []);
      show("Pick a new time", card(b), problem && h("p", { class: "problem", role: "alert" }, problem),
        picker({ times, ahead: b.ahead, chosen: b.starts, pick: (at) => show(`Move to ${moment(at)}?`, h("p", { class: "soft" }, zoneWords()),
          h("div", { class: "row" }, press(`Move to ${moment(at)}`, () => act("move", { starts: at }, `Your booking is moved to ${moment(at)}.`, (b) => b.result === "taken" && (move(b, "That time was just taken. Please pick another."), true)), "main"),
            press("Pick another", () => move(b)))) }),
        press("Keep the time", () => draw(b), "plain"));
    }

    function cancel(b) {
      const reason = h("textarea", { id: "reason", rows: 3, maxlength: 300 });
      show(`Cancel your booking on ${moment(b.starts)}?`, h("label", { for: "reason" }, "Reason (optional)"), reason,
        h("div", { class: "row" }, press("Yes, cancel", () => act("cancel", { reason: reason.value }, "Your booking is cancelled."), "main"), press("Keep it", () => draw(b))));
    }

    try {
      const b = await rpc("booking_link", { link });
      if (view === "not-me" && ["held", "confirmed"].includes(b.state)) return notMe(b);
      draw(b, b.state === "confirmed" ? title : undefined);
    } catch {
      failed(() => manage(link, title, view));
    }
  }

  if (parts[0] === "manage" && parts[1]) manage(parts[1], undefined, location.search.slice(1));
  else if (parts[0]) {
    start(parts[0], parts[1]);
    reportable("page", parts[0], "Report this page");
  }
  else gone();
}
