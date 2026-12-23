'use client';

import { useMemo, useState } from 'react';
import { Badge, Cell, Empty, Table } from '@/components/ui';
import type { ProductRow } from '@/data/catalogue';
import { date, meticais } from '@/lib/format';

type ActivityFilter = 'all' | 'active' | 'inactive';
type StockFilter = 'all' | 'out' | 'low';

export function ProductTable({ rows }: { rows: ProductRow[] }) {
  const [query, setQuery] = useState('');
  const [activity, setActivity] = useState<ActivityFilter>('all');
  const [stock, setStock] = useState<StockFilter>('all');

  const filtered = useMemo(() => {
    const term = query.trim().toLocaleLowerCase('pt-PT');
    return rows.filter((product) => {
      const matchesQuery = !term ||
        [product.name, product.storeName ?? '', product.category]
          .some((value) => value.toLocaleLowerCase('pt-PT').includes(term));
      const matchesActivity = activity === 'all' ||
        (activity === 'active' && product.active) ||
        (activity === 'inactive' && !product.active);
      const matchesStock = stock === 'all' ||
        (stock === 'out' && product.stock <= 0) ||
        (stock === 'low' && product.stock > 0 && product.stock <= 5);
      return matchesQuery && matchesActivity && matchesStock;
    });
  }, [rows, query, activity, stock]);

  return (
    <section className="space-y-4">
      <div className="grid gap-3 sm:grid-cols-[minmax(0,1fr)_180px_180px]">
        <label className="grid gap-1 text-xs font-medium text-banca-muted">
          Pesquisar produtos
          <input type="search" value={query} onChange={(event) => setQuery(event.target.value)}
            placeholder="Produto, loja ou categoria"
            className="w-full rounded-lg border border-banca-border bg-white px-3 py-2.5 text-sm text-banca-text outline-none focus:border-banca-primary focus:ring-2 focus:ring-banca-surface-blue" />
        </label>
        <label className="grid gap-1 text-xs font-medium text-banca-muted">
          Estado
          <select value={activity} onChange={(event) => setActivity(event.target.value as ActivityFilter)}
            className="w-full rounded-lg border border-banca-border bg-white px-3 py-2.5 text-sm text-banca-text">
            <option value="all">Todos</option><option value="active">Activos</option><option value="inactive">Inactivos</option>
          </select>
        </label>
        <label className="grid gap-1 text-xs font-medium text-banca-muted">
          Stock
          <select value={stock} onChange={(event) => setStock(event.target.value as StockFilter)}
            className="w-full rounded-lg border border-banca-border bg-white px-3 py-2.5 text-sm text-banca-text">
            <option value="all">Todo o stock</option><option value="out">Sem stock</option><option value="low">Stock baixo (1–5)</option>
          </select>
        </label>
      </div>
      <div className="flex flex-wrap items-center justify-between gap-2 text-sm">
        <p className="text-banca-muted" aria-live="polite">A mostrar <strong className="text-banca-text">{filtered.length}</strong> de {rows.length} produtos carregados.</p>
        {(query || activity !== 'all' || stock !== 'all') ? (
          <button type="button" onClick={() => { setQuery(''); setActivity('all'); setStock('all'); }}
            className="rounded-lg px-3 py-1.5 font-medium text-banca-primary hover:bg-banca-surface-blue">Limpar filtros</button>
        ) : null}
      </div>
      <div className="overflow-hidden rounded-xl border border-banca-border bg-white">
        {filtered.length === 0 ? <Empty title="Nenhum produto corresponde aos filtros." /> : (
          <Table head={['Produto', 'Loja', 'Categoria', 'Preço', 'Stock', 'Fotos', 'Estado', 'Criado']}>
            {filtered.map((product) => (
              <tr key={product.id} className="hover:bg-banca-bg">
                <Cell><span className="font-medium">{product.name}</span></Cell>
                <Cell muted>{product.storeName ?? '—'}</Cell>
                <Cell muted>{product.category}</Cell>
                <Cell>{meticais(product.price)}</Cell>
                <Cell muted>{product.stock}</Cell>
                <Cell muted>{product.photoCount}</Cell>
                <Cell>{product.active ? <Badge tone="success">Activo</Badge> : <Badge>Inactivo</Badge>}</Cell>
                <Cell muted>{date(product.createdAt)}</Cell>
              </tr>
            ))}
          </Table>
        )}
      </div>
    </section>
  );
}
