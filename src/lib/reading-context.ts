import type { ProviderQuota } from "../types.js";

// Enumerable so report copies retain ownership; symbol-keyed so report JSON omits it.
const context = Symbol("readingContext");
const empty = Symbol("emptyObservations");

export type EmptyObservation = {
  contextId: string | undefined;
  observedAt: number;
};
type StampedQuota = ProviderQuota & {
  [context]?: string;
  [empty]?: readonly EmptyObservation[];
};

export function stampReadingContext(
  reading: ProviderQuota,
  contextId: string | undefined,
) {
  (reading as StampedQuota)[context] = contextId;
  return reading;
}

export function readingContextId(reading: ProviderQuota) {
  return (reading as StampedQuota)[context];
}

// A single published empty can represent independent answers to sequential requests.
export function stampEmptyObservations(
  reading: ProviderQuota,
  observations: readonly EmptyObservation[],
) {
  (reading as StampedQuota)[empty] = observations;
  return reading;
}

export function emptyObservations(reading: ProviderQuota) {
  return (reading as StampedQuota)[empty];
}
