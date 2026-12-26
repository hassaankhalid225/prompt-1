export type Plan = "pro" | "team";
export type Period = "month" | "year";
export interface Price {
  plan: Plan;
  period: Period;
  minor: number;
  currency: string;
}

/** A message in the form of public.apply_billing. */
export type Event = Record<string, unknown> & { id: string; at: string; provider: string };

/** What public.billing_refs knows about the plan of a workspace. */
export interface Refs {
  provider: string | null;
  subscription: string | null;
  customer: string | null;
  payer: string | null;
  plan: "free" | Plan;
  period: Period | null;
  state: "none" | "active" | "cancelled" | "problem";
  channel: "web" | "app_store" | "play_store" | null;
  until: string | null;
  price_minor: number | null;
  currency: string | null;
  live: boolean;
}

export interface Buyer {
  account: string;
  email: string;
  workspace: string;
  name: string;
}

/** The service that takes the money for a plan on the web. It is the seller; we never see a card. */
export interface BillingProvider {
  readonly name: string;
  /** Shown to the person as "Billed by". */
  readonly title: string;
  /** No money moves. */
  readonly test: boolean;
  prices(): Promise<Price[]>;
  /** The address of the payment page. */
  start(purchase: string, plan: Plan, period: Period, buyer: Buyer): Promise<string>;
  /** What a change that starts now costs today. */
  preview(refs: Refs, plan: Plan, period: Period): Promise<{ minor: number; currency: string }>;
  /** The plan, and the payment when it is known at once. */
  change(refs: Refs, plan: Plan, period: Period): Promise<Event[]>;
  /** The lower plan starts with the next period. The plan now stays until then. */
  later(refs: Refs, plan: Plan): Promise<Event>;
  /** Takes "later" back. */
  keep(refs: Refs): Promise<Event>;
  cancel(refs: Refs): Promise<Event>;
  resume(refs: Refs): Promise<Event>;
  /** The service's own page for cards and addresses. */
  manage(refs: Refs): Promise<string | null>;
  receipt(payment: string): Promise<string | null>;
  /** Gives back a payment for a workspace that has a plan already. */
  giveBack(event: Event): Promise<void>;
}

/** The person can fix nothing: the service said no, or did not answer. */
export class BillingFailed extends Error {}
