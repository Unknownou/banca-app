import { Metric, Notice, Panel, ButtonLink, Empty } from '@/components/ui';
import { applicationsByStatus } from '@/data/applications';
import { platformMetrics } from '@/data/metrics';
import { meticais, sinceNow } from '@/lib/format';
import { requireAdmin } from '@/lib/auth';

export const metadata = { title: 'Painel — BANCA Administração' };

export default async function PainelPage() {
  const admin = await requireAdmin();

  const [metrics, pending] = await Promise.all([
    platformMetrics(admin.id),
    applicationsByStatus('pending'),
  ]);

  return (
    <div className="space-y-6">
      <div>
        <h1 className="text-xl font-semibold tracking-tight text-banca-text">
          Visão geral da plataforma
        </h1>
        <p className="mt-0.5 text-sm text-banca-muted">
          Totais financeiros agregados. Nenhum dado bancário ou movimento individual é apresentado nesta área.
        </p>
      </div>

      <section aria-label="Resumo financeiro" className="grid grid-cols-1 gap-4 sm:grid-cols-2">
        <Metric
          label="Total nas carteiras"
          value={meticais(metrics.walletsTotal)}
          hint="Saldo agregado de todas as carteiras de clientes"
        />
        <Metric
          label="Comissões acumuladas"
          value={meticais(metrics.commissionsAccumulated)}
          hint="Comissões liquidadas e reconciliadas na tesouraria"
        />
      </section>

      <Notice title="Tesouraria de Comissões">
        O saldo e os movimentos detalhados são restritos aos dois Super Admins.
        Os funcionários activos consultam apenas os totais agregados acima.
      </Notice>

      <div className="grid grid-cols-2 gap-4 lg:grid-cols-4">
        <Metric label="Candidaturas por rever" value={metrics.pendingApplications}
          tone={metrics.pendingApplications > 0 ? 'warning' : 'neutral'} hint="à espera de decisão" />
        <Metric label="Lojas" value={metrics.sellers} hint={`${metrics.verifiedSellers} verificadas`} />
        <Metric label="Compradores" value={metrics.buyers} />
        <Metric label="Produtos" value={metrics.products} hint={`${metrics.activeProducts} activos`} />
        <Metric label="Encomendas" value={metrics.purchases} hint={`${metrics.paidPurchases} pagas`} />
        <Metric label="Receita paga" value={meticais(metrics.revenue)}
          tone={metrics.revenue > 0 ? 'success' : 'neutral'}
          hint="só encomendas pagas, expedidas ou entregues" />
        <Metric label="Comissão de encomendas" value={meticais(metrics.commission)}
          hint="Valor histórico das encomendas liquidadas" />
      </div>

      <Panel title="Candidaturas à espera" description="Mais antiga primeiro."
        action={pending.length > 0 ? <ButtonLink href="/candidaturas">Ver todas</ButtonLink> : undefined}>
        {pending.length === 0 ? (
          <Empty title="Nenhuma candidatura à espera de decisão.">
            Ainda nenhum vendedor submeteu o KYC. As fotografias de identificação devem ser carregadas para armazenamento privado antes da revisão.
          </Empty>
        ) : (
          <ul className="divide-y divide-banca-border">
            {pending.slice(0, 5).map((app) => (
              <li key={app.id} className="flex items-center gap-4 px-5 py-3">
                <div className="min-w-0 flex-1">
                  <p className="truncate font-medium text-banca-text">{app.storeName}</p>
                  <p className="truncate text-sm text-banca-muted">{app.ownerName} · {app.province}</p>
                </div>
                <p className="text-sm text-banca-hint">{sinceNow(app.submittedAt)}</p>
                <ButtonLink href={`/candidaturas/${app.id}`}>Rever</ButtonLink>
              </li>
            ))}
          </ul>
        )}
      </Panel>
    </div>
  );
}
