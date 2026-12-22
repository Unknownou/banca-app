import { Badge, ButtonLink, Cell, Empty, Panel, Table } from '@/components/ui';
import { applicationsByStatus } from '@/data/applications';
import { requireAdmin } from '@/lib/auth';
import { date, phone, sinceNow } from '@/lib/format';
import type { KycStatus } from '@/lib/types';

export const metadata = { title: 'Candidaturas — BANCA Administração' };

const tabs: Array<{ status: KycStatus; label: string }> = [
  { status: 'pending', label: 'Por rever' },
  { status: 'approved', label: 'Aprovadas' },
  { status: 'rejected', label: 'Rejeitadas' },
];

const emptyMessage: Record<KycStatus, string> = {
  pending: 'Nenhuma candidatura à espera de decisão.',
  approved: 'Nenhuma candidatura aprovada.',
  rejected: 'Nenhuma candidatura rejeitada.',
  none: 'Nenhuma candidatura.',
};

export default async function CandidaturasPage({
  searchParams,
}: {
  searchParams: Promise<{ estado?: string }>;
}) {
  await requireAdmin();

  const { estado } = await searchParams;
  const status: KycStatus = tabs.some((t) => t.status === estado)
    ? (estado as KycStatus)
    : 'pending';

  const applications = await applicationsByStatus(status);

  return (
    <div className="space-y-6">
      <div>
        <h1 className="text-xl font-semibold tracking-tight text-banca-text">
          Candidaturas de loja
        </h1>
        <p className="mt-0.5 text-sm text-banca-muted">
          Mais antiga primeiro: quem espera há mais tempo aparece em cima.
        </p>
      </div>

      <nav className="flex gap-1">
        {tabs.map((tab) => (
          <a
            key={tab.status}
            href={`/candidaturas?estado=${tab.status}`}
            aria-current={tab.status === status ? 'page' : undefined}
            className={`rounded-lg px-3 py-1.5 text-sm font-medium transition ${
              tab.status === status
                ? 'bg-banca-surface-blue text-banca-primary'
                : 'text-banca-muted hover:text-banca-text'
            }`}
          >
            {tab.label}
          </a>
        ))}
      </nav>

      <Panel title={`${applications.length} candidatura(s)`}>
        {applications.length === 0 ? (
          <Empty title={emptyMessage[status]}>
            {status === 'pending' ? (
              <>
                A aplicação móvel ainda grava valores de demonstração no lugar
                das fotografias de KYC, por isso uma candidatura submetida hoje
                chegaria aqui sem documentos para rever.
              </>
            ) : null}
          </Empty>
        ) : (
          <Table
            head={['Loja', 'Proprietário', 'Contacto', 'Província', 'Submetida', '']}
          >
            {applications.map((app) => (
              <tr key={app.profileId} className="hover:bg-banca-bg">
                <Cell>
                  <span className="font-medium">{app.storeName}</span>
                </Cell>
                <Cell muted>{app.ownerName}</Cell>
                <Cell muted>{phone(app.contactPhone ?? app.ownerPhone)}</Cell>
                <Cell muted>{app.province}</Cell>
                <Cell muted>
                  {date(app.submittedAt)}
                  <span className="ml-2 text-xs text-banca-hint">
                    {sinceNow(app.submittedAt)}
                  </span>
                </Cell>
                <Cell>
                  <div className="flex items-center justify-end gap-2">
                    {app.status === 'rejected' ? (
                      <Badge tone="error">Rejeitada</Badge>
                    ) : app.status === 'approved' ? (
                      <Badge tone="success">Aprovada</Badge>
                    ) : null}
                    <ButtonLink href={`/candidaturas/${app.profileId}`}>
                      Ver
                    </ButtonLink>
                  </div>
                </Cell>
              </tr>
            ))}
          </Table>
        )}
      </Panel>
    </div>
  );
}
