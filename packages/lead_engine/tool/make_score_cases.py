"""Writes test/score_cases.json: leads with the score they must get.

This is a second implementation of section 4.9 of
docs/prd/02_leads_inbox_scoring.md, written from the text and not from the Dart
code. The Dart engine must agree with it on every case.
Run: python3 -I tool/make_score_cases.py > test/score_cases.json
"""
import json
import random
from datetime import date, datetime, timedelta, timezone
from fractions import Fraction
from math import floor

NOW = datetime(2027, 1, 10, 12, 0, tzinfo=timezone.utc)
TODAY = date(2027, 1, 10)
PARTS = ["budget", "skills", "client", "clarity", "timing", "relationship"]
FLAG_POINTS = {
    "freeWork": 20, "farBelowMinimum": 15, "offMarketplace": 25, "deadlineTooClose": 10,
    "littleDetail": 10, "aiInstructions": 5, "suspiciousPayment": 25,
}
RATES = {"USD": Fraction(1), "EUR": Fraction(11, 10), "GBP": Fraction(5, 4)}


def convert(minor, frm, to):
    if frm == to:
        return minor
    if frm not in RATES or to not in RATES:
        return None
    return floor(minor * RATES[frm] / RATES[to])


def expected(lead, rules, mine, typical):
    budget = lead.get("budget")
    kind = (budget or {}).get("kind") or "fixed"
    low = rules.get("minimum_" + kind)
    target = rules.get("target_" + kind)
    if low is not None and target is None:
        target = 2 * low if kind == "fixed" else 3 * low // 2
    b = None
    if budget:
        amount = budget["minor"]
        if budget.get("max"):
            amount = (amount + budget["max"]) // 2
        b = convert(amount, budget["currency"], rules["currency"])
    used = b
    if b is not None and low is not None and not lead["confirmed"]:
        used = min(b, max(low, typical or 0))
    if used is None or low is None:
        f1 = 500
    elif used >= target:
        f1 = 1000
    elif used >= low:
        f1 = 600 + 400 * (used - low) // (target - low)
    elif used * 2 >= low:
        f1 = 600 * (2 * used - low) // low
    else:
        f1 = 0

    asked = lead["skills"]
    base = 500 if not asked or not mine else 1000 * len([s for s in asked if s in mine]) // len(asked)
    words = lambda text: "".join(ch if ch.isalnum() else " " for ch in text.lower()).split()
    everything = words(lead["title"]) + ["|"] + words(lead["text"])
    has = lambda word: any(
        everything[i:i + len(words(word))] == words(word) for i in range(len(everything)))
    f2 = min(1000, base + 100 * min(2, len([w for w in rules["preferred"] if has(w)])))

    c = lead["client"]
    verified = c.get("payment_verified")
    a = 500 if verified is None else 1000 if verified else 0
    hires = c.get("hires")
    if c.get("hire_rate") is not None and c["hire_rate"] < 30:
        h = 200
    else:
        h = 500 if hires is None else 300 if hires == 0 else 700 if hires <= 4 else 1000
    spent = c.get("spent")
    s = 500 if spent is None else 300 if spent == 0 else 600 if spent < 100000 else 800 if spent < 1000000 else 1000
    r = c.get("rating_tenths")
    if r is None or c.get("reviews") == 0:
        q = 500
    else:
        q = 1000 if r >= 48 else 800 if r >= 45 else 500 if r >= 40 else 200 if r >= 30 else 0
    f3 = (300 * a + 300 * h + 200 * s + 200 * q) // 1000

    n = len(words(lead["text"]))
    days = None if lead.get("deadline") is None else (date.fromisoformat(lead["deadline"]) - TODAY).days
    if n == 0:
        f4 = 500
    else:
        d = lead.get("deliverables")
        f4 = ((1000 if n >= 80 else 500 if n >= 30 else 0) + (1000 if budget else 0)
              + (1000 if days is not None or lead["timeline"] else 0) + (1000 if asked else 0)
              + (500 if d is None else 1000 if d else 0)) // 5

    hours = lead.get("posted_hours")
    age = 500 if hours is None else 1000 if hours <= 24 else 700 if hours <= 72 else 400 if hours <= 168 else 200 if hours <= 336 else 0
    notice = rules["shortest_notice"]
    left = 500 if days is None else 0 if days < 0 else 200 if days < notice else 1000
    people = c.get("applicants")
    crowd = 500 if people is None else 1000 if people < 5 else 700 if people < 20 else 300 if people < 50 else 0
    f5 = (age + left + crowd) // 3

    how, linked = lead.get("relationship"), lead["linked"]
    if linked == "overdue":
        f6 = 200
    elif how == "pastClient" or linked == "paidOrWon":
        f6 = 1000
    elif how == "referral":
        f6 = 900
    elif linked == "noWorkYet":
        f6 = 800
    else:
        f6 = {"contactedMe": 700, "invitedMe": 600, "publicPost": 300}.get(how, 500)

    fits = [f1, f2, f3, f4, f5, f6]
    raw = [rules["weights"][p] * f for p, f in zip(PARTS, fits)]
    total = (sum(raw) + 500) // 1000
    points = [x // 1000 for x in raw]
    for i in sorted(range(6), key=lambda i: (-(raw[i] % 1000), i))[: total - sum(points)]:
        points[i] += 1

    far = b is not None and low is not None and b * 2 < low
    close = days is not None and 0 <= days < notice
    little = (lead["source"] in ("shared", "pasted", "email", "jobBoard")
              and how in (None, "publicPost", "notSure") and n < 30 and not budget and not asked)
    on = {
        "freeWork": "freeWork" in lead["flags"], "farBelowMinimum": far,
        "offMarketplace": lead["marketplace"] is not None and "offMarketplace" in lead["flags"],
        "deadlineTooClose": close, "littleDetail": little,
        "aiInstructions": "aiInstructions" in lead["flags"],
        "suspiciousPayment": "suspiciousPayment" in lead["flags"],
    }
    flags = [f for f in FLAG_POINTS if on[f] and f not in rules["flags_off"] and f not in lead["cleared"]]
    hit = {
        "belowMinimum": b is not None and low is not None and b < low,
        "hourlyWork": bool(budget) and budget.get("kind") == "hourly",
        "fixedWork": bool(budget) and budget.get("kind") == "fixed",
        "paymentNotVerified": verified is False,
        "blockedKeyword": any(has(w) for w in rules["blocked"]),
        "country": lead.get("country") in rules["countries"],
        "freeWork": "freeWork" in lead["flags"],
        "deadlinePassed": days is not None and days < 0,
    }
    breakers = [d for d in hit if hit[d] and d in rules["deal_breakers"]]
    score = total - sum(FLAG_POINTS[f] for f in flags)
    if breakers:
        score = min(score, 20)
    return {"score": max(0, min(100, score)), "points": points, "fits": fits, "flags": flags,
            "breakers": breakers}


def main():
    rnd = random.Random(20270110)
    maybe = lambda chance, value: value if rnd.random() < chance else None
    vocabulary = "we need a careful person for our small shop to build and keep the site fast".split()
    all_skills = ["Flutter", "Firebase", "REST API", "Figma", "Python", "SEO", "Copywriting", "WordPress"]
    cases = []
    # Budgets on and next to every step, then everything mixed.
    edges = [49999, 50000, 50001, 74999, 99999, 100000, 100001, 119999, 120000, 150000, 199999, 200000, 200001]
    for i in range(260):
        weights = [25, 25, 20, 10, 10, 10]
        if i % 3 == 0:
            cuts = sorted(rnd.randint(0, 100) for _ in range(5))
            weights = [b - a for a, b in zip([0] + cuts, cuts + [100])]
        minimum = maybe(0.85, 100000)
        rules = {
            "currency": "USD", "weights": dict(zip(PARTS, weights)),
            "minimum_fixed": minimum, "target_fixed": maybe(0.3, 250000) if minimum else None,
            "minimum_hourly": maybe(0.8, 4001), "target_hourly": None,
            "shortest_notice": rnd.choice([0, 3, 3, 7]),
            "preferred": rnd.sample(["small shop", "fast", "mobile app", "site"], rnd.randint(0, 3)),
            "blocked": rnd.sample(["casino", "homework"], rnd.randint(0, 2)),
            "flags_off": rnd.sample(list(FLAG_POINTS), 1) if rnd.random() < 0.15 else [],
            "deal_breakers": ["blockedKeyword", "deadlinePassed"] + rnd.sample(
                ["belowMinimum", "hourlyWork", "fixedWork", "paymentNotVerified", "country", "freeWork"],
                rnd.choice([0, 0, 0, 1, 2])),
            "countries": ["XK"] if rnd.random() < 0.3 else [],
        }
        budget = None
        if i < len(edges):
            budget = {"minor": edges[i], "currency": "USD", "kind": "fixed"}
        elif rnd.random() < 0.8:
            kind = rnd.choice(["fixed", "fixed", "hourly", None])
            amount = rnd.randint(1000, 9000) if kind == "hourly" else rnd.randint(20000, 400000)
            budget = {"minor": amount, "currency": rnd.choice(["USD", "USD", "EUR", "GBP", "CHF"]), "kind": kind}
            if rnd.random() < 0.3:
                budget["max"] = amount + rnd.randint(1, 50000)
        text = " ".join(rnd.choice(vocabulary) for _ in range(rnd.choice([0, 5, 29, 30, 79, 80, 120])))
        if text and rnd.random() < 0.1:
            text += " casino"
        lead = {
            "title": rnd.choice(["Mobile app for a small shop", "Homework help", "New site", "Logo"]),
            "source": rnd.choice(["typed", "pasted", "shared", "email", "form"]), "text": text,
            "budget": budget, "confirmed": rnd.random() < 0.8,
            "skills": rnd.sample(all_skills, rnd.randint(0, 5)),
            "client": {k: v for k, v in {
                "payment_verified": rnd.choice([None, True, False]),
                "hires": maybe(0.6, rnd.choice([0, 1, 4, 5, 40])),
                "hire_rate": maybe(0.4, rnd.choice([0, 29, 30, 90])),
                "spent": maybe(0.6, rnd.choice([0, 1, 99999, 100000, 999999, 1000000])),
                "rating_tenths": maybe(0.6, rnd.choice([10, 29, 30, 39, 40, 44, 45, 47, 48, 50])),
                "reviews": maybe(0.3, rnd.choice([0, 9])),
                "applicants": maybe(0.6, rnd.choice([0, 4, 5, 19, 20, 49, 50])),
            }.items() if v is not None},
            "country": rnd.choice([None, "CA", "XK"]),
            "linked": rnd.choice(["none", "none", "none", "overdue", "paidOrWon", "noWorkYet"]),
            "relationship": rnd.choice([None, "pastClient", "referral", "contactedMe", "invitedMe", "publicPost", "notSure"]),
            "posted_hours": maybe(0.7, rnd.choice([1, 24, 25, 72, 73, 168, 169, 336, 337])),
            "deadline": maybe(0.6, (TODAY + timedelta(days=rnd.choice([-1, 0, 2, 3, 6, 7, 40]))).isoformat()),
            "timeline": rnd.random() < 0.3, "deliverables": rnd.choice([None, True, False]),
            "marketplace": rnd.choice([None, "Upwork"]),
            "flags": rnd.sample(["freeWork", "offMarketplace", "aiInstructions", "suspiciousPayment"], 1) if rnd.random() < 0.3 else [],
            "cleared": ["freeWork"] if rnd.random() < 0.1 else [],
        }
        mine = rnd.sample(all_skills, rnd.randint(0, 5))
        typical = maybe(0.5, rnd.choice([90000, 120000, 300000]))
        cases.append({"lead": lead, "rules": rules, "mySkills": mine, "typical": typical,
                      "expected": expected(lead, rules, mine, typical)})
    print("[\n" + ",\n".join(json.dumps(c, separators=(",", ":")) for c in cases) + "\n]")


main()
