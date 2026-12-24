import { z } from 'zod';

/** Schema do formulário de contato — compartilhado entre o form e as abas (FRON-125). */
// Espelha o enum `data_source` do banco. `contacts.source` e desse tipo e nao tem
// default: qualquer valor fora desta lista quebra o INSERT.
export const ORIGENS_VALIDAS = ['CRM', 'SPA_CLIENTE', 'SPA_FORNECEDOR', 'SPA_TRANSPORTADORA', 'MERGED', 'MANUAL', 'LINKEDIN', 'LUSHA', 'LEADCONTACT', 'WHATSAPP'] as const;

export const contactSchema = z.object({
  first_name: z.string().trim().min(1, 'Nome é obrigatório').max(50),
  last_name: z.string().trim().min(1, 'Sobrenome é obrigatório').max(50),
  apelido: z.string().trim().max(50).optional().or(z.literal('')),
  nome_tratamento: z.string().trim().max(50).optional().or(z.literal('')),
  sexo: z.string().optional().or(z.literal('')),
  cpf: z.string().trim().max(14).optional().or(z.literal('')),
  birthday: z.string().optional(),
  company_id: z.string().uuid('Selecione uma empresa').optional().nullable(),
  role: z.string().optional(),
  role_title: z.string().trim().max(100).optional(),
  cargo: z.string().trim().max(100).optional().or(z.literal('')),
  departamento: z.string().trim().max(100).optional().or(z.literal('')),
  // `source` e o enum data_source no banco: texto livre nunca chegou a salvar
  // ('' e 'Marketing' quebravam o INSERT). Vazio vira ausencia do campo.
  source: z
    .enum(ORIGENS_VALIDAS)
    .optional()
    .or(z.literal('').transform(() => undefined)),
  relationship_stage: z.string().optional(),
  email: z.string().trim().email('Email inválido').optional().or(z.literal('')),
  phone: z.string().trim().max(20).optional(),
  whatsapp: z.string().trim().max(20).optional(),
  linkedin: z.string().trim().max(200).optional(),
  instagram: z.string().trim().max(50).optional(),
  twitter: z.string().trim().max(50).optional().or(z.literal('')),
  avatar_url: z.string().trim().max(500).optional().or(z.literal('').transform(() => undefined)),
  notes: z.string().trim().max(2000).optional(),
  personal_notes: z.string().trim().max(2000).optional().or(z.literal('')),
  assinatura_contato: z.string().trim().max(500).optional().or(z.literal('')),
   tags_array: z.array(z.string()).optional().default([]),
   interests_array: z.array(z.string()).optional().default([]),
   hobbies: z.array(z.string()).optional().default([]),
  family_info: z.string().trim().max(2000).optional().or(z.literal('')),
});

export type ContactFormData = z.infer<typeof contactSchema>;
