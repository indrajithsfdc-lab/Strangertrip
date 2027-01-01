/** UX safeguard for pre-acceptance introductions; server-side moderation is still required. */
export function maskContactDetails(input: string): string {
  return input
    .replace(/[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}/gi, '[email hidden]')
    .replace(/(?:https?:\/\/|www\.)\S+/gi, '[link hidden]')
    .replace(/(?:\+?\d[\d\s().-]{7,}\d)/g, '[phone hidden]');
}
