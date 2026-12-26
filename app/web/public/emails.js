"use strict";
{
  const link = location.pathname.split("/").filter(Boolean).at(-1);
  const call = (change) => ask("/functions/v1/mail/choices", { link, change });
  const kinds = {
    digest: "The daily digest",
    weekly: "The weekly summary",
    hot: "Hot leads",
    lead: "New leads",
    assigned: "Leads and tasks assigned to you",
    replied: "Client replies",
    booked: "Bookings",
    approval: "Waiting for your yes",
    document: "Answers to your documents",
    opened: "Documents that were opened",
    paid: "Paid invoices",
    words: "Notes from your automations",
    bounced: "Emails that did not arrive",
    automation: "Automations that stopped",
    team: "Changes in your team",
    connection: "Connections that need attention",
  };

  const settings = () => h("p", null, h("a", { href: "/settings/notifications" }, "Sign in to see all settings"));

  function page(answer, said) {
    if (answer.state !== "ok") {
      return show(
        answer.state === "expired" ? "This link has expired" : "This link is not valid",
        h("p", null, answer.state === "expired" ? "Sign in to change your email settings." : "Check that you opened the whole link."),
        settings(),
      );
    }
    const status = h("p", { role: "status" }, said ?? "");
    const line = (name, words, on) => {
      const box = h("input", { type: "checkbox", id: name });
      box.checked = on;
      box.addEventListener("change", async () => {
        box.disabled = true;
        try {
          const wanted = box.checked;
          page(await call({ [name]: wanted }), `Saved. ${wanted ? "You will get" : "You will not get"}: ${words.toLowerCase()}.`);
          document.getElementById(name)?.focus();
        } catch {
          box.checked = !box.checked;
          box.disabled = false;
          status.textContent = navigator.onLine ? "This was not saved. Try again." : "You are offline. Connect and try again.";
        }
      });
      return h("label", { class: "check", for: name }, box, h("span", null, words));
    };
    show(
      `Emails to ${answer.address}`,
      !answer.always && answer.kind !== "digest" && line("kind", kinds[answer.kind] ?? "This kind of email", answer.on),
      line("digest", kinds.digest, answer.digest),
      line("all", "All optional emails", answer.all),
      status,
      h("p", { class: "soft" }, "Emails about sign-in, security, your plan and data exports are always sent, because they protect your account."),
      settings(),
    );
  }

  async function start() {
    try {
      page(await call());
    } catch {
      show("Something went wrong", h("p", null, "Please try again."), press("Try again", start, "main"));
    }
  }
  start();
}
