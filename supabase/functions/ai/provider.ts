/** What an AI provider must be able to do. The rest of the function knows nothing else about it. */
export interface AiProvider {
  ask(question: Question): Promise<Answer>;
}

export type Task = "read" | "draft" | "change" | "check";

export interface Question {
  task: Task;
  /** The same for every workspace, so the provider can keep it in its cache. */
  instructions: string;
  /** What is known about the user. Kept in the cache too. */
  profile?: string;
  /** The part that changes. */
  content: string;
  schema: Record<string, unknown>;
  /** Called with everything written so far. */
  onText?: (soFar: string) => void;
  signal: AbortSignal;
}

export type Outcome = "ok" | "refused" | "shape" | "provider_error" | "timed_out" | "stopped";

export interface Answer {
  outcome: Outcome;
  /** The parsed result. Only with the outcome "ok". */
  data?: unknown;
  /** What had arrived when it ended early. */
  partial?: string;
  model: string;
  detail?: string;
  tokensIn: number;
  cacheRead: number;
  cacheWritten: number;
  tokensOut: number;
  costMicros: number;
}
