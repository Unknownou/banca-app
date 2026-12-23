'use client';

import { useMemo, useState } from 'react';
import { Badge, Cell, Empty, Table } from '@/components/ui';
import type { PersonRow } from '@/data/people';
import { date, phone } from '@/lib/format';

type RoleFilter = 'all' | 'buyer' | 'seller';
type StoreFilter = 'all' | 'verified' | 'pending' | 'none';

export function PeopleTable({ rows }: { rows: PersonRow[] }) {
  const [query, setQuery] = useState('');
  const [role, setRole] = useState<RoleFilter>('all');
  const [store, setStore] = useState<StoreFilter>('all');

  const filtered = useMemo(() => {
    const term = query.trim().toLocaleLowerCase('pt-PT');
    return rows.filter((person) => {
      const matchesQuery =
        !term ||
        [person.fullName, person.phone ?? '', person.storeName ?? '', person.province]
          .some((value) => value.toLocaleLowerCase('pt-PT').includes(term));
      const matchesRole = role === 'all' || person.role === role;
      const matchesStore =
        store === 'all' ||
        (store === 'verified' && person.storeVerified === true) ||
        (store === 'pending' && person.role === 'seller' && person.storeVerified === false) ||
        (store === 'none' && person.storeName === null);
      return matchesQuery && matchesRole && matchesStore;
    });
  }, [rows, query, role, store]);

  return (
    <section className="space-y-4">
      <div className="grid gap-3 sm:grid-cols-[minmax(0,1fr)_180px_190px]">
        <label className="grid gap-1 text-xs font-medium text-banca-muted">
          Pesquisar utilizadores
          <input
            type="search"
            value={query}
            onChange={(event) => setQuery(event.target.value)}
            placeholder="Nome, telefone, loja ou província"
            className="w-full rounded-lg border border-banca-border bg-white px-3 py-2.5 text-sm text-banca-text outline-none focus:border-banca-primary focus:ring-2 focus:ring-banca-surface-blue"
          />
        </label>
        <label className="grid gap-1 text-xs font-medium text-banca-muted">
          Tipo de utilizador
          <select
            value={role}
            onChange={(event) => setRole(event.target.value as RoleFilter)}
            className="w-full rounded-lg border border-banca-border bg-white px-3 py-2.5 text-sm text-banca-text outline-none focus:border-banca-primary"
          >
            <option value="all">Todos</option>
            <option value="buyer">Compradores</option>
            <option value="seller">Vendedores</option>
          </select>
        </label>
        <label className="grid gap-1 text-xs font-medium text-banca-muted">
          Estado da loja
          <select
            value={store}
            onChange={(event) => setStore(event.target.value as StoreFilter)}
            className="w-full rounded-lg border border-banca-border bg-white px-3 py-2.5 text-sm text-banca-text outline-none focus:border-banca-primary"
          >
            <option value="all">Todos os estados</option>
            <option value="verified">Verificadas</option>
            <option value="pending">Por verificar</option>
            <option value="none">Sem loja</option>
          </select>
        </label>
      </div>

      <div className="flex flex-wrap items-center justify-between gap-2 text-sm">
        <p className="text-banca-muted" aria-live="polite">
          A mostrar <strong className="text-banca-text">{filtered.length}</strong> de {rows.length} utilizadores carregados.
        </p>
        {(query || role !== 'all' || store !== 'all') ? (
          <button
            type="button"
            onClick={() => { setQuery(''); setRole('all'); setStore('all'); }}
            className="rounded-lg px-3 py-1.5 font-medium text-banca-primary hover:bg-banca-surface-blue"
          >
            Limpar filtros
          </button>
        ) : null}
      </div>

      <div className="overflow-hidden rounded-xl border border-banca-border bg-white">
        {filtered.length === 0 ? (
          <Empty title="Nenhum utilizador corresponde aos filtros.">
            Altere os termos de pesquisa ou limpe os filtros para voltar a ver a lista.
          </Empty>
        ) : (
          <Table head={['Nome', 'Telefone', 'Papel', 'Loja', 'Província', 'Registo']}>
            {filtered.map((person) => (
              <tr key={person.id} className="hover:bg-banca-bg">
                <Cell>
                  <span className="font-medium">{person.fullName}</span>
                  {person.isAdmin ? <span className="ml-2"><Badge tone="info">Admin</Badge></span> : null}
                </Cell>
                <Cell muted>{phone(person.phone)}</Cell>
                <Cell muted>{person.role === 'seller' ? 'Vendedor' : 'Comprador'}</Cell>
                <Cell muted>
                  {person.storeName ? (
                    <>
                      {person.storeName}
                      {person.storeVerified
                        ? <span className="ml-2"><Badge tone="success">Verificada</Badge></span>
                        : <span className="ml-2"><Badge tone="warning">Por verificar</Badge></span>}
                    </>
                  ) : '—'}
                </Cell>
                <Cell muted>{person.province}</Cell>
                <Cell muted>{date(person.createdAt)}</Cell>
              </tr>
            ))}
          </Table>
        )}
      </div>
    </section>
  );
}
