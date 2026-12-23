import Link from 'next/link';
import { notFound } from 'next/navigation';

import { Badge, Notice, Panel } from '@/components/ui';
import { applicationById, documentLink } from '@/data/applications';
import { requireAdmin } from '@/lib/auth';
import { dateTime, phone } from '@/lib/format';

import { DecisionForm } from './decision-form';
import { DocumentCard } from './document-card';

export const metadata = { title: 'Candidatura — BANCA Administração' };

export default async function CandidaturaPage({
  params,
}: {
  params: Promise<{ id: string }>;
}) {
  await requireAdmin();

  const { id } = await params;
  const app = await applicationById(id);

  if (!app) notFound();

  // Os URLs assinados são gerados aqui, no servidor, e duram minutos.
  const [biFront, biBack, selfie, establishment] = await Promise.all([
    documentLink(app.documents.biFront),
    documentLink(app.documents.biBack),
    documentLink(app.documents.selfie),
    documentLink(app.documents.establishment),
  ]);

  const anyPlaceholder = [biFront, biBack, selfie, establishment].some(
    (d) => d.kind === 'placeholder',
  );

  return (
    <div className="space-y-6">
      <div>
        <Link
          href="/candidaturas"
          className="text-sm text-banca-muted hover:text-banca-primary"
        >
          ← Candidaturas
        </Link>
        <div className="mt-2 flex items-center gap-3">
          <h1 className="text-xl font-semibold tracking-tight text-banca-text">
            {app.storeName}
          </h1>
          {app.status === 'pending' ? (
            <Badge tone="warning">Por rever</Badge>
          ) : app.status === 'approved' ? (
            <Badge tone="success">Aprovada</Badge>
          ) : (
            <Badge tone="error">Rejeitada</Badge>
          )}
        </div>
      </div>

      {anyPlaceholder ? (
        <Notice title="Esta candidatura não tem documentos verdadeiros">
          A aplicação móvel grava um valor de demonstração no lugar de cada
          fotografia (<code>mock_path_…</code>), em vez de a carregar para o
          armazenamento. Não há nada para rever aqui enquanto o carregamento
          real não existir na app.
        </Notice>
      ) : null}

      <div className="grid gap-6 lg:grid-cols-[2fr_1fr]">
        <Panel
          title="Documentos"
          description="Ligações assinadas, válidas por 5 minutos."
        >
          <div className="grid gap-4 p-5 sm:grid-cols-2">
            <DocumentCard label="BI — frente" link={biFront} />
            <DocumentCard label="BI — verso" link={biBack} />
            <DocumentCard label="Selfie" link={selfie} />
            <DocumentCard label="Estabelecimento" link={establishment} />
          </div>
        </Panel>

        <div className="space-y-6">
          <Panel title="Identificação">
            <dl className="divide-y divide-banca-border text-sm">
              <Row label="Proprietário" value={app.ownerName} />
              <Row label="Telefone" value={phone(app.ownerPhone)} />
              <Row label="Província" value={app.province} />
              <Row label="NUIT" value={app.nuit} />
              <Row label="Nº do BI" value={app.biNumber} />
            </dl>
          </Panel>

          <Panel title="Loja">
            <dl className="divide-y divide-banca-border text-sm">
              <Row label="Nome" value={app.storeName} />
              <Row label="Categoria" value={app.storeCategory} />
              <Row
                label="Endereço"
                value={
                  app.slug
                    ? `/${app.slug}`
                    : app.status === 'approved'
                      ? 'A LOJA NÃO EXISTE — esta candidatura foi aprovada sem a criar'
                      : app.status === 'rejected'
                        ? 'sem loja'
                        : 'criado na aprovação'
                }
              />
            </dl>
          </Panel>

          <Panel title="Histórico">
            <dl className="divide-y divide-banca-border text-sm">
              <Row label="Submetida" value={dateTime(app.submittedAt)} />
              <Row label="Revista" value={dateTime(app.reviewedAt)} />
              {app.reviewedByName ? (
                <Row label="Decidida por" value={app.reviewedByName} />
              ) : null}
              {app.rejectionReason ? (
                <Row label="Motivo da rejeição" value={app.rejectionReason} />
              ) : null}
            </dl>
          </Panel>
        </div>
      </div>

      {app.status === 'pending' ? (
        <Panel
          title="Decisão"
          description="Aprovar cria a loja e deixa o vendedor publicar. Fica registado quem decidiu."
        >
          <div className="p-5">
            <DecisionForm kycId={app.id} />
          </div>
        </Panel>
      ) : null}
    </div>
  );
}

function Row({ label, value }: { label: string; value: string }) {
  return (
    <div className="flex gap-4 px-5 py-2.5">
      <dt className="w-32 shrink-0 text-banca-muted">{label}</dt>
      <dd className="min-w-0 break-words text-banca-text">{value}</dd>
    </div>
  );
}
