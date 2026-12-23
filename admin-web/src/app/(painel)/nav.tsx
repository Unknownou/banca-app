'use client';

import Link from 'next/link';
import { usePathname } from 'next/navigation';

const links = [
  { href: '/', label: 'Painel' },
  { href: '/candidaturas', label: 'Candidaturas' },
  { href: '/utilizadores', label: 'Utilizadores' },
  { href: '/produtos', label: 'Produtos' },
  { href: '/encomendas', label: 'Encomendas' },
  { href: '/tesouraria', label: 'Tesouraria' },
];

export function Nav({ pendingCount }: { pendingCount: number }) {
  const pathname = usePathname();

  return (
    <nav className="flex gap-1">
      {links.map((link) => {
        const active =
          link.href === '/'
            ? pathname === '/'
            : pathname.startsWith(link.href);

        return (
          <Link
            key={link.href}
            href={link.href}
            aria-current={active ? 'page' : undefined}
            className={`rounded-lg px-3 py-1.5 text-sm font-medium transition ${
              active
                ? 'bg-banca-surface-blue text-banca-primary'
                : 'text-banca-muted hover:text-banca-text'
            }`}
          >
            {link.label}
            {link.href === '/candidaturas' && pendingCount > 0 ? (
              <span className="ml-1.5 rounded-full bg-banca-warning px-1.5 py-0.5 text-xs font-semibold text-white">
                {pendingCount}
              </span>
            ) : null}
          </Link>
        );
      })}
    </nav>
  );
}
