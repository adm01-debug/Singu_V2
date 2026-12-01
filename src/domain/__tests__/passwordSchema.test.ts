import { describe, expect, it } from 'vitest';
import { SENHA_MINIMO_CARACTERES, passwordSchema } from '@/domain/validationSchemas';

/**
 * SEG-004: o front aceitava `z.string().min(6)` enquanto o Supabase Auth em producao
 * agora exige 12 caracteres com minuscula, maiuscula e digito. Este teste trava as duas
 * pontas na mesma regra — se alguem afrouxar o schema, reprova aqui.
 */
describe('passwordSchema', () => {
  it('exige 12 caracteres, como o Supabase Auth', () => {
    expect(SENHA_MINIMO_CARACTERES).toBe(12);
    expect(passwordSchema.safeParse('Abcdefgh123').success).toBe(false); // 11
    expect(passwordSchema.safeParse('Abcdefgh1234').success).toBe(true); // 12
  });

  it('recusa a senha de 6 caracteres que o schema antigo aceitava', () => {
    const r = passwordSchema.safeParse('Abc123');
    expect(r.success).toBe(false);
    expect(r.success === false && r.error.issues[0].message).toContain('12');
  });

  it('exige minuscula, maiuscula e digito', () => {
    expect(passwordSchema.safeParse('abcdefgh1234').success).toBe(false); // sem maiuscula
    expect(passwordSchema.safeParse('ABCDEFGH1234').success).toBe(false); // sem minuscula
    expect(passwordSchema.safeParse('Abcdefghijkl').success).toBe(false); // sem digito
    expect(passwordSchema.safeParse('Abcdefghij12').success).toBe(true);
  });

  it('nao passa de 72 caracteres (limite do bcrypt)', () => {
    expect(passwordSchema.safeParse('Ab1' + 'x'.repeat(70)).success).toBe(false);
    expect(passwordSchema.safeParse('Ab1' + 'x'.repeat(69)).success).toBe(true);
  });

  it('aceita simbolos, que nao sao obrigatorios', () => {
    expect(passwordSchema.safeParse('Senha!Forte123').success).toBe(true);
  });
});
