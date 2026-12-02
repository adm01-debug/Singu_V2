import { useState, useCallback, useRef } from 'react';
import { useMutation, useQueryClient } from '@tanstack/react-query';
import { supabase } from '@/integrations/supabase/client';
import { useAuth } from './useAuth';
import { toast } from 'sonner';
import Papa from 'papaparse';
import type { TablesInsert } from '@/integrations/supabase/types';
import { parseApiError } from '@/lib/errorMessages';
import { prepareCompanyWrite, prepareCompanyRelations } from '@/hooks/useCompanies';
import { callExternalRpc } from '@/lib/externalData';

interface ImportResult {
  total: number;
  success: number;
  errors: { row: number; message: string }[];
  /** true quando o usuário interrompeu: o que já foi gravado continua gravado. */
  cancelado: boolean;
}

export interface ImportProgress {
  processados: number;
  total: number;
}

const CONTACT_FIELDS = [
  'first_name', 'last_name', 'email', 'phone', 'whatsapp',
  'role_title', 'tags', 'notes', 'birthday', 'linkedin', 'instagram',
];

const COMPANY_FIELDS = [
  'name', 'cnpj', 'razao_social', 'nome_fantasia', 'email', 'phone',
  'website', 'industry', 'city', 'state', 'address', 'tags', 'notes',
];

function normalizeHeaders(headers: string[]): string[] {
  const MAP: Record<string, string> = {
    'nome': 'first_name', 'primeiro_nome': 'first_name', 'first name': 'first_name',
    'sobrenome': 'last_name', 'last name': 'last_name',
    'e-mail': 'email', 'e_mail': 'email',
    'telefone': 'phone', 'tel': 'phone',
    'cargo': 'role_title', 'título': 'role_title', 'title': 'role_title',
    'empresa': 'name', 'company': 'name', 'razão social': 'razao_social',
    'nome fantasia': 'nome_fantasia', 'fantasia': 'nome_fantasia',
    'endereço': 'address', 'endereco': 'address',
    'cidade': 'city', 'estado': 'state', 'uf': 'state',
    'site': 'website', 'setor': 'industry', 'ramo': 'industry',
    'aniversário': 'birthday', 'aniversario': 'birthday',
    'observações': 'notes', 'observacoes': 'notes', 'obs': 'notes',
    'etiquetas': 'tags', 'marcadores': 'tags',
  };
  return headers.map(h => {
    const lower = h.trim().toLowerCase();
    return MAP[lower] ?? lower;
  });
}

export type ImportEntityType = 'contacts' | 'companies';

function mapImportRow(
  row: Record<string, string>,
  rawHeaders: string[],
  normalizedHeaders: string[],
  validFields: string[],
  userId: string,
  entityType: ImportEntityType,
): { data: Record<string, unknown> | null; error?: string } {
  const mapped: Record<string, unknown> = { user_id: userId };
  rawHeaders.forEach((header, index) => {
    const field = normalizedHeaders[index];
    if (!validFields.includes(field) || !row[header]?.trim()) return;
    mapped[field] = field === 'tags'
      ? row[header].split(/[,;|]/).map(tag => tag.trim()).filter(Boolean)
      : row[header].trim();
  });

  if (entityType === 'contacts') {
    if (!mapped.first_name) return { data: null, error: 'Nome obrigatório' };
    if (!mapped.last_name) mapped.last_name = '';
  } else if (!mapped.name) {
    return { data: null, error: 'Nome da empresa obrigatório' };
  }
  return { data: mapped };
}

interface MappedImportRecord {
  data: Record<string, unknown>;
  rowNumber: number;
}

export function mapImportBatch(
  rows: Record<string, string>[],
  rowOffset: number,
  rawHeaders: string[],
  normalizedHeaders: string[],
  validFields: string[],
  userId: string,
  entityType: ImportEntityType,
): { records: MappedImportRecord[]; errors: ImportResult['errors'] } {
  const errors: ImportResult['errors'] = [];
  const records = rows.flatMap((row, batchIndex) => {
    const rowNumber = rowOffset + batchIndex + 2;
    const mapped = mapImportRow(
      row,
      rawHeaders,
      normalizedHeaders,
      validFields,
      userId,
      entityType,
    );
    if (mapped.error) errors.push({ row: rowNumber, message: mapped.error });
    return mapped.data ? [{ data: mapped.data, rowNumber }] : [];
  });
  return { records, errors };
}

/**
 * Grava uma empresa importada.
 *
 * `companies` nao tem as colunas `name`, `email`, `phone`, `city` nem `address`:
 * nome e `nome_crm` e contato/endereco vivem em `company_emails`,
 * `company_phones` e `company_addresses`. O `insert` direto que existia aqui
 * falhava em 100% das linhas (CORE-009). Reaproveita a mesma traducao de
 * aliases e o mesmo RPC composto que o cadastro manual usa.
 */
