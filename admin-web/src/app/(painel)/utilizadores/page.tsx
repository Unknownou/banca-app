import { Panel } from '@/components/ui';
import { people } from '@/data/people';
import { requireAdmin } from '@/lib/auth';
import { PeopleTable } from './people-table';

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

      <Panel title={`${rows.length} utilizador(es)`} description="Pesquisa e filtros aplicam-se aos 100 registos mais recentes carregados.">
        <div className="p-5">
          <PeopleTable rows={rows} />
        </div>
      </Panel>
    </div>
  );
}
