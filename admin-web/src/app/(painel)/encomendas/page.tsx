import { Badge, Cell, Empty, Panel, Table } from '@/components/ui';
import { orders } from '@/data/orders';
import { requireAdmin } from '@/lib/auth';
import { date, meticais, phone } from '@/lib/format';
import type { PurchaseStatus } from '@/lib/types';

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

      <Panel title={`${rows.length} encomenda(s)`}>
        {rows.length === 0 ? (
          <Empty title="Nenhuma encomenda registada.">
            Ainda não houve compras na plataforma.
          </Empty>
        ) : (
          <Table
            head={['Comprador', 'Contacto', 'Loja', 'Total', 'Comissão', 'Líquido', 'Estado', 'Data']}
          >
            {rows.map((o) => (
              <tr key={o.id} className="hover:bg-banca-bg">
                <Cell>
                  <span className="font-medium">{o.buyerName}</span>
                </Cell>
                <Cell muted>{phone(o.buyerPhone)}</Cell>
                <Cell muted>{o.storeName ?? '—'}</Cell>
                <Cell>{meticais(o.total)}</Cell>
                <Cell muted>{meticais(o.commission)}</Cell>
                <Cell muted>{meticais(o.sellerNet)}</Cell>
                <Cell>
                  <Badge tone={statusTone[o.status]}>
                    {statusLabel[o.status]}
                  </Badge>
                  {o.refundStatus ? (
                    <span className="ml-2">
                      <Badge tone="warning">Reembolso {o.refundStatus}</Badge>
                    </span>
                  ) : null}
                </Cell>
                <Cell muted>{date(o.createdAt)}</Cell>
              </tr>
            ))}
          </Table>
        )}
      </Panel>
    </div>
  );
}