async function persistImportedCompany(
  row: Record<string, unknown>,
  userId: string,
): Promise<{ error?: string }> {
  try {
    const aliased = Object.fromEntries(Object.entries(row).filter(([key]) => key !== 'user_id'));
    // O mapeamento do CSV produz as chaves de alias que estes dois helpers esperam.
    const input = aliased as Parameters<typeof prepareCompanyRelations>[0];
    const { phones, emails, addresses } = prepareCompanyRelations(input);
    const record = { ...prepareCompanyWrite(input), user_id: userId };
    const { error } = await callExternalRpc<unknown>('persist_company_composite', {
      _id: crypto.randomUUID(), _record: record, _create: true,
      _phones: phones, _emails: emails, _addresses: addresses,
    });
    if (error) return { error: error.message };
    return {};
  } catch (error) {
    return { error: error instanceof Error ? error.message : 'Erro ao importar empresa' };
  }
}

export function useBulkImport(entityType: ImportEntityType) {
  const { user } = useAuth();
  const qc = useQueryClient();
  const [preview, setPreview] = useState<Record<string, string>[]>([]);
  const [headers, setHeaders] = useState<string[]>([]);
  const [file, setFile] = useState<File | null>(null);
  const [progresso, setProgresso] = useState<ImportProgress | null>(null);
  const cancelado = useRef(false);

  const validFields = entityType === 'contacts' ? CONTACT_FIELDS : COMPANY_FIELDS;

  const parseFile = useCallback((f: File) => {
    setFile(f);
    Papa.parse(f, {
      header: true,
      skipEmptyLines: true,
      encoding: 'UTF-8',
      preview: 5,
      complete: (results) => {
        const rawHeaders = results.meta.fields ?? [];
        const normalized = normalizeHeaders(rawHeaders);
        setHeaders(normalized);
        const rows = (results.data as Record<string, string>[]).map(row => {
          const mapped: Record<string, string> = {};

          rawHeaders.forEach((h, i) => {
            mapped[normalized[i]] = row[h];
          });
          return mapped;
        });
        setPreview(rows);
      },
      error: () => toast.error('Erro ao ler o arquivo CSV'),
    });
  }, []);

  const importMutation = useMutation({
    mutationFn: async (): Promise<ImportResult> => {
      if (!file) throw new Error('Nenhum arquivo selecionado');
      cancelado.current = false;
      setProgresso(null);

      return new Promise((resolve, reject) => {
        Papa.parse(file, {
          header: true,
          skipEmptyLines: true,
          encoding: 'UTF-8',
          complete: async (results) => {
            const rawHeaders = results.meta.fields ?? [];
            const normalized = normalizeHeaders(rawHeaders);
            const rows = results.data as Record<string, string>[];
            const errors: { row: number; message: string }[] = [];
            let success = 0;

            if (!user) { reject(new Error('Não autenticado')); return; }

            const BATCH_SIZE = 50;
            setProgresso({ processados: 0, total: rows.length });
            for (let i = 0; i < rows.length; i += BATCH_SIZE) {
              // Interrupção entre lotes: o que já foi gravado fica gravado, e o
              // resultado diz que parou no meio em vez de posar de concluído.
              if (cancelado.current) {
                resolve({ total: rows.length, success, errors, cancelado: true });
                return;
              }
              const batch = mapImportBatch(
                rows.slice(i, i + BATCH_SIZE),
                i,
                rawHeaders,
                normalized,
                validFields,
                user.id,
                entityType,
              );
              errors.push(...batch.errors);

              if (batch.records.length > 0 && entityType === 'contacts') {
                const payloads = batch.records.map(record => record.data);
                const { error } = await supabase.from('contacts').insert(payloads as TablesInsert<'contacts'>[]);

                if (error) {
                  batch.records.forEach(record => {
                    errors.push({ row: record.rowNumber, message: error.message });
                  });
                } else {
                  success += batch.records.length;
                }
              } else if (batch.records.length > 0) {
                for (const record of batch.records) {
                  const { error } = await persistImportedCompany(record.data, user.id);
                  if (error) errors.push({ row: record.rowNumber, message: error });
                  else success += 1;
                }
              }

              setProgresso({ processados: Math.min(i + BATCH_SIZE, rows.length), total: rows.length });
            }

            resolve({ total: rows.length, success, errors, cancelado: false });
          },
          error: (err) => reject(err),
        });
      });
    },
    onSuccess: (result) => {
      qc.invalidateQueries({ queryKey: [entityType] });
      qc.invalidateQueries({ queryKey: [entityType === 'contacts' ? 'external-contacts' : 'external-companies'] });
      if (result.cancelado) {
        toast.warning(`Importação interrompida: ${result.success} de ${result.total} registros foram gravados`);
      } else {
        toast.success(`Importação concluída: ${result.success}/${result.total} registros`);
      }
      if (result.errors.length > 0) {
        toast.warning(`${result.errors.length} erros encontrados`);
      }
    },
    onError: (err: Error) => toast.error(`Erro na importação: ${parseApiError(err)}`),
  });

  const reset = useCallback(() => {
    setPreview([]);
    setHeaders([]);
    setFile(null);
    setProgresso(null);
    cancelado.current = false;
  }, []);

  /** Pede a parada; ela acontece no fim do lote em andamento. */
  const cancelarImportacao = useCallback(() => {
    cancelado.current = true;
  }, []);

  return {
    parseFile,
    preview,
    headers,
    file,
    validFields,
    importMutation,
    reset,
    progresso,
    cancelarImportacao,
    isImporting: importMutation.isPending,
  };
}
