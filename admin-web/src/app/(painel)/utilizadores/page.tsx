import { Badge, Cell, Empty, Panel, Table } from '@/components/ui';
import { people } from '@/data/people';
import { requireAdmin } from '@/lib/auth';
import { date, phone } from '@/lib/format';

export const metadata = { title: 'Utilizadores — BANCA Administração' };

export default async function UtilizadoresPage() {
  await requireAdmin();
  const rows = await people();

  return (
    <div className="space-y-6">
      <div>
        <h1 className="text-xl font-semibold tracking-tight text-banca-text">
          Utilizadores
        </h1>
        <p className="mt-0.5 text-sm text-banca-muted">
          Os 100 mais recentes, do mais novo para o mais antigo.
        </p>
      </div>

      <Panel title={`${rows.length} utilizador(es)`}>
        {rows.length === 0 ? (
          <Empty title="Nenhum utilizador registado." />
        ) : (
          <Table head={['Nome', 'Telefone', 'Papel', 'Loja', 'Província', 'Registo']}>
            {rows.map((p) => (
              <tr key={p.id} className="hover:bg-banca-bg">
                <Cell>
                  <span className="font-medium">{p.fullName}</span>
                  {p.isAdmin ? (
                    <span className="ml-2">
                      <Badge tone="info">Admin</Badge>
                    </span>
                  ) : null}
                </Cell>
                <Cell muted>{phone(p.phone)}</Cell>
                <Cell muted>{p.role === 'seller' ? 'Vendedor' : 'Comprador'}</Cell>
                <Cell muted>
                  {p.storeName ? (
                    <>
                      {p.storeName}
                      {p.storeVerified ? (
                        <span className="ml-2">
                          <Badge tone="success">Verificada</Badge>
                        </span>
                      ) : (
                        <span className="ml-2">
                          <Badge tone="warning">Por verificar</Badge>
                        </span>
                      )}
                    </>
                  ) : (
                    '—'
                  )}
                </Cell>
                <Cell muted>{p.province}</Cell>
                <Cell muted>{date(p.createdAt)}</Cell>
              </tr>
            ))}
          </Table>
        )}
      </Panel>
    </div>
  );
}
