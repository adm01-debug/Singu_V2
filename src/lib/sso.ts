/** O login corporativo só aparece com um provedor SSO/SAML configurado no Supabase. */
export const ssoHabilitado = () => import.meta.env.VITE_SSO_ENABLED === 'true';

export function dominioDoEmail(email: string): string | null {
  const partes = email.trim().toLowerCase().split('@');
  if (partes.length !== 2 || !partes[0] || !partes[1].includes('.')) return null;
  return partes[1];
}
