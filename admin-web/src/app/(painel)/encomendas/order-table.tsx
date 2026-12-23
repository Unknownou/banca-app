'use client';

import { useMemo, useState } from 'react';
import { Badge, Cell, Empty, Table } from '@/components/ui';
import type { OrderRow } from '@/data/orders';
import type { PurchaseStatus } from '@/lib/types';
import { date, meticais, phone } from '@/lib/format';

const statusLabel: Record<PurchaseStatus, string> = {
  pending_payment: 'Por pagar',
  payment_failed: 'Pagamento falhou',
  paid: 'Paga',
  shipped: 'Expedida',
  delivered: 'Entregue',
  cancelled: 'Cancelada',
};
const statusTone: Record<PurchaseStatus, 'neutral' | 'success' | 'warning' | 'error' | 'info'> = {
  pending_payment: 'warning',
  payment_failed: 'error',
  paid: 'info',
  shipped: 'info',
  delivered: 'success',
  cancelled: 'neutral',
};

export function OrderTable({ rows }: { rows: OrderRow[] }) {
  const [query, setQuery] = useState('');
  const [status, setStatus] = useState<'all' | PurchaseStatus>('all');

  const filtered = useMemo(() => {
    const term = query.trim().toLocaleLowerCase('pt-PT');
    return rows.filter((order) => {
      const matchesQuery = !term ||
        [order.id, order.buyerName, order.buyerPhone, order.storeName ?? '']
          .some((value) => value.toLocaleLowerCase('pt-PT').includes(term));
      return matchesQuery && (status === 'all' || order.status === status);
    });
  }, [rows, query, status]);

  return (
    <section className="space-y-4">
      <div className="grid gap-3 sm:grid-cols-[minmax(0,1fr)_220px]">
        <label className="grid gap-1 text-xs font-medium text-banca-muted">
          Pesquisar encomendas
          <input type="search" value={query} onChange={(event) => setQuery(event.target.value)}
            placeholder="Referência, comprador, telefone ou loja"
            className="w-full rounded-lg border border-banca-border bg-white px-3 py-2.5 text-sm text-banca-text outline-none focus:border-banca-primary focus:ring-2 focus:ring-banca-surface-blue" />
        </label>
        <label className="grid gap-1 text-xs font-medium text-banca-muted">
          Estado da encomenda
          <select value={status} onChange={(event) => setStatus(event.target.value as 'all' | PurchaseStatus)}
            className="w-full rounded-lg border border-banca-border bg-white px-3 py-2.5 text-sm text-banca-text">
            <option value="all">Todos os estados</option>
            {Object.entries(statusLabel).map(([value, label]) => <option key={value} value={value}>{label}</option>)}
          </select>
        </label>
      </div>
      <div className="flex flex-wrap items-center justify-between gap-2 text-sm">
        <p className="text-banca-muted" aria-live="polite">A mostrar <strong className="text-banca-text">{filtered.length}</strong> de {rows.length} encomendas carregadas.</p>
        {(query || status !== 'all') ? (
          <button type="button" onClick={() => { setQuery(''); setStatus('all'); }}
            className="rounded-lg px-3 py-1.5 font-medium text-banca-primary hover:bg-banca-surface-blue">Limpar filtros</button>
        ) : null}
      </div>
      <div className="overflow-hidden rounded-xl border border-banca-border bg-white">
        {filtered.length === 0 ? <Empty title="Nenhuma encomenda corresponde aos filtros." /> : (
          <Table head={['Comprador', 'Contacto', 'Loja', 'Total', 'Comissão', 'Líquido', 'Estado', 'Data']}>
            {filtered.map((order) => (
              <tr key={order.id} className="hover:bg-banca-bg">
                <Cell><span className="font-medium">{order.buyerName}</span><p className="text-xs text-banca-muted">{order.id}</p></Cell>
                <Cell muted>{phone(order.buyerPhone)}</Cell>
                <Cell muted>{order.storeName ?? '—'}</Cell>
                <Cell>{meticais(order.total)}</Cell>
                <Cell muted>{meticais(order.commission)}</Cell>
                <Cell muted>{meticais(order.sellerNet)}</Cell>
                <Cell>
                  <Badge tone={statusTone[order.status]}>{statusLabel[order.status]}</Badge>
                  {order.refundStatus ? <span className="ml-2"><Badge tone="warning">Reembolso {order.refundStatus}</Badge></span> : null}
                </Cell>
                <Cell muted>{date(order.createdAt)}</Cell>
              </tr>
            ))}
          </Table>
        )}
      </div>
    </section>
  );
}
