import { toast } from 'sonner';
import { logger } from '@/lib/logger';
import { ErroDeRegra } from './relatoriosAgendadosRegras';

/** Erro de regra vira aviso ao usuário; qualquer outro vai para o log e mostra a mensagem genérica. */
export function avisarErro(contexto: string, erro: unknown, mensagemGenerica: string): void {
  if (erro instanceof ErroDeRegra) {
    toast.error(erro.message);
    return;
  }
  logger.error(contexto, erro);
  toast.error(mensagemGenerica);
}
