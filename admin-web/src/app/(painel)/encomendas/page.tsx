import { Panel } from '@/components/ui';
import { orders } from '@/data/orders';
import { requireAdmin } from '@/lib/auth';
import { OrderTable } from './order-table';

export const metadata = { title: 'Encomendas — BANCA Administração' };

/** Os estados são os do enum da base de dados, não os do PRD. */
const statusLabel: Record<PurchaseStatus, string> = {
  pending_payment: 'Por pagar',
  payment_failed: 'Pagamento falhou',
  paid: 'Paga',
  shipped: 'Expedida',
  delivered: 'Entregue',
  cancelled: 'Cancelada',
};

const statusTone: Record<
  PurchaseStatus,
  'neutral' | 'success' | 'warning' | 'error' | 'info'
> = {
  pending_payment: 'warning',
  payment_failed: 'error',
  paid: 'info',
  shipped: 'info',
  delivered: 'success',
  cancelled: 'neutral',
};

export default async function EncomendasPage() {
  await requireAdmin();
  const rows = await orders();

  return (
    <div className="space-y-6">
      <div>
        <h1 className="text-xl font-semibold tracking-tight text-banca-text">
          Encomendas
        </h1>
        <p className="mt-0.5 text-sm text-banca-muted">
          As 100 mais recentes. A comissão é a que ficou gravada em cada
          encomenda, não é recalculada aqui.
        </p>
      </div>

      <Panel title={`${rows.length} encomenda(s)`} description="Pesquisa e filtros aplicam-se às 100 encomendas mais recentes carregadas.">
        <div className="p-5"><OrderTable rows={rows} /></div>
      </Panel>
    </div>
  );
}
