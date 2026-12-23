import { Badge, Cell, Empty, Notice, Panel, Table } from '@/components/ui';
import { products } from '@/data/catalogue';
import { requireAdmin } from '@/lib/auth';
import { date, meticais } from '@/lib/format';

export const metadata = { title: 'Produtos — BANCA Administração' };

export default async function ProdutosPage() {
  await requireAdmin();
  const rows = await products();

  return (
    <div className="space-y-6">
      <div>
        <h1 className="text-xl font-semibold tracking-tight text-banca-text">
          Produtos
        </h1>
        <p className="mt-0.5 text-sm text-banca-muted">
          Os 100 mais recentes, incluindo os desactivados.
        </p>
      </div>

      <Notice title="Moderar ainda não está disponível">
        Activar e desactivar um produto é uma escrita, e toda a escrita deste
        portal tem de deixar registo de auditoria. Falta a migração{' '}
        <code>002</code>, que cria a tabela do registo.
      </Notice>

      <Panel title={`${rows.length} produto(s)`}>
        {rows.length === 0 ? (
          <Empty title="Nenhum produto publicado.">
            Nenhuma loja publicou produtos até agora.
          </Empty>
        ) : (
          <Table head={['Produto', 'Loja', 'Categoria', 'Preço', 'Stock', 'Fotos', 'Estado', 'Criado']}>
            {rows.map((p) => (
              <tr key={p.id} className="hover:bg-banca-bg">
                <Cell>
                  <span className="font-medium">{p.name}</span>
                </Cell>
                <Cell muted>{p.storeName ?? '—'}</Cell>
                <Cell muted>{p.category}</Cell>
                <Cell>{meticais(p.price)}</Cell>
                <Cell muted>{p.stock}</Cell>
                <Cell muted>{p.photoCount}</Cell>
                <Cell>
                  {p.active ? (
                    <Badge tone="success">Activo</Badge>
                  ) : (
                    <Badge>Inactivo</Badge>
                  )}
                </Cell>
                <Cell muted>{date(p.createdAt)}</Cell>
              </tr>
            ))}
          </Table>
        )}
      </Panel>
    </div>
  );
}
