import Link from 'next/link';

/** Painel com título, a caixa de que o resto do portal é feito. */
export function Panel({
  title,
  description,
  action,
  children,
}: {
  title: string;
  description?: string;
  action?: React.ReactNode;
  children: React.ReactNode;
}) {
  return (
    <section className="rounded-xl border border-banca-border bg-white">
      <header className="flex items-start justify-between gap-4 border-b border-banca-border px-5 py-4">
        <div>
          <h2 className="text-base font-semibold text-banca-text">{title}</h2>
          {description ? (
            <p className="mt-0.5 text-sm text-banca-muted">{description}</p>
          ) : null}
        </div>
        {action}
      </header>
      {children}
    </section>
  );
}

export function Metric({
  label,
  value,
  hint,
  tone = 'neutral',
}: {
  label: string;
  value: string | number;
  hint?: string;
  tone?: 'neutral' | 'warning' | 'success';
}) {
  const valueTone =
    tone === 'warning'
      ? 'text-banca-warning'
      : tone === 'success'
        ? 'text-banca-success'
        : 'text-banca-text';

  return (
    <div className="rounded-xl border border-banca-border bg-white px-5 py-4">
      <p className="text-sm text-banca-muted">{label}</p>
      <p className={`mt-1 text-2xl font-semibold tracking-tight ${valueTone}`}>
        {value}
      </p>
      {hint ? <p className="mt-1 text-xs text-banca-hint">{hint}</p> : null}
    </div>
  );
}

type BadgeTone = 'neutral' | 'success' | 'warning' | 'error' | 'info';

const badgeTones: Record<BadgeTone, string> = {
  neutral: 'bg-slate-100 text-slate-700',
  success: 'bg-green-50 text-banca-success',
  warning: 'bg-amber-50 text-banca-warning',
  error: 'bg-red-50 text-banca-error',
  info: 'bg-banca-surface-blue text-banca-primary',
};

export function Badge({
  children,
  tone = 'neutral',
}: {
  children: React.ReactNode;
  tone?: BadgeTone;
}) {
  return (
    <span
      className={`inline-flex items-center rounded-full px-2 py-0.5 text-xs font-medium ${badgeTones[tone]}`}
    >
      {children}
    </span>
  );
}

/** Estado vazio honesto: diz o que não há e porquê, sem fingir um erro. */
export function Empty({
  title,
  children,
}: {
  title: string;
  children?: React.ReactNode;
}) {
  return (
    <div className="px-5 py-12 text-center">
      <p className="text-sm font-medium text-banca-text">{title}</p>
      {children ? (
        <div className="mx-auto mt-2 max-w-lg text-sm text-banca-muted">
          {children}
        </div>
      ) : null}
    </div>
  );
}

/** Aviso para o que o portal ainda não faz, para não se confundir com avaria. */
export function Notice({
  title,
  children,
}: {
  title: string;
  children: React.ReactNode;
}) {
  return (
    <div className="rounded-xl border border-amber-200 bg-amber-50 px-5 py-4">
      <p className="text-sm font-semibold text-banca-warning">{title}</p>
      <div className="mt-1 text-sm text-amber-900">{children}</div>
    </div>
  );
}

export function Table({
  head,
  children,
}: {
  head: string[];
  children: React.ReactNode;
}) {
  return (
    <div className="overflow-x-auto">
      <table className="w-full text-sm">
        <thead>
          <tr className="border-b border-banca-border text-left">
            {head.map((h) => (
              <th
                key={h}
                className="px-5 py-2.5 text-xs font-semibold uppercase tracking-wide text-banca-muted"
              >
                {h}
              </th>
            ))}
          </tr>
        </thead>
        <tbody className="divide-y divide-banca-border">{children}</tbody>
      </table>
    </div>
  );
}

export function Cell({
  children,
  muted = false,
}: {
  children: React.ReactNode;
  muted?: boolean;
}) {
  return (
    <td className={`px-5 py-3 ${muted ? 'text-banca-muted' : 'text-banca-text'}`}>
      {children}
    </td>
  );
}

export function ButtonLink({
  href,
  children,
}: {
  href: string;
  children: React.ReactNode;
}) {
  return (
    <Link
      href={href}
      className="inline-flex items-center rounded-lg bg-banca-primary px-3 py-1.5 text-sm font-medium text-white transition hover:bg-banca-primary-light"
    >
      {children}
    </Link>
  );
}
