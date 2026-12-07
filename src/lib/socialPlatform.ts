/**
 * Plataformas aceitas pela edge `social-profile-scraper`
 * (`supabase/functions/social-profile-scraper/index.ts`, schema `platform`).
 */
export type SocialScrapePlatform = 'linkedin' | 'twitter' | 'instagram';

const HOSTS: Array<{ platform: SocialScrapePlatform; hosts: string[] }> = [
  { platform: 'linkedin', hosts: ['linkedin.com', 'lnkd.in'] },
  { platform: 'twitter', hosts: ['twitter.com', 'x.com'] },
  { platform: 'instagram', hosts: ['instagram.com', 'instagr.am'] },
];

/**
 * Normaliza a URL digitada (aceita sem `https://`) e deduz a plataforma pelo domínio.
 * Retorna `null` quando a URL é inválida ou não é de LinkedIn, X/Twitter ou Instagram.
 */
export function parseSocialProfileUrl(
  raw: string,
): { platform: SocialScrapePlatform; profileUrl: string } | null {
  const trimmed = raw.trim();
  if (!trimmed) return null;
  const withScheme = /^https?:\/\//i.test(trimmed) ? trimmed : `https://${trimmed}`;
  let url: URL;
  try {
    url = new URL(withScheme);
  } catch {
    return null;
  }
  const host = url.hostname.toLowerCase().replace(/^(www|m|mobile)\./, '');
  const match = HOSTS.find(h => h.hosts.some(d => host === d || host.endsWith(`.${d}`)));
  if (!match) return null;
  return { platform: match.platform, profileUrl: url.toString() };
}
