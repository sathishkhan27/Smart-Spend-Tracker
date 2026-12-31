// Festival wishes: which festival is today (India time) and what to send.
// Dates and wording come from festival_data.json, generated from the app's
// calendar (tool/export_festival_data.dart); the remote configuration
// (Firestore app_config/festivals) can correct or extend it.
import data from './festival_data.json';

type Text = { nameTa: string; nameEn: string; greetingTa: string; greetingEn: string; wishTa: string; wishEn: string };
type Entry = Text & { category: string; priority: number; days: number };
export type FestivalToday = Text & { id: string; year: number; priority: number; days: number; imageUrl?: string };
export type FestivalRemoteConfig = {
  enabled?: boolean;
  notificationsEnabled?: boolean;
  notificationHour?: number;
  islamicOffsetDays?: number;
  festivals?: Record<string, Record<string, unknown>>;
  custom?: Record<string, unknown>[];
};

const builtIn = data.festivals as Record<string, Entry>;
const builtInDates = data.dates as Record<string, Record<string, string[]>>;

const str = (v: unknown): string | undefined => (typeof v === 'string' && v.trim() ? v : undefined);
const isDate = (v: unknown): v is string => typeof v === 'string' && /^\d{4}-\d{2}-\d{2}$/.test(v);

/** yyyy-MM-dd plus n calendar days. */
export function addDays(date: string, n: number): string {
  const [y, m, d] = date.split('-').map(Number);
  return new Date(Date.UTC(y, m - 1, d + n)).toISOString().slice(0, 10);
}

/** Today's date and hour in India. */
export function indiaNow(now: Date = new Date()): { date: string; hour: number } {
  const ist = new Date(now.getTime() + 5.5 * 3600000);
  return { date: ist.toISOString().slice(0, 10), hour: ist.getUTCHours() };
}

/**
 * Festivals whose first day is `date` and that should send a wish, most
 * important first. One wish per festival per year is sent on its start day.
 */
export function festivalsStartingOn(date: string, cfg: FestivalRemoteConfig = {}): FestivalToday[] {
  if (cfg.enabled === false || cfg.notificationsEnabled === false) return [];
  const year = Number(date.slice(0, 4));
  const out: FestivalToday[] = [];
  const custom = Array.isArray(cfg.custom) ? cfg.custom.filter((c) => str(c.id)) : [];
  const ids = new Set([...Object.keys(builtIn), ...custom.map((c) => c.id as string)]);
  for (const id of ids) {
    const base = builtIn[id];
    const o = (cfg.festivals?.[id] ?? custom.find((c) => c.id === id) ?? {}) as Record<string, unknown>;
    if (o.enabled === false || o.notify === false) continue;
    // A remote date for the year wins; else the generated calendar (Islamic
    // dates shifted by the regional offset).
    const remote = (o.dates as Record<string, unknown> | undefined)?.[String(year)];
    const remoteStart = isDate(remote) ? remote : isDate((remote as Record<string, unknown> | undefined)?.start) ? ((remote as Record<string, unknown>).start as string) : undefined;
    let starts: string[];
    if (remoteStart) {
      starts = [remoteStart];
    } else {
      const off = base?.category === 'islamic' ? (Number(cfg.islamicOffsetDays) || 0) + (Number(o.offsetDays) || 0) : 0;
      starts = (builtInDates[String(year)]?.[id] ?? []).map((d) => addDays(d, off));
    }
    if (!starts.includes(date)) continue;
    const yearly = ((o.yearly as Record<string, unknown> | undefined)?.[String(year)] ?? {}) as Record<string, unknown>;
    const pick = (k: keyof Text): string => str(yearly[k]) ?? str(o[k]) ?? base?.[k] ?? str(o.nameEn) ?? id;
    const fill = (s: string) => s.replace(/\{year\}/g, String(year)).replace(/\{next\}/g, String(year + 1));
    const image = str(yearly.notificationImageUrl) ?? str(o.notificationImageUrl) ?? str(yearly.headerImageUrl) ?? str(o.headerImageUrl);
    out.push({
      id,
      year,
      priority: typeof o.priority === 'number' ? o.priority : base?.priority ?? 50,
      days: typeof o.days === 'number' ? o.days : base?.days ?? 1,
      nameTa: fill(pick('nameTa')),
      nameEn: fill(pick('nameEn')),
      greetingTa: fill(pick('greetingTa')),
      greetingEn: fill(pick('greetingEn')),
      wishTa: fill(pick('wishTa')),
      wishEn: fill(pick('wishEn')),
      ...(image?.startsWith('https://') ? { imageUrl: image } : {}),
    });
  }
  return out.sort((a, b) => b.priority - a.priority || a.days - b.days || a.id.localeCompare(b.id));
}

export const FESTIVAL_LANGUAGES = ['ta', 'en', 'both'] as const;
export type FestivalLang = (typeof FESTIVAL_LANGUAGES)[number];

/** Title and body per language (the app's local fallback uses the same). */
export function festivalMessage(f: FestivalToday, lang: FestivalLang): { title: string; body: string } {
  if (lang === 'en') return { title: f.greetingEn, body: f.wishEn };
  if (lang === 'ta') return { title: f.greetingTa, body: f.wishTa };
  return { title: f.greetingTa, body: `${f.wishTa}\n${f.greetingEn}` };
}
