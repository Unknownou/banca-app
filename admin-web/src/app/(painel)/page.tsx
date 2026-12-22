import { Metric, Notice, Panel, ButtonLink, Empty } from '@/components/ui';
import { applicationsByStatus } from '@/data/applications';
import { platformMetrics } from '@/data/metrics';
import { meticais, sinceNow } from '@/lib/format';
import { requireAdmin } from '@/lib/auth';

export const metadata = { title: 'Painel — BANCA Administração' };

export default async function PainelPage() {
  await requireAdmin();

  const [metrics, pending] = await Promise.all([
    platformMetrics(),
    applicationsByStatus('pending'),
  ]);

  return (
    <div className="space-y-6">
      <div>
        <h1 className="text-xl font-semibold tracking-tight text-banca-text">
          Visão geral da plataforma
        </h1>
        <p className="mt-0.5 text-sm text-banca-muted">
          Todos os números são lidos da base de dados. Onde aparece zero, é
          porque não há dados — não porque falhou.
        </p>
      </div>

      <Notice title="Portal em modo de leitura">
        Aprovar, rejeitar e moderar ainda não está ligado. Essas acções exigem a
        migração <code>002</code>, que cria o registo de auditoria e as funções
        que garantem que nenhuma aprovação acontece sem rasto. Até lá, o portal
        mostra o que existe, mas não altera nada.
      </Notice>

      <div className="grid grid-cols-2 gap-4 lg:grid-cols-4">
        <Metric
          label="Candidaturas por rever"
          value={metrics.pendingApplications}
          tone={metrics.pendingApplications > 0 ? 'warning' : 'neutral'}
          hint="à espera de decisão"
        />
        <Metric
          label="Lojas"
          value={metrics.sellers}
          hint={`${metrics.verifiedSellers} verificadas`}
        />
        <Metric
          label="Compradores"
          value={metrics.buyers}
        />
        <Metric
          label="Produtos"
          value={metrics.products}
          hint={`${metrics.activeProducts} activos`}
        />
        <Metric
          label="Encomendas"
          value={metrics.purchases}
          hint={`${metrics.paidPurchases} pagas`}
        />
        <Metric
          label="Receita paga"
          value={meticais(metrics.revenue)}
          tone={metrics.revenue > 0 ? 'success' : 'neutral'}
          hint="só encomendas pagas, expedidas ou entregues"
        />
        <Metric
          label="Comissão"
          value={meticais(metrics.commission)}
          hint="somada das encomendas, não recalculada"
        />
      </div>

      <Panel
        title="Candidaturas à espera"
        description="Mais antiga primeiro."
        action={
          pending.length > 0 ? (
            <ButtonLink href="/candidaturas">Ver todas</ButtonLink>
          ) : undefined
        }
      >
        {pending.length === 0 ? (
          <Empty title="Nenhuma candidatura à espera de decisão.">
            Ainda nenhum vendedor submeteu o KYC. Note-se que a aplicação móvel
            ainda grava valores de demonstração no lugar das fotografias, por
            isso uma candidatura submetida hoje chegaria aqui sem documentos.
          </Empty>
        ) : (
          <ul className="divide-y divide-banca-border">
            {pending.slice(0, 5).map((app) => (
              <li
                key={app.profileId}
                className="flex items-center gap-4 px-5 py-3"
              >
                <div className="min-w-0 flex-1">
                  <p className="truncate font-medium text-banca-text">
                    {app.storeName}
                  </p>
                  <p className="truncate text-sm text-banca-muted">
                    {app.ownerName} · {app.province}
                  </p>
                </div>
                <p className="text-sm text-banca-hint">
                  {sinceNow(app.submittedAt)}
                </p>
                <ButtonLink href={`/candidaturas/${app.profileId}`}>
                  Rever
                </ButtonLink>
              </li>
            ))}
          </ul>
        )}
      </Panel>
    </div>
  );
}
