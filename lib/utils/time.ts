import { formatInTimeZone, toZonedTime } from "date-fns-tz";

export const DEFAULT_TZ = "Asia/Shanghai";

export function formatLocal(d: Date | string, fmt: string, tz: string = DEFAULT_TZ) {
  return formatInTimeZone(typeof d === "string" ? new Date(d) : d, tz, fmt);
}

export function toLocal(d: Date | string, tz: string = DEFAULT_TZ) {
  return toZonedTime(typeof d === "string" ? new Date(d) : d, tz);
}

export function minutesBetween(start: Date | string, end: Date | string) {
  const s = typeof start === "string" ? new Date(start) : start;
  const e = typeof end === "string" ? new Date(end) : end;
  return Math.max(0, Math.round((e.getTime() - s.getTime()) / 60000));
}
