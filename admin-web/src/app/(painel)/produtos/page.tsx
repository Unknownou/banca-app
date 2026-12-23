import { Notice, Panel } from '@/components/ui';
import { products } from '@/data/catalogue';
import { requireAdmin } from '@/lib/auth';
import { ProductTable } from './product-table';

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

      <Panel title={`${rows.length} produto(s)`} description="Pesquisa e filtros aplicam-se aos 100 registos mais recentes carregados.">
        <div className="p-5"><ProductTable rows={rows} /></div>
      </Panel>
    </div>
  );
}
