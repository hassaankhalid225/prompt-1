"use strict";
{
  const link = location.pathname.split("/").filter(Boolean).at(-1);
  const call = (action) => ask("/functions/v1/mail/stop", { link, action });

  const failed = (again) =>
    show("Something went wrong", h("p", null, "Please try again."), press("Try again", again, "main"));
  const safely = (run) => async () => {
    try {
      await run();
    } catch {
      failed(safely(run));
    }
  };

  const undo = (words) => press(words, safely(async () => question(await call("undo"))), "plain");

  function done(answer, again) {
    const { sender, kind } = answer;
    if (kind === "all") {
      show(
        again ? `${sender} already cannot email this address.` : "Done",
        !again && h("p", null, `${sender} will not email this address again.`),
        undo("This was a mistake."),
      );
    } else {
      show(
        again ? `You are already unsubscribed from ${sender}'s follow-up emails.` : "Done",
        !again && h("p", null, `You will not get more follow-up emails from ${sender}.`),
        h("p", { class: "soft" }, "They can still answer when you write to them, and send documents you are expecting, such as an invoice."),
        undo("This was a mistake. Keep me subscribed."),
      );
    }
  }

  function question(answer) {
    if (answer.state === "unknown") {
      return show("This link is not valid", h("p", null, "If you still get emails you do not want, reply to one and say so."));
    }
    if (answer.state === "stopped") return done(answer, true);
    const all = answer.kind === "all";
    show(
      all ? `Stop all emails from ${answer.sender}?` : `Stop follow-up emails from ${answer.sender}?`,
      h("div", { class: "row" }, press(all ? "Do not email me again" : "Unsubscribe", safely(async () => done(await call("stop"), false)), "main")),
    );
  }

  safely(async () => question(await call("look")))();
  reportable("email", link, "Report this email");
}
