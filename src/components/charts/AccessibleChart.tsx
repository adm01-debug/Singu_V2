import type { ReactNode } from 'react';
import { cn } from '@/lib/utils';

export interface AccessibleChartColumn {
  /** Chave do campo na linha de dados */
  key: string;
  /** Rótulo legível da coluna (cabeçalho da tabela equivalente) */
  label: string;
}

export interface AccessibleChartProps {
  /** Título curto do gráfico; vira o nome acessível */
  title: string;
  /** Resumo em uma frase do que o gráfico mostra (vai para aria-describedby) */
  summary?: string;
  /** Dados que o gráfico desenha — a mesma série, sem transformação */
  data: ReadonlyArray<Record<string, unknown>>;
  /** Colunas da tabela equivalente para leitores de tela */
  columns: ReadonlyArray<AccessibleChartColumn>;
  /** O gráfico visual (Recharts, canvas, o que for) */
  children: ReactNode;
  className?: string;
}

/**
 * PD-11.1/PD-11.2 — alternativa textual para gráficos.
 *
 * O conteúdo visual continua sendo desenhado por `children`; em paralelo é
 * renderizada uma tabela real, invisível na tela e legível por leitores de
 * tela. Isso resolve os três problemas clássicos: gráfico sem nome acessível,
 * dados só em cor/forma e ausência de tabela para navegação por leitor.
 */
export function AccessibleChart({
  title,
  summary,
  data,
  columns,
  children,
  className,
}: AccessibleChartProps) {
  const summaryId = `chart-summary-${title.replace(/[^a-zA-Z0-9]+/g, '-').toLowerCase()}`;

  return (
    <figure className={cn('m-0', className)} role="group" aria-labelledby={`${summaryId}-title`}>
      <figcaption id={`${summaryId}-title`} className="text-sm font-medium text-foreground">
        {title}
      </figcaption>
      {summary ? (
        <p id={summaryId} className="text-xs text-muted-foreground">
          {summary}
        </p>
      ) : null}
      <div aria-hidden="true">{children}</div>
      <div className="sr-only">
        <table aria-describedby={summary ? summaryId : undefined}>
          <caption>{`Dados do gráfico: ${title}`}</caption>
          <thead>
            <tr>
              {columns.map((column) => (
                <th key={column.key} scope="col">
                  {column.label}
                </th>
              ))}
            </tr>
          </thead>
          <tbody>
            {data.map((row, index) => (
              <tr key={index}>
                {columns.map((column, columnIndex) => {
                  const value = row[column.key];
                  const text =
                    value === null || value === undefined
                      ? '—'
                      : typeof value === 'number'
                        ? value.toLocaleString('pt-BR', { maximumFractionDigits: 2 })
                        : String(value);
                  return columnIndex === 0 ? (
                    <th key={column.key} scope="row">
                      {text}
                    </th>
                  ) : (
                    <td key={column.key}>{text}</td>
                  );
                })}
              </tr>
            ))}
          </tbody>
        </table>
      </div>
    </figure>
  );
}
