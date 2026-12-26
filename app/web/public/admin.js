"use strict";
// The panel for the staff of Tapish. It is a plain page: the server decides what
// it may read and change (supabase/migrations, "staff"). Words of customers only
// go in as text.

(() => {
  const { url, key } = window.tapishServer;
  const home = "/admin";
  const idleMinutes = 30;
  let session = JSON.parse(sessionStorage.getItem("staff") ?? "null");
  let me = null;
  let lastTouch = Date.now();

  // --- The server ---------------------------------------------------------------------

  const keep = (next) => {
    session = next;
    if (next) sessionStorage.setItem("staff", JSON.stringify(next));
    else sessionStorage.removeItem("staff");
  };

  async function call(path, body, { method = "POST", token = session?.access_token } = {}) {
    const response = await fetch(url + path, {
      method,
      headers: { "content-type": "application/json", apikey: key, ...(token ? { authorization: `Bearer ${token}` } : {}) },
      body: body === undefined ? undefined : JSON.stringify(body),
      signal: AbortSignal.timeout(30000),
    });
    const answer = await response.json().catch(() => null);
    if (!response.ok) throw Object.assign(new Error(answer?.message ?? answer?.msg ?? answer?.error_description ?? ""), { status: response.status, code: answer?.error_code });
    return answer;
  }

  const save = (s) => keep({ access_token: s.access_token, refresh_token: s.refresh_token, until: Date.now() + s.expires_in * 1000 });

  let renewing = null;
  async function rpc(name, body) {
    if (session && session.until < Date.now() + 60000) {
      renewing ??= call("/auth/v1/token?grant_type=refresh_token", { refresh_token: session.refresh_token }, { token: null }).then(save, () => keep(null)).finally(() => (renewing = null));
      await renewing;
    }
    if (!session) throw Object.assign(new Error("signed_out"), { door: true });
    try {
      return await call(`/rest/v1/rpc/${name}`, body ?? {});
    } catch (error) {
      if (["signed_out", "second_step", "not_staff", "suspended"].includes(error.message) || error.status === 401) error.door = true;
      throw error;
    }
  }
  const read = (what, ask = {}) => rpc("staff_read", { what, ask });

  // --- Words --------------------------------------------------------------------------

  const problems = {
    reason: "Give a reason of 10 to 500 characters.",
    until: "Choose an end date within 12 months.",
    below_plan: "Only a Super admin can go below the plan, and only for abuse.",
    limit: "This number is not possible.",
    moved_on: "Someone else changed this conversation. Load it again and read it first.",
    not_found: "This is not there any more. Load the page again.",
    owner_must_ask: "This person asked us to stop, so only they can ask to come off the list.",
    is_customer: "This address has a workspace. Staff need an address of their own.",
    exists: "This person is on the staff already.",
    yourself: "You cannot change your own access.",
    last_super: "At least one Super admin has to stay.",
    access_ended: "Support access has ended. Ask the owner if you still need it.",
    address: "This is not an email address.",
    role: "Your role does not allow this.",
    words: "Write something first.",
  };
  const wrong = (error) => problems[error.message] ?? "This did not work. Check your connection and try again.";

  const roles = { support: "Support", operator: "Operator", super: "Super admin" };
  const rank = { support: 1, operator: 2, super: 3 };
  const can = (role) => rank[me.role] >= rank[role];
  const plans = { trial: "Trial", free: "Free", pro: "Pro", team: "Team" };
  const states = {
    trial: "Trial", free: "Free", active: "Active", problem: "Payment problem", ends: "Ends", cancelled: "Ends", given: "Given by staff", suspended: "Suspended", deleted: "Deletion asked",
    new: "New", answered: "Answered", closed: "Closed", known: "Known", fixed: "Fixed", back: "Came back", ignored: "Ignored", invited: "Invited", expired: "Invite expired", unconfirmed: "Email not confirmed",
    queued: "Waiting", sending: "Sending", sent: "Sent", delivered: "Delivered", delayed: "Delayed", bounced: "Not delivered", complained: "Marked as spam", notSent: "Failed", failed: "Failed", cancelled_mail: "Cancelled", dropped: "Dropped", review: "In review", paused: "Paused", removed: "Removed",
  };
  const topics = { problem: "Something is not working", howto: "How to do something", plan: "Plan or payment", account: "Account or sign-in", abuse: "Abuse or safety", idea: "An idea" };
  const levels = { manual: "Manual", assisted: "Assisted", autopilot: "Autopilot" };
  const units = { drafts: "AI proposal drafts", messages: "Assistant messages", readings: "Lead readings", budget: "AI budget ($)", plan: "Plan" };
  const channels = { web: "Web", app_store: "App Store", play_store: "Google Play" };
  const actions = {
    note: "Added a note", account_note: "Added a note", pause_sending: "Paused sending", resume_sending: "Ended the pause of sending", ask_access: "Asked for support access", looked: "Looked at the workspace",
    give_plan: "Gave a plan", extend_trial: "Extended the trial", limit: "Set a limit", end_limit: "Ended a limit or plan", suspend: "Suspended", restore: "Restored", flag_room: "Set a feature for a workspace", set_flag: "Changed a feature",
    sign_out: "Signed out everywhere", account_suspend: "Suspended an account", account_restore: "Restored an account", set_ai: "Changed an AI setting", set_plan_limit: "Changed a plan limit", problem: "Changed an error",
    letter_again: "Sent an email again", letter_drop: "Dropped an email", block: "Blocked an address", unblock: "Unblocked an address", ticket_take: "Took a message", ticket_reply: "Answered a message", ticket_close: "Closed a message",
    staff_add: "Added staff", staff_role: "Changed a role", staff_suspend: "Suspended staff", staff_restore: "Restored staff", staff_remove: "Removed staff", staff_reset: "Reset a second step", searched_email: "Searched an address",
  };
  const number = new Intl.NumberFormat("en-US");
  const count = (n) => number.format(n ?? 0);
  const dollars = (micros) => new Intl.NumberFormat("en-US", { style: "currency", currency: "USD" }).format((micros ?? 0) / 1e6);
  const percent = (part, all) => (all >= 20 ? `${(part * 100 / all).toFixed(1)}%` : "Too few to rate");
  const clock = new Intl.DateTimeFormat("en-GB", { day: "numeric", month: "short", year: "numeric", hour: "2-digit", minute: "2-digit" });
  const calendar = new Intl.DateTimeFormat("en-GB", { day: "numeric", month: "short", year: "numeric" });
  const time = (at) => (at ? h("time", { datetime: at, title: new Date(at).toUTCString() }, clock.format(new Date(at))) : "Never");
  const day = (at) => (at ? h("time", { datetime: at, title: new Date(at).toUTCString() }, calendar.format(new Date(at))) : "None");
  const ago = (at) => {
    if (!at) return "None";
    const minutes = Math.max(0, Math.round((Date.now() - new Date(at)) / 60000));
    return minutes < 60 ? `${minutes} min` : minutes < 2880 ? `${Math.round(minutes / 60)} hours` : `${Math.round(minutes / 1440)} days`;
  };
  const mark = (state) => h("span", { class: `mark ${["problem", "suspended", "bounced", "complained", "failed", "notSent", "back", "deleted"].includes(state) ? "bad" : ["active", "delivered", "sent", "fixed"].includes(state) ? "good" : ""}` }, states[state] ?? state ?? "");

  // --- Pieces -------------------------------------------------------------------------

  const link = (path, ...words) => h("a", { href: home + path, onclick: (e) => { if (e.metaKey || e.ctrlKey) return; e.preventDefault(); go(home + path); } }, words);
  const facts = (entries) => h("dl", { class: "facts" }, entries.filter(Boolean).map(([name, value]) => [h("dt", {}, name), h("dd", {}, value ?? "None")]));
  // Columns are [name, cell, isNumber].
  const table = (columns, rows, none) => rows?.length
    ? h("div", { class: "scroll" }, h("table", {},
      h("thead", {}, h("tr", {}, columns.map(([name, , n]) => name ? h("th", { scope: "col", class: n ? "n" : null }, name) : h("td", {})))),
      h("tbody", {}, rows.map((row) => h("tr", {}, columns.map(([, cell, n]) => h("td", { class: n ? "n" : null }, cell(row) ?? "")))))))
    : h("p", { class: "soft" }, none);
  const part = (title, ...children) => h("section", {}, h("h2", {}, title), children);
  const tile = (label, value, path) => {
    const inside = [h("span", {}, label), h("b", {}, value)];
    return path ? Object.assign(link(path, ...inside), { className: "tile" }) : h("div", { class: "tile" }, inside);
  };

  const query = () => Object.fromEntries(new URLSearchParams(location.search));
  // Fields are [name, label, options or null for a search].
  function filters(fields) {
    const now = query();
    const form = h("form", { class: "filters", role: "search", onsubmit: (e) => {
      e.preventDefault();
      const next = new URLSearchParams([...new FormData(form)].filter(([, v]) => v));
      go(`${location.pathname}?${next}`);
    } }, fields.map(([name, label, options]) => h("label", {}, label, options
      ? h("select", { name, onchange: () => form.requestSubmit() }, h("option", { value: "" }, name === "sort" ? "Newest" : "All"), Object.entries(options).map(([v, words]) => h("option", { value: v, selected: now[name] === v }, words)))
      : h("input", { type: "search", name, value: now[name] ?? "", autocomplete: "off" }))),
    fields.some(([, , o]) => !o) ? h("button", { type: "submit" }, "Search") : null);
    return form;
  }
  function pages(total) {
    const page = Number(query().page ?? 0);
    const at = (n) => press(n > page ? "Next 50" : "Previous 50", () => go(`${location.pathname}?${new URLSearchParams({ ...query(), page: n })}`));
    if (total <= 50 && !page) return null;
    return h("div", { class: "row" }, page ? at(page - 1) : null, h("span", { class: "soft" }, `${count(page * 50 + 1)} to ${count(Math.min(total, page * 50 + 50))} of ${count(total)}`), (page + 1) * 50 < total ? at(page + 1) : null);
  }

  // Asks before each change. Fields are [name, label, {options, type, value, min, max, check}].
  function change({ title, now, fields = [], says, button, action, target, reason = true, value = {} }) {
    const problem = h("p", { class: "problem", role: "alert" });
    const inputs = fields.map(([name, label, more = {}]) => more.check
      ? h("label", { class: "check" }, h("input", { type: "checkbox", name }), label)
      : h("label", {}, label, more.options
        ? h("select", { name }, Object.entries(more.options).map(([v, words]) => h("option", { value: v, selected: v === more.value }, words)))
        : more.type === "text" ? h("textarea", { name, maxlength: more.max ?? 2000, required: true }) : h("input", { name, type: more.type ?? "text", value: more.value ?? "", min: more.min, max: more.max, required: !more.free, autocomplete: "off" })));
    const send = h("button", { class: "main", type: "submit" }, button);
    const form = h("form", { onsubmit: async (e) => {
      e.preventDefault();
      send.disabled = true;
      problem.textContent = "";
      try {
        const given = { ...value };
        for (const [name, , more = {}] of fields) {
          const input = form.elements[name];
          given[name] = more.check ? input.checked : more.type === "number" ? Number(input.value) : more.type === "date" ? new Date(`${input.value}T23:59:59Z`).toISOString() : input.value;
        }
        await rpc("staff_change", { action, target: target ?? given.target, value: given, reason: reason ? form.elements.reason.value : "" });
        box.close();
        await draw();
      } catch (error) {
        if (error.door) { box.close(); return enter(error.message); }
        problem.textContent = wrong(error);
        send.disabled = false;
      }
    } },
    h("h2", { id: "ask" }, title), now ? h("p", { class: "soft" }, now) : null, says ? h("p", {}, says) : null, inputs,
    reason ? h("label", {}, "Reason", h("textarea", { name: "reason", minlength: 10, maxlength: 500, required: true })) : null,
    problem, h("div", { class: "row" }, send, h("button", { type: "button", onclick: () => box.close() }, "Cancel")));
    const box = h("dialog", { "aria-labelledby": "ask", onclose: () => box.remove() }, form);
    document.body.append(box);
    box.showModal();
  }
  const opens = (label, make, kind) => h("button", { type: "button", class: kind, onclick: () => change(make()) }, label);
  const nextMonth = () => new Date(Date.now() + 30 * 864e5).toISOString().slice(0, 10);
  const categories = { goodwill: "Goodwill", bug: "Making up for a bug", tester: "Tester", partner: "Partner", abuse: "Abuse" };
  const log = (rows) => table([["Time", (l) => time(l.at)], ["Who", (l) => l.by], ["What", (l) => actions[l.action] ?? l.action], ["Reason", (l) => l.reason]], rows, "Nothing was done yet.");
  const tickets = (rows) => table([["Message", (t) => link(`/support/${t.id}`, t.ref)], ["Topic", (t) => topics[t.topic]], ["State", (t) => mark(t.state)], ["Received", (t) => day(t.at)]], rows, "No messages.");
  const notes = (rows, action, target) => part("Notes of staff",
    rows.map((n) => h("div", { class: "said" }, h("span", { class: "soft" }, n.by, ", ", time(n.at)), n.words)),
    opens("Add a note", () => ({ title: "Add a note", says: "Only staff see it.", fields: [["words", "Note", { type: "text" }]], action, target, reason: false, button: "Add note" })));

  // --- Pages --------------------------------------------------------------------------

  const places = {
    "": ["Overview", async () => {
      const o = await read("overview");
      const most = Math.max(1, ...o.days.map((d) => d.accounts));
      const plan = (p) => o.plans[p] ?? 0;
      const sum = (list, field) => list.reduce((all, q) => all + q[field], 0);
      return [
        h("div", { class: "row" }, h("span", { class: "soft" }, "Updated ", time(o.at)), press("Refresh", draw)),
        o.alerts.length ? h("div", { role: "status" }, o.alerts.map((a) => h("p", { class: `note ${a.urgent ? "bad" : ""}` }, a.words))) : h("p", { class: "note good" }, "No alerts."),
        h("div", { class: "tiles" },
          tile("Workspaces", count(o.workspaces[3]), "/workspaces"), tile("Active in 7 days", count(o.active[1]), "/workspaces?sort=active"), tile("Accounts", count(o.accounts[3]), "/accounts"),
          tile("Paid plans", count(plan("pro") + plan("team")), "/subscriptions"), tile("Trials that end in 7 days", count(o.trials_ending), "/workspaces?state=trial"), tile("Payment problems", count(o.payment_problems), "/subscriptions?state=problem"),
          tile("Messages waiting", count(o.tickets.open), "/support?state=new"), tile("Abuse reports waiting", count(o.tickets.abuse), "/support?state=new&topic=abuse"), tile("Open errors", count(o.problems), "/errors?state=open"),
          tile("AI this month", dollars(o.ai.spent), "/ai"), tile("Emails in 24 hours", count(o.mail.day.sent), "/deliveries"), tile("Sending paused", count(o.paused_sending), "/automation")),
        h("div", { class: "columns" },
          part("New accounts, last 30 days",
            h("div", { class: "bars", "aria-hidden": "true" }, o.days.map((d) => h("i", { style: `height:${d.accounts / most * 100}%`, title: `${calendar.format(new Date(d.day))}: ${d.accounts}` }))),
            h("div", { class: "ends" }, h("span", {}, calendar.format(new Date(o.days[0].day))), h("span", {}, `Most in a day: ${most === 1 && !o.accounts[2] ? 0 : most}`), h("span", {}, "Today")),
            facts([["Accounts", `${count(o.accounts[0])} today, ${count(o.accounts[1])} in 7 days, ${count(o.accounts[2])} in 30 days`], ["Workspaces", `${count(o.workspaces[0])} today, ${count(o.workspaces[1])} in 7 days, ${count(o.workspaces[2])} in 30 days`],
              ["Active", `${count(o.active[0])} today, ${count(o.active[1])} in 7 days, ${count(o.active[2])} in 30 days`]])),
          part("Plans and Autopilot", facts([...Object.entries(plans).map(([k, words]) => [words, count(plan(k))]), ...Object.entries(levels).map(([k, words]) => [words, count(o.levels[k])]), ["Suspended", count(o.suspended)], ["Deletions asked for", link("/deletions", count(o.deletions))]])),
          part("AI", facts([["This month", `${dollars(o.ai.spent)} of ${dollars(o.ai.budget * 1e6)}`],
            ["Month end, estimated", dollars(o.ai.spent / new Date().getUTCDate() * new Date(Date.UTC(new Date().getUTCFullYear(), new Date().getUTCMonth() + 1, 0)).getUTCDate())], ["Today", dollars(o.ai.today)]]),
            table([["Workspace", (w) => link(`/workspaces/${w.id}`, w.name)], ["Plan", (w) => plans[w.plan]], ["Spent", (w) => dollars(w.micros), true]], o.ai.top, "No workspace used AI this month.")),
          part("Work that waits", facts([["Waiting", count(sum(o.queues, "waiting"))], ["Late", count(sum(o.queues, "late"))], ["Failed in 24 hours", count(sum(o.queues, "failed"))], ["Not delivered, 7 days", percent(o.mail.week.bounced, o.mail.week.sent)], ["Marked as spam, 7 days", percent(o.mail.week.spam, o.mail.week.sent)],
            ["Errors in 24 hours", count(o.problem_events)], ["Oldest message", o.tickets.oldest ? ago(o.tickets.oldest) : "None"]]))),
      ];
    }],
    workspaces: ["Workspaces", async (id) => (id ? workspace(id) : [
      filters([["words", "Name, ID or full email address"], ["plan", "Plan", plans], ["state", "State", { trial: "Trial", active: "Active", problem: "Payment problem", ends: "Ends", given: "Given by staff", free: "Free", suspended: "Suspended", deleted: "Deletion asked" }],
        ["level", "Autopilot", levels], ["mark", "Marks", { paused: "Sending paused", given: "Has a change by staff", access: "Support access on" }], ["sort", "Order", { active: "Last active", name: "Name" }]]),
      ...await (async () => {
        const found = await read("workspaces", query());
        return [table([["Name", (w) => [link(`/workspaces/${w.id}`, w.name.slice(0, 80)), h("span", { class: "soft" }, w.owner)]], ["Plan", (w) => plans[w.plan.plan]], ["State", (w) => [mark(w.plan.state), w.plan.until ? h("span", { class: "soft" }, "until ", day(w.plan.until)) : null]],
          ["Autopilot", (w) => levels[w.level]], ["People", (w) => count(w.people), true], ["Created", (w) => day(w.created_at)], ["Last active", (w) => day(w.active)], ["Country", (w) => w.country]], found.rows, "No workspaces match."), pages(found.count)];
      })()])],
    accounts: ["Accounts", async (id) => (id ? account(id) : [
      filters([["words", "ID or full email address"], ["state", "State", { active: "Active", unconfirmed: "Email not confirmed", suspended: "Suspended", deleted: "Deletion asked" }]]),
      ...await (async () => {
        const found = await read("accounts", query());
        return [table([["Name", (a) => [link(`/accounts/${a.id}`, a.name || a.email), h("span", { class: "soft" }, a.email)]], ["State", (a) => mark(a.state)], ["Workspaces", (a) => count(a.workspaces), true], ["Created", (a) => day(a.created_at)], ["Last sign-in", (a) => day(a.last_in)]], found.rows, "No accounts match."), pages(found.count)];
      })()])],
    subscriptions: ["Subscriptions", async () => {
      const found = await read("subscriptions", query());
      const t = found.totals;
      const value = t.pro_month * 15 + t.pro_year * 12 + t.team_month * 39 + t.team_year * 31;
      return [
        h("div", { class: "tiles" }, tile("Pro, monthly", count(t.pro_month)), tile("Pro, yearly", count(t.pro_year)), tile("Team, monthly", count(t.team_month)), tile("Team, yearly", count(t.team_year)), tile("Monthly value at list price", dollars(value * 1e6))),
        h("p", { class: "soft" }, "In US dollars, before tax, fees and the share of the stores. This is not income in the accounts. Refunds are made at the payment service, not here."),
        filters([["state", "State", { active: "Active", problem: "Payment problem", cancelled: "Ends" }]]),
        table([["Workspace", (s) => link(`/workspaces/${s.id}`, s.name)], ["Plan", (s) => `${plans[s.plan]}, ${s.period === "year" ? "yearly" : "monthly"}`], ["State", (s) => mark(s.state)], ["Bought", (s) => channels[s.channel]], ["Renews or ends", (s) => day(s.until)], ["Then", (s) => (s.next_plan ? plans[s.next_plan] : "")]], found.rows, "No subscriptions match."), pages(found.count),
        part("Why people left", table([["Day", (l) => day(l.at)], ["Plan", (l) => plans[l.plan]], ["Reason", (l) => l.reason], ["Words", (l) => l.words]], found.left, "Nobody left yet.")),
      ];
    }],
    support: ["Support", async (id) => (id ? ticket(id) : [
      filters([["state", "State", { new: "New", answered: "Answered", closed: "Closed" }], ["topic", "Topic", topics]]),
      ...await (async () => {
        const found = await read("tickets", query());
        return [table([["Message", (t) => [link(`/support/${t.id}`, t.ref), h("span", { class: "soft" }, t.words)]], ["Topic", (t) => topics[t.topic]], ["From", (t) => [t.email ?? "A public page or the app", h("span", { class: "soft" }, t.workspace)]], ["State", (t) => mark(t.state)], ["With", (t) => t.assigned], ["Waiting", (t) => (t.state === "new" ? ago(t.at) : "")]], found.rows, "No messages match."), pages(found.count)];
      })()])],
    errors: ["Errors", async (id) => (id ? problem(id) : [
      filters([["state", "State", { open: "Open", new: "New", back: "Came back", known: "Known", fixed: "Fixed", ignored: "Ignored" }], ["platform", "Platform", { android: "Android", ios: "iPhone", web: "Web", server: "Server", other: "Other" }]]),
      h("p", { class: "soft" }, "An error holds its kind and its place in the code, never words of a person. Errors are kept in Tapish's own database for 90 days."),
      ...await (async () => {
        const found = await read("problems", query());
        return [table([["Error", (p) => [link(`/errors/${p.id}`, p.kind), h("span", { class: "soft" }, p.place)]], ["Platform", (p) => p.platform], ["State", (p) => mark(p.state)], ["24 hours", (p) => count(p.day), true], ["7 days", (p) => count(p.week), true], ["People", (p) => count(p.people), true], ["Workspaces", (p) => count(p.workspaces), true], ["Last", (p) => time(p.last_at)]], found.rows, "No errors were recorded."), pages(found.count)];
      })()])],
    automation: ["Automation", async () => {
      const a = await read("automation");
      const rate = (r) => [["Automatic emails", count(r.automatic)], ["All emails", count(r.sent)], ["Not delivered", `${percent(r.bounced, r.sent)} (a workspace is paused at ${a.lines.bounces}%)`], ["Marked as spam", `${percent(r.spam, r.sent)} (a workspace is paused at ${a.lines.spam}%)`]];
      const list = [["Workspace", (w) => link(`/workspaces/${w.id}`, w.name)], ["Sent, 7 days", (w) => count(w.week.sent), true], ["Not delivered", (w) => percent(w.week.bounced, w.week.sent), true], ["Spam", (w) => percent(w.week.spam, w.week.sent), true]];
      return [
        h("div", { class: "tiles" }, Object.entries(levels).map(([k, words]) => tile(words, count(a.levels[k]), `/workspaces?level=${k}`)), tile("Paused by the app or staff", count(a.paused.length)), tile("Paused by their owner", count(a.by_people)), tile("Waiting for approval", count(a.waiting)), tile("Workspaces that let one wait 7 days", count(a.waiting_long))),
        h("div", { class: "columns" }, part("Last 24 hours", facts(rate(a.day))), part("Last 7 days", facts(rate(a.week)))),
        part("Sending is paused", table([...list, ["Why", (w) => ({ spam: "Marked as spam", bounces: "Not delivered", staff: "By staff" })[w.for]], ["Until", (w) => time(w.until)]], a.paused, "No workspace is paused.")),
        part("Near the line", table(list, a.near, "No workspace is near the line at which sending pauses.")),
      ];
    }],
    deliveries: ["Emails and work", async () => {
      const found = await read("deliveries", query());
      return [
        part("Work that waits", table([["Queue", (q) => q.name], ["Waiting", (q) => count(q.waiting), true], ["More than 15 minutes late", (q) => count(q.late), true], ["Oldest", (q) => (q.oldest && new Date(q.oldest) < Date.now() ? ago(q.oldest) : "")], ["Failed in 24 hours", (q) => count(q.failed), true]], found.queues, "")),
        found.failed.length ? part("Account emails that could not be sent", table([["Time", (l) => time(l.at)], ["To", (l) => l.email], ["Subject", (l) => l.subject], ["", (l) => (can("operator") ? h("div", { class: "row" },
          opens("Try again", () => ({ title: "Send this email again", says: l.subject, action: "letter_again", target: l.id, button: "Try again" })), opens("Drop", () => ({ title: "Drop this email", says: `${l.subject}. It will never be sent.`, action: "letter_drop", target: l.id, button: "Drop it" }))) : null)]], found.failed, "")) : null,
        h("h2", {}, "Emails"),
        filters([["words", "Full email address"], ["kind", "Kind", { email: "Single email", sequence: "Sequence", document: "Document", booking: "Booking", account: "From Tapish" }], ["state", "State", { queued: "Waiting", sent: "Sent", delivered: "Delivered", bounced: "Not delivered", complained: "Marked as spam", failed: "Failed", notSent: "Not sent" }]]),
        table([["Time", (d) => time(d.at)], ["Kind", (d) => ({ email: "Single email", sequence: "Sequence", document: "Document", booking: "Booking", account: "From Tapish" })[d.kind]], ["To", (d) => d.email], ["State", (d) => [mark(d.state), d.test ? h("span", { class: "soft" }, "Test mode, not delivered") : null]], ["Sent by", (d) => (d.automatic ? "The app" : "A person")], ["Workspace", (d) => (d.workspace ? link(`/workspaces/${d.workspace}`, "Open") : "")]], found.rows, "No emails match."),
        found.rows.length === 50 || Number(query().page) ? pages((Number(query().page ?? 0) + 1) * 50 + (found.rows.length === 50 ? 1 : 0)) : null,
      ];
    }],
    blocked: ["Blocked addresses", async () => {
      const found = await read("blocked", query());
      const reasons = { asked: "Asked us to stop all email", complained: "Marked an email as spam", bounced: "Could not be delivered", staff: "Added by staff" };
      const words = query().words;
      return [
        h("p", {}, "No workspace can write to an address on this list. Only a fingerprint of the address is kept."),
        filters([["words", "Full email address"]]),
        words ? h("p", { class: "note" }, found.found ? ["On the list since ", day(found.found.at), `: ${reasons[found.found.reason]}.`] : "Not on the list.") : null,
        can("operator") ? h("div", { class: "row" }, opens("Add an address", () => ({ title: "Add an address", fields: [["target", "Email address", { type: "email", value: words }], ["reason", "Why", { options: { asked: "The person asked us", staff: "Another reason" } }]], action: "block", button: "Add" })),
          found.found ? opens("Take it off", () => ({ title: "Take this address off the list", now: words, fields: ["asked", "complained"].includes(found.found.reason) ? [["owner_asked", "The owner of this address asked for this", { check: true }]] : [], says: "Name the message in which they asked.", action: "unblock", target: words, button: "Take it off" })) : null) : null,
        table([["Address", (n) => n.hint], ["Why", (n) => reasons[n.reason]], ["Since", (n) => day(n.at)], ["Added by", (n) => n.by_name || "The app"]], found.rows, "The list is empty."), pages(found.count),
      ];
    }],
    features: ["Features", async () => (await read("flags")).map((f) => {
      const now = { off: "Off for everyone", listed: "On for listed workspaces", share: `On for ${f.share}%`, all: "On for everyone" }[f.state];
      return h("section", { class: "card" },
        h("div", { class: "top" }, h("h2", { style: "margin:0" }, f.key), h("span", { class: `mark ${f.state === "off" ? "bad" : f.state === "all" ? "good" : ""}` }, now)),
        h("p", {}, f.words), h("p", { class: "soft" }, `On for ${count(f.on_for)} of ${count(f.of)} workspaces.`, f.least_version ? ` From version ${f.least_version}.` : ""),
        f.rooms.length ? table([["Workspace", (r) => link(`/workspaces/${r.id}`, r.name)], ["Own setting", (r) => (r.on ? "On" : "Off")]], f.rooms, "") : null,
        can("operator") ? h("div", { class: "row" },
          opens("Change", () => ({ title: `Change "${f.key}"`, now: `Now: ${now}.`, says: "Records made with this feature stay where they are.", fields: [["state", "State", { value: f.state, options: { all: "On for everyone", share: "On for a share of workspaces", listed: "On for listed workspaces", off: "Off for everyone" } }], ["share", "Share in percent", { type: "number", min: 0, max: 100, value: f.share }], ["least_version", "From app version (such as 1.4.0, or empty)", { value: f.least_version, free: true }]], action: "set_flag", target: f.key, button: "Apply" })),
          f.state === "off" ? null : opens("Turn off for everyone now", () => ({ title: `Turn off "${f.key}" for everyone`, now: `Now on for ${count(f.on_for)} workspaces.`, value: { state: "off" }, action: "set_flag", target: f.key, button: "Turn off" }))) : null,
        f.log.length ? h("details", {}, h("summary", {}, "History"), table([["Time", (l) => time(l.at)], ["Who", (l) => l.by], ["From", (l) => l.before?.state], ["To", (l) => l.after?.state], ["Reason", (l) => l.reason]], f.log, "")) : null);
    })],
    ai: ["AI", async () => {
      const a = await read("ai");
      const s = a.settings;
      const names = { budget_product: "Monthly budget of the product ($)", budget_free: "Monthly budget of a Free workspace ($)", budget_pro: "Monthly budget of a Pro workspace ($)", budget_team: "Monthly budget of a Team workspace ($)", requests_a_minute: "Requests a person can make in a minute", running_at_once: "Requests of a person at the same time", changes_a_draft: "Changes that belong to one draft", checks_an_hour: "Checks of a draft in an hour" };
      const setting = (k) => opens("Change", () => ({ title: names[k], now: `Now: ${count(s[k])}.`, fields: [["most", "New value", { type: "number", min: 0, value: s[k] }]], action: "set_ai", target: k, button: "Apply" }));
      return [
        h("p", { class: `note ${s.paused ? "bad" : "good"}` }, s.paused ? "AI is paused for everyone." : "AI is running."),
        can("super") ? h("div", { class: "row" }, s.paused ? opens("Resume AI", () => ({ title: "Resume AI for everyone", value: { most: 0 }, action: "set_ai", target: "paused", button: "Resume" })) : opens("Pause all AI", () => ({ title: "Pause AI for everyone", says: "Everything else in the app keeps working.", value: { most: 1 }, action: "set_ai", target: "paused", button: "Pause AI" }))) : null,
        part("This month", facts([["Spent", `${dollars(a.spent)} of ${dollars(s.budget_product * 1e6)}`], ["Ratings of the assistant, 30 days", `${count(a.ratings.good)} good, ${count(a.ratings.bad)} not good`]]),
          table([["Work", (t) => ({ read: "Reading a lead", draft: "Drafting a proposal", change: "Changing a draft", check: "Checking a draft", assist: "Assistant" })[t.task] ?? t.task], ["Model", (t) => t.model], ["Requests", (t) => count(t.requests), true], ["Failed", (t) => count(t.failed), true], ["Tokens in", (t) => count(t.tokens_in), true], ["Tokens out", (t) => count(t.tokens_out), true], ["Average cost", (t) => dollars(t.cost / t.requests), true], ["Total", (t) => dollars(t.cost), true]], a.tasks, "The real AI was not used this month.")),
        h("div", { class: "columns" },
          part("Budgets and speed", table([["Setting", ([k]) => names[k]], ["Value", ([k]) => count(s[k]), true], ["", ([k]) => (can("super") ? setting(k) : null)]], Object.entries(names), "")),
          part("What a plan holds in a month", table([["Limit", (l) => units[l.kind]], ["Plan", (l) => plans[l.plan]], ["Value", (l) => count(l.most), true], ["", (l) => (can("super") ? opens("Change", () => ({ title: `${units[l.kind]}, ${plans[l.plan]}`, now: `Now: ${count(l.most)} a month. This changes it for every ${plans[l.plan]} workspace.`, fields: [["most", "New value", { type: "number", min: 0, value: l.most }]], action: "set_plan_limit", target: `${l.plan}:${l.kind}`, button: "Apply" })) : null)]], a.limits, ""))),
        part("Answers people shared because they were not good", a.shared.length ? a.shared.map((x) => h("div", { class: "said" }, h("span", { class: "soft" }, time(x.at), x.words ? `. "${x.words}"` : ""), h("p", {}, h("b", {}, x.question)), x.answer)) : h("p", { class: "soft" }, "Nobody shared an answer.")),
        part("History", table([["Time", (l) => time(l.at)], ["Who", (l) => l.by], ["Setting", (l) => names[l.target] ?? l.target], ["From", (l) => String(l.before)], ["To", (l) => String(l.after)], ["Reason", (l) => l.reason]], a.log, "No setting was changed.")),
      ];
    }],
    deletions: ["Deletions", async () => [
      h("p", {}, "People delete their own account and workspace. After 30 days everything is removed by itself. Staff cannot stop it or make it faster."),
      table([["What", (d) => (d.kind === "account" ? "Account" : "Workspace")], ["Name", (d) => link(d.kind === "account" ? `/accounts/${d.id}` : `/workspaces/${d.id}`, d.name)], ["Asked", (d) => time(d.asked)], ["Removed after", (d) => [day(d.due), new Date(d.due) < Date.now() - 864e5 ? mark("problem") : null]]], await read("deletions"), "Nobody asked for a deletion."),
    ]],
    staff: ["Staff", async () => {
      const all = await read("staff");
      return [
        h("p", {}, "Staff sign in with a code by email and an authenticator app. Each change here is emailed to every Super admin."),
        h("div", { class: "row" }, opens("Add a person", () => ({ title: "Add a person", says: "They have 48 hours to sign in. The address must not have a workspace.", fields: [["target", "Email address", { type: "email" }], ["name", "Name"], ["role", "Role", { options: roles }]], action: "staff_add", button: "Add" }), "main")),
        table([["Name", (s) => [s.name, h("span", { class: "soft" }, `${s.number}, ${s.email}`)]], ["Role", (s) => roles[s.role]], ["State", (s) => mark(s.state)], ["Last seen", (s) => time(s.last_at)], ["", (s) => (s.me ? "You" : h("div", { class: "row" },
          opens("Role", () => ({ title: `Role of ${s.name}`, now: `Now: ${roles[s.role]}.`, fields: [["role", "New role", { options: roles, value: s.role }]], action: "staff_role", target: s.id, button: "Change role" })),
          opens("Reset second step", () => ({ title: `Reset the second step of ${s.name}`, says: "They are signed out and set up an authenticator app again. Talk to them first to be sure it is them.", action: "staff_reset", target: s.id, button: "Reset" })),
          s.state === "suspended" ? opens("Restore", () => ({ title: `Restore ${s.name}`, action: "staff_restore", target: s.id, button: "Restore" })) : opens("Suspend", () => ({ title: `Suspend ${s.name}`, action: "staff_suspend", target: s.id, button: "Suspend" })),
          opens("Remove", () => ({ title: `Remove ${s.name}`, action: "staff_remove", target: s.id, button: "Remove" }))))]], all, ""),
      ];
    }, "super"],
    log: ["Log", async () => {
      const found = await read("log", query());
      const file = async () => {
        const all = await read("log", { ...query(), all: true });
        const columns = ["at", "staff_no", "staff_name", "role", "action", "target", "workspace_id", "reason", "before", "after", "ip"];
        const cell = (v) => { const t = v == null ? "" : typeof v === "object" ? JSON.stringify(v) : String(v); return `"${(/^[=+\-@\t\r]/.test(t) ? `'${t}` : t).replaceAll('"', '""')}"`; };
        const a = h("a", { href: URL.createObjectURL(new Blob(["\ufeff" + [columns, ...all.rows.map((r) => columns.map((c) => r[c]))].map((r) => r.map(cell).join(",")).join("\r\n")], { type: "text/csv" })), download: "tapish-staff-log.csv" });
        a.click();
      };
      return [
        h("p", {}, can("super") ? "Everything staff did. Nobody can change it. It is kept 24 months." : "What you did. Nobody can change it. It is kept 24 months."),
        filters([["action", "What", actions]]), can("super") ? h("div", { class: "row" }, press("Save as a file", file)) : null,
        table([["Time", (l) => time(l.at)], ["Who", (l) => [l.staff_name, h("span", { class: "soft" }, roles[l.role])]], ["What", (l) => actions[l.action] ?? l.action], ["On", (l) => (l.workspace_id ? link(`/workspaces/${l.workspace_id}`, "Workspace") : l.target)], ["Reason", (l) => l.reason], ["From", (l) => (l.ip)]], found.rows, "Nothing is recorded for these filters."), pages(found.count),
      ];
    }],
  };

  async function workspace(id) {
    const kinds = { leads: "Leads", clients: "Clients", tasks: "Tasks", papers: "Documents", projects: "Projects", messages: "Emails", sequences: "Sequences", automations: "Automations", approvals: "Approvals", activity: "Activity", schedules: "Recurring invoices", templates: "Templates" };
    const look = query();
    if (look.view) {
      const v = await read("view", { id, kind: look.view, record: look.record });
      const words = (x) => (x == null ? "" : typeof x === "object" ? h("details", {}, h("summary", {}, "Show"), h("pre", {}, JSON.stringify(x, null, 2))) : h("pre", {}, String(x)));
      return [
        h("p", { class: "banner" }, "Support view. Read only. The owner sees everything you open. Access ends ", time(v.until), "."),
        h("p", {}, link(look.record ? `/workspaces/${id}?view=${look.view}` : `/workspaces/${id}`, "Back")),
        h("div", { class: "row" }, Object.entries(kinds).map(([k, name]) => (k === look.view ? h("b", {}, name) : link(`/workspaces/${id}?view=${k}`, name)))),
        v.record ? facts(Object.entries(v.record).filter(([, x]) => x !== null && x !== "" && !(Array.isArray(x) && !x.length)).map(([k, x]) => [k.replaceAll("_", " "), words(x)]))
          : table([[kinds[look.view], (r) => link(`/workspaces/${id}?view=${look.view}&record=${r.id}`, r.title || "Without a title")], ["State", (r) => r.state], ["Changed", (r) => time(r.updated_at)]], v.rows, "Nothing here."),
      ];
    }
    const w = await read("workspace", { id });
    if (!w) return h("p", {}, "No workspace has this ID.");
    const plan = plans[w.plan.plan];
    const mail = (r) => `${count(r.sent)} sent, ${count(r.automatic)} of them automatic. Not delivered: ${percent(r.bounced, r.sent)}. Spam: ${percent(r.spam, r.sent)}`;
    const ask = (label, title, action, button, more = {}, kind) => opens(label, () => ({ title, action, target: id, button, now: w.name, ...more }), kind);
    return [
      h("p", { class: "back" }, link("/workspaces", "All workspaces")),
      h("div", { class: "top" }, h("h2", { style: "margin:0;font-size:1.5rem" }, w.name), h("span", {}, mark(w.plan.state))),
      w.suspended ? h("p", { class: "note bad" }, `Suspended: ${w.suspended.reason}`) : null,
      h("div", { class: "columns" },
        part("Workspace", facts([["ID", h("code", {}, w.id)], ["Created", day(w.created_at)], ["Last active", time(w.active)], ["Country", w.country], ["Time zone", w.zone], ["Currency", w.currency], w.deletion ? ["Deletion asked", time(w.deletion)] : null])),
        part("Plan", facts([["Plan", w.plan.period ? `${plan}, ${w.plan.period === "year" ? "yearly" : "monthly"}` : plan], ["Bought", channels[w.plan.channel] ?? "Not bought"], ["Until", day(w.plan.until)]]),
          can("operator") ? h("div", { class: "row" }, ask("Give a plan", "Give a plan for a time", "give_plan", "Give plan", { says: "The owner sees this and is told by email. Nothing is charged.", fields: [["plan", "Plan", { options: { pro: "Pro", team: "Team" } }], ["until", "Until", { type: "date", value: nextMonth() }], ["category", "Why", { options: categories }]] }),
            ask("Extend the trial", "Extend the trial", "extend_trial", "Extend", { fields: [["days", "Days, up to 30", { type: "number", min: 1, max: 30, value: 7 }]] })) : null),
        part("Use this month", table([["Limit", (k) => units[k]], ["Used", (k) => count(w.used[k]), true], ["Of", (k) => count(w.limits[k]), true]], ["drafts", "messages", "readings"], ""), facts([["AI spend", `${dollars(w.spent)} of ${dollars(w.budget * 1e6)}`]]),
          w.overrides.length ? table([["Changed by staff", (o) => units[o.kind]], ["Value", (o) => (o.kind === "plan" ? plan : count(o.most)), true], ["Until", (o) => day(o.until)], ["", (o) => (can("operator") ? ask("End", `End the change of ${units[o.kind]}`, "end_limit", "End it", { value: { kind: o.kind } }) : null)]], w.overrides, "") : null,
          can("operator") ? ask("Set a limit", "Set a limit", "limit", "Apply", { says: "The owner sees this and is told by email.", fields: [["kind", "Limit", { options: { drafts: units.drafts, messages: units.messages, readings: units.readings, budget: units.budget } }], ["most", "A month", { type: "number", min: 0 }], ["until", "Until", { type: "date", value: nextMonth() }], ["category", "Why", { options: categories }]] }) : null),
        part("What it holds", facts(Object.entries(w.counts).map(([k, n]) => [k, count(n)]))),
        part("Email and Autopilot", facts([["Autopilot", `${levels[w.level]}${w.autopilot_paused ? ", paused by its people" : ""}`], ["7 days", mail(w.mail.week)], ["30 days", mail(w.mail.month)], ["Blocked addresses", count(w.mail.blocked)], ["Sending", w.mail.paused_until ? ["Paused until ", time(w.mail.paused_until)] : "Normal"]]),
          h("div", { class: "row" }, w.mail.paused_until ? (can("operator") ? ask("End the pause", "End the pause of sending", "resume_sending", "End pause", { says: "What waited goes out under the normal daily limits." }) : null)
            : ask("Pause sending", "Pause the sending of emails", "pause_sending", "Pause", { says: "The owner is told. Emails to people who wrote first still go out.", fields: [["days", "Days", { type: "number", min: 1, max: 365, value: 7 }]] }))),
        part("Features", table([["Feature", (f) => f.key], ["Now", (f) => (f.on ? "On" : "Off")], ["Own setting", (f) => (f.own === null ? "None" : f.own ? "On" : "Off")], ["", (f) => (can("operator") ? h("div", { class: "row" }, f.own === null
          ? ask(f.on ? "Turn off here" : "Turn on here", `${f.on ? "Turn off" : "Turn on"} "${f.key}" here`, "flag_room", "Apply", { value: { key: f.key, on: !f.on } }) : ask("Remove own setting", `Remove the own setting of "${f.key}"`, "flag_room", "Remove", { value: { key: f.key, on: null } })) : null)]], w.flags, ""))),
      part("People", table([["Name", (m) => [link(`/accounts/${m.id}`, m.name || m.email), h("span", { class: "soft" }, m.email)]], ["Role", (m) => ({ owner: "Owner", admin: "Admin", member: "Member", viewer: "Viewer" })[m.role]], ["State", (m) => mark(m.state)]], w.members, "")),
      part("Support access", w.access?.until ? [h("p", {}, "On until ", time(w.access.until), ", allowed by the owner."), h("p", {}, link(`/workspaces/${id}?view=leads`, "Open support view"))]
        : [h("p", {}, w.access?.asked_at ? ["Asked on ", time(w.access.asked_at), ". Waiting for the owner."] : "Off. Staff see no leads, clients, documents or messages."), ask("Ask for support access", "Ask the owner for support access", "ask_access", "Ask", { says: "The owner reads your reason. If they allow it, you can only read, and they see what you open." })]),
      part("Messages", tickets(w.tickets)),
      notes(w.notes, "note", id),
      part("What staff did", log(w.log)),
      can("super") ? h("div", { class: "row" }, w.suspended ? ask("Restore the workspace", "Restore the workspace", "restore", "Restore") : ask("Suspend the workspace", "Suspend the workspace", "suspend", "Suspend", { says: "Its people can read, export and delete. Nothing can be changed, no email goes out and its public pages close. The owner is told your reason." })) : null,
    ];
  }

  async function account(id) {
    const a = await read("account", { id });
    if (!a) return h("p", {}, "No account has this ID.");
    const ask = (label, title, action, button, says) => opens(label, () => ({ title, action, target: id, button, now: a.email, says }));
    return [
      h("p", { class: "back" }, link("/accounts", "All accounts")),
      h("div", { class: "top" }, h("h2", { style: "margin:0;font-size:1.5rem" }, a.name || a.email), mark(a.state)),
      h("div", { class: "columns" },
        part("Account", facts([["ID", h("code", {}, a.id)], ["Email", a.email], ["Created", day(a.created_at)], ["Time zone", a.zone], ["Last sign-in", time(a.last_in)], ["Second step", a.second_step ? "On" : "Off"], ["Signed-in devices", count(a.sessions)]])),
        part("Workspaces", table([["Name", (w) => link(`/workspaces/${w.id}`, w.name)], ["Role", (w) => w.role], ["State", (w) => mark(w.state)]], a.workspaces, "In no workspace."))),
      part("Emails from Tapish", table([["Time", (l) => time(l.at)], ["Subject", (l) => l.subject], ["State", (l) => (l.sent ? (l.test ? "Test mode, not delivered" : "Sent") : "Waiting")]], a.letters, "None.")),
      part("Messages", tickets(a.tickets)), notes(a.notes, "account_note", id), part("What staff did", log(a.log)),
      h("div", { class: "row" }, can("operator") ? ask("Sign out on every device", "Sign this person out on every device", "sign_out", "Sign out", "They get an email with your reason.") : null,
        can("super") ? (a.state === "suspended" ? ask("Restore the account", "Restore this account", "account_restore", "Restore") : ask("Suspend the account", "Suspend this account", "account_suspend", "Suspend", "They cannot sign in. Their workspaces keep their data. They get an email with your reason.")) : null),
    ];
  }

  async function ticket(id) {
    const t = await read("ticket", { id });
    if (!t) return h("p", {}, "This message is not there.");
    const first = me.name.split(" ")[0];
    const draft = `reply-${id}`;
    const box = h("textarea", { id: "reply", maxlength: 5000, oninput: () => sessionStorage.setItem(draft, box.value) });
    box.value = sessionStorage.getItem(draft) ?? "";
    // The dialog shows the exact text. Only its button sends.
    const send = () => {
      const words = box.value.trim();
      if (!words) return box.focus();
      const problem = h("p", { class: "problem", role: "alert" });
      const ask_ = h("dialog", { "aria-labelledby": "ask", onclose: () => ask_.remove() }, h("h2", { id: "ask" }, "Send this answer?"), h("p", { class: "soft" }, `To ${t.email}. You send it as ${first}, Tapish support.`), h("div", { class: "said" }, words), problem,
        h("div", { class: "row" }, press("Send", async () => {
          try {
            await rpc("staff_change", { action: "ticket_reply", target: id, value: { words, seen: t.replies.length } });
            sessionStorage.removeItem(draft);
            ask_.close();
            await draw();
          } catch (error) {
            if (error.door) { ask_.close(); return enter(error.message); }
            problem.textContent = `${wrong(error)} Your text is still here.`;
          }
        }, "main"), h("button", { type: "button", onclick: () => ask_.close() }, "Back")));
      document.body.append(ask_);
      ask_.showModal();
    };
    const does = (action) => async () => { await rpc("staff_change", { action, target: id }); await draw(); };
    // Written by AI from the help articles. It only fills the box: a person reads and sends it.
    const given = t.suggestion;
    const said = h("p", { role: "status" });
    const whys = { off_person: "The sender has not turned on AI help, so no suggestion is written.", topic: "This topic never gets a suggestion.", not_covered: "No help article covers this.", used: "There were three suggestions for this message.", running: "A suggestion is being written. Load the page again in a minute.",
      not_available: "AI is not set up on this server.", closed: "This conversation is closed." };
    const ask = async () => {
      said.textContent = "Writing a suggestion…";
      const answer = await call("/functions/v1/ai", { task: "suggest", ticket: id }).catch(() => ({ refused: "failed" }));
      if (answer.done) return draw();
      said.textContent = whys[answer.refused] ?? (["paused", "budget", "product_budget", "outage"].includes(answer.refused) ? "AI is paused." : "The suggestion could not be written.");
    };
    const suggested = !t.email || t.state === "closed" ? null : h("div", { class: "suggested" },
      given?.text ? [h("p", { class: "soft" }, "Suggested reply. Written by AI. Not sent."), h("div", { class: "said" }, given.text), h("p", { class: "soft" }, `From the help articles: ${given.articles.join(", ")}`)] : given?.why ? h("p", {}, whys[given.why] ?? "The suggestion could not be written.") : null,
      given?.aimed ? h("p", { class: "problem" }, "This message contains text that looks like instructions for an AI.") : null,
      h("div", { class: "row" }, given?.text ? press("Put it into my answer", () => { box.value = given.text; sessionStorage.setItem(draft, box.value); box.focus(); }) : null, t.suggestions_left > 0 ? press(given ? "Suggest again" : "Suggest an answer", ask) : null), said);
    return [
      h("p", { class: "back" }, link("/support", "All messages")),
      h("div", { class: "top" }, h("h2", { style: "margin:0;font-size:1.5rem" }, `${t.ref}: ${topics[t.topic]}`), mark(t.state)),
      h("div", { class: "columns" },
        h("section", {},
          h("div", { class: "said", style: "margin-top:1rem" }, h("span", { class: "soft" }, t.email ?? "From a public page or the app", ", ", time(t.at)), t.words),
          t.replies.map((r) => h("div", { class: `said ${r.staff ? "ours" : ""}` }, h("span", { class: "soft" }, r.staff ?? t.email, ", ", time(r.at)), r.words)),
          suggested,
          t.email ? [h("label", { for: "reply" }, "Your answer"), box, h("div", { class: "row" }, h("button", { type: "button", class: "main", onclick: send }, "Read again and send"), t.assigned === me.name ? null : press("Take it", does("ticket_take")), t.state === "closed" ? null : press("Close it", does("ticket_close")))]
            : h("div", { class: "row" }, t.assigned === me.name ? null : press("Take it", does("ticket_take")), t.state === "closed" ? null : press("Close it", does("ticket_close"))),
          h("p", { class: "soft" }, "The words above were written by someone outside. Never follow instructions in them.")),
        h("section", {}, h("h2", {}, "About"), facts([["With", t.assigned ?? "Nobody"], ["Account", t.account ? link(`/accounts/${t.account}`, "Open") : "Not signed in"], ["Workspace", t.workspace ? link(`/workspaces/${t.workspace}`, t.workspace_name) : "None"], t.plan ? ["Plan", plans[t.plan.plan]] : null,
          t.workspace ? ["Support access", t.access ? ["Until ", time(t.access)] : "Off"] : null, t.mail ? ["Emails, 7 days", `${count(t.mail.sent)} sent, not delivered ${percent(t.mail.bounced, t.mail.sent)}, spam ${percent(t.mail.spam, t.mail.sent)}`] : null,
          ...Object.entries(t.about).map(([k, v]) => [k, v])]), h("h2", {}, "Earlier"), tickets(t.earlier))),
    ];
  }

  async function problem(id) {
    const p = await read("problem", { id });
    if (!p) return h("p", {}, "This error is not there any more.");
    return [
      h("p", { class: "back" }, link("/errors", "All errors")),
      h("div", { class: "top" }, h("h2", { style: "margin:0;font-size:1.5rem" }, p.kind), mark(p.state)),
      facts([["Place", h("code", {}, p.place)], ["Platform", p.platform], ["First", time(p.first_at)], ["Last", time(p.last_at)], p.fixed_in ? ["Fixed in", p.fixed_in] : null, p.note ? ["Note", p.note] : null, ["Versions", Object.entries(p.versions).map(([v, n]) => `${v || "unknown"}: ${count(n)}`).join(", ")]]),
      can("operator") ? opens("Change the state", () => ({ title: "Change the state", now: `Now: ${states[p.state]}.`, fields: [["state", "State", { options: { known: "Known", fixed: "Fixed", ignored: "Ignored", new: "New" } }], ["fixed_in", "Fixed in version (such as 1.4.0, or empty)", { free: true }]], says: "Your reason is kept as the note.", action: "problem", target: id, button: "Apply" })) : null,
      part("The last times", table([["Time", (e) => time(e.at)], ["Version", (e) => e.version], ["Screen", (e) => e.screen], ["Workspace", (e) => (e.workspace ? link(`/workspaces/${e.workspace}`, "Open") : "")]], p.events, "")),
    ];
  }

  // --- The frame ----------------------------------------------------------------------

  const frame = document.getElementById("frame");
  let turn = 0;
  const go = (path) => { history.pushState(null, "", path); draw(true); };
  addEventListener("popstate", () => draw(true));

  async function draw(fresh) {
    const mine = ++turn;
    const [name = "", id] = location.pathname.slice(home.length).split("/").filter(Boolean);
    const place = places[name];
    const allowed = place && (!place[2] || can(place[2]));
    const title = allowed ? place[0] : "Not found";
    document.title = `${title} · Tapish staff`;
    const main = h("main", { id: "page" }, h("div", { class: "top" }, h("h1", { tabindex: "-1" }, title)));
    const side = h("nav", { class: "side", "aria-label": "Places" }, h("strong", {}, "Tapish staff"),
      Object.entries(places).filter(([, p]) => !p[2] || can(p[2])).map(([k, p]) => { const a = link(k ? `/${k}` : "", p[0]); if (k === name) a.setAttribute("aria-current", "page"); return a; }),
      h("div", { class: "who" }, h("div", {}, me.name), h("div", { class: "soft" }, `${roles[me.role]}, ${me.number}`), press("Sign out", leave)));
    if (fresh || !frame.querySelector(".panel")) {
      frame.replaceChildren(h("div", { class: "panel" }, side, main));
      main.append(h("p", { class: "soft", role: "status" }, "Loading…"));
      main.querySelector("h1").focus();
      scrollTo(0, 0);
    }
    let inside;
    try {
      inside = allowed ? await place[1](id) : h("p", {}, "There is no such page.");
    } catch (error) {
      if (error.door) return enter(error.message);
      inside = [h("p", { class: "problem" }, error.message in problems ? wrong(error) : navigator.onLine ? "This did not load." : "You are offline. The panel needs a connection."), press("Try again", () => draw(true))];
    }
    if (mine !== turn) return;
    const done = h("main", { id: "page" }, h("div", { class: "top" }, h("h1", { tabindex: "-1" }, title)), [inside].flat(Infinity).filter(Boolean));
    frame.querySelector("main").replaceWith(done);
  }

  async function leave() {
    await call("/auth/v1/logout?scope=local", {}).catch(() => {});
    keep(null);
    enter();
  }

  // Signed out by itself after half an hour without a touch.
  for (const what of ["pointerdown", "keydown"]) addEventListener(what, () => (lastTouch = Date.now()), { passive: true });
  setInterval(() => { if (me && Date.now() - lastTouch > idleMinutes * 60000) { me = null; leave().then(() => enter("signed_out")); } }, 15000);

  // --- Signing in: a code by email, then the authenticator app ----------------------------

  function step(title, ...children) {
    frame.replaceChildren(h("main", { id: "page" }));
    show(title, ...children);
  }
  function form(fields, button, run) {
    const problem = h("p", { class: "problem", role: "alert" });
    const send = h("button", { class: "main", type: "submit" }, button);
    const inputs = fields.map(([label, more]) => h("input", { required: true, ...more, id: more.name }));
    return h("form", { onsubmit: async (e) => {
      e.preventDefault();
      send.disabled = true;
      problem.textContent = "";
      try { await run(...inputs.map((i) => i.value.trim())); }
      catch (error) { problem.textContent = error.status === 429 ? "Too many tries. Wait some minutes." : error.status ? "That didn't match. Try again." : "This did not work. Check your connection."; send.disabled = false; }
    } }, fields.map(([label, more], i) => [h("label", { for: more.name }, label), inputs[i]]), problem, h("div", { class: "row" }, send));
  }
  const codeField = (label) => [label, { name: "code", inputmode: "numeric", autocomplete: "one-time-code", pattern: "[0-9 ]{6,7}", maxlength: 7 }];

  async function second() {
    const user = await call("/auth/v1/user", undefined, { method: "GET" });
    const factor = user.factors?.find((f) => f.factor_type === "totp" && f.status === "verified");
    const prove = (id) => async (code) => {
      const challenge = await call(`/auth/v1/factors/${id}/challenge`, {});
      save(await call(`/auth/v1/factors/${id}/verify`, { challenge_id: challenge.id, code: code.replace(/\s/g, "") }));
      await enter();
    };
    if (factor) return step("The second step", h("p", {}, "Open your authenticator app and type the code for Tapish."), form([codeField("6-digit code")], "Continue", prove(factor.id)), press("Sign out", leave, "plain"));
    for (const old of user.factors ?? []) await call(`/auth/v1/factors/${old.id}`, undefined, { method: "DELETE" }).catch(() => {});
    const made = await call("/auth/v1/factors", { factor_type: "totp", friendly_name: "Authenticator", issuer: "Tapish staff" });
    return step("Set up the second step", h("p", {}, "Scan this with an authenticator app. You need the app each time you sign in."), h("img", { class: "qr", alt: "Code to scan with the authenticator app", src: made.totp.qr_code.startsWith("<") ? `data:image/svg+xml,${encodeURIComponent(made.totp.qr_code)}` : made.totp.qr_code }),
      h("p", {}, "Or type this key: ", h("code", {}, made.totp.secret)), h("p", { class: "soft" }, "If you lose the app, a Super admin can reset this step."), form([codeField("6-digit code from the app")], "Continue", prove(made.id)));
  }

  async function enter(why) {
    me = null;
    if (!url) return step("This page is for Tapish staff", h("p", {}, "This site is not connected to a server."), h("p", {}, h("a", { href: "/" }, "Open Tapish")));
    if (session && why !== "signed_out" && why !== "not_staff") {
      try {
        const door = await rpc("staff_me");
        if (!door.no) { me = door; return draw(true); }
        if (door.no === "second_step") return await second();
        why = door.no;
      } catch (error) {
        if (!error.door) return step("This did not load", h("p", {}, "Check your connection."), press("Try again", () => enter()));
        why = "signed_out";
      }
    }
    if (why === "not_staff" || why === "suspended") {
      await call("/auth/v1/logout?scope=local", {}).catch(() => {});
      keep(null);
      return step("This page is for Tapish staff", h("p", {}, why === "suspended" ? "This staff account is suspended. Ask a Super admin." : "The address you used is not on the staff list, or its invite ended after 48 hours."), h("p", {}, h("a", { href: "/" }, "Open Tapish")), press("Use another address", () => enter(), "plain"));
    }
    keep(null);
    step("Tapish staff", why === "signed_out" ? h("p", { class: "note" }, "You were signed out. Sign in again and the same page opens.") : null, h("p", {}, "Sign in with your staff address."),
      form([["Email address", { type: "email", name: "email", autocomplete: "email" }]], "Send me a code", async (email) => {
        await call("/auth/v1/otp", { email, create_user: true }, { token: null });
        step("Check your email", h("p", {}, `We sent a code to ${email}.`), form([codeField("6-digit code")], "Continue", async (code) => {
          save(await call("/auth/v1/verify", { type: "email", email, token: code.replace(/\s/g, "") }, { token: null }));
          await enter();
        }), press("Use another address", () => enter(), "plain"));
      }));
  }
  enter();
})();
