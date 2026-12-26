"use strict";
// The page of the payment service. Paddle draws its own form over it and takes
// the card; this page never sees one. The page can stand on an address of its
// own, apart from the app (decision 26).

(async () => {
  const query = new URLSearchParams(location.search);
  const about = await ask("/functions/v1/billing/page", {}).catch(() => null);
  if (!about) {
    return show("This page did not load", h("p", {}, "Check your connection and load the page again. Nothing was charged."));
  }
  const back = about.app || location.origin;
  const go = (left) => location.assign(`${back}/settings/billing/return${left ? "?left" : ""}`);
  const leave = () => press("Go back without paying", () => go(true), "plain");

  if (about.token && query.has("_ptxn")) {
    show("Payment", h("p", {}, "The payment form opens in a moment."), leave());
    const script = h("script", { src: "https://cdn.paddle.com/paddle/v2/paddle.js" });
    script.addEventListener("error", () =>
      show("The payment form did not load", h("p", {}, "Nothing was charged. Load the page again."), leave()));
    script.addEventListener("load", () => {
      let paid = false;
      if (about.sandbox) Paddle.Environment.set("sandbox");
      // The form opens by itself for the purchase named in the address.
      Paddle.Initialize({
        token: about.token,
        eventCallback: ({ name }) => {
          if (name === "checkout.completed") paid = true;
          if (name === "checkout.closed" || name === "checkout.completed") setTimeout(() => go(!paid), paid ? 1500 : 0);
        },
      });
    });
    document.head.append(script);
    return;
  }

  const purchase = query.get("test");
  if (about.test && purchase) {
    const found = await ask("/functions/v1/billing/test", { purchase }).catch(() => null);
    if (found) {
      const amount = new Intl.NumberFormat("en-US", { style: "currency", currency: found.currency }).format(found.minor / 100);
      const plan = found.plan === "team" ? "Team" : "Pro";
      return show(
        "Test payment",
        h("p", {}, "This page stands in for the payment service. No money moves and no card is asked for."),
        h("div", { class: "card" }, h("p", {}, `Tapish ${plan} for ${found.name}`), h("p", {}, `${amount} each ${found.period}`)),
        h("div", { class: "row" }, press(`Pay ${amount} as a test`, async () => {
          await ask("/functions/v1/billing/test", { purchase, action: "pay" });
          go(false);
        }, "main")),
        leave(),
      );
    }
  }
  show("This payment page is not open", h("p", {}, "It was used already, or its time ran out. Nothing was charged."), leave());
})();
