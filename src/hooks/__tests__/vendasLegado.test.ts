import { describe, expect, it } from 'vitest';
import { paraLinha, validarCliente, validarMotivoExclusao } from '../useClientesAvulsos';
import { estaAtrasada, ordenarTarefas, transicoesPermitidas, validarTarefa, type SalesTask } from '../useSalesTasks';

const cli = { name: 'Ana', email: '', phone: '', company: '', total_value: '' };
const tar = { title: 'Ligar para Ana', description: '', type: 'call' as const, priority: 'high' as const, due: '', clientId: '', salespersonId: '' };
const t = (o: Partial<SalesTask>): SalesTask => ({
  id: 'x', title: 't', description: null, type: 'call', priority: 'medium', status: 'pending', due_date: null, completed_at: null,
  client_id: null, sale_id: null, salesperson_id: null, created_at: '', updated_at: '', deleted_at: null, deleted_by: null, delete_reason: null, ...o,
});

describe('clientes avulsos', () => {
  it('valida nome, e-mail, telefone e valor', () => {
    expect(validarCliente({ ...cli, name: 'A' })).toMatch(/nome/i);
    expect(validarCliente({ ...cli, email: 'x@' })).toMatch(/E-mail/);
    expect(validarCliente({ ...cli, phone: '123' })).toMatch(/Telefone/);
    expect(validarCliente({ ...cli, total_value: '-5' })).toMatch(/negativo/);
    expect(validarCliente({ ...cli, total_value: 'abc' })).toMatch(/inválido/);
    expect(validarCliente({ ...cli, email: 'a@b.com', phone: '(11) 99999-0000', total_value: '1500,50' })).toBeNull();
  });
  it('monta a linha com vazio virando null e vírgula decimal', () => {
    expect(paraLinha({ ...cli, total_value: '1500,5' })).toEqual({ name: 'Ana', email: null, phone: null, company: null, total_value: 1500.5 });
  });
  it('exige motivo de exclusão', () => {
    expect(validarMotivoExclusao(' x ')).toMatch(/motivo/);
    expect(validarMotivoExclusao('duplicado')).toBeNull();
  });
});

describe('tarefas de vendas', () => {
  it('valida título e prazo', () => {
    expect(validarTarefa({ ...tar, title: 'ab' }, '2026-12-09')).toMatch(/título/);
    expect(validarTarefa({ ...tar, due: '2026-12-01' }, '2026-12-09')).toMatch(/hoje ou depois/);
    expect(validarTarefa({ ...tar, due: '2026-12-09' }, '2026-12-09')).toBeNull();
  });
  it('só reabre tarefa encerrada', () => {
    expect(transicoesPermitidas('completed')).toEqual(['pending']);
    expect(transicoesPermitidas('cancelled')).toEqual(['pending']);
    expect(transicoesPermitidas('pending')).toContain('completed');
  });
  it('detecta atraso apenas em tarefa aberta', () => {
    const agora = new Date('2026-12-09T12:00:00Z');
    expect(estaAtrasada(t({ due_date: '2026-12-01T00:00:00Z' }), agora)).toBe(true);
    expect(estaAtrasada(t({ due_date: '2026-12-01T00:00:00Z', status: 'completed' }), agora)).toBe(false);
    expect(estaAtrasada(t({ due_date: null }), agora)).toBe(false);
  });
  it('ordena abertas primeiro, depois prioridade e prazo', () => {
    const r = ordenarTarefas([
      t({ id: 'done', status: 'completed', priority: 'high' }),
      t({ id: 'low', priority: 'low' }),
      t({ id: 'highLate', priority: 'high', due_date: '2026-12-20T00:00:00Z' }),
      t({ id: 'highSoon', priority: 'high', due_date: '2026-12-10T00:00:00Z' }),
    ]);
    expect(r.map((x) => x.id)).toEqual(['highSoon', 'highLate', 'low', 'done']);
  });
});
