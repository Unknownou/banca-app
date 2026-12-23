"use client";

import AdminLayout from "@/components/AdminLayout";
import { Wallet } from "lucide-react";

export default function FinancesPage() {
  return (
    <AdminLayout>
      <div className="space-y-6">
        <div>
          <h1 className="text-2xl font-bold">Finanças</h1>
          <p className="text-[var(--muted)] mt-1">
            Comissões, pagamentos e movimentações financeiras
          </p>
        </div>

        <div className="bg-white rounded-xl border border-[var(--border)] shadow-sm p-16 text-center">
          <Wallet className="mx-auto text-[var(--muted)]" size={48} />
          <h3 className="mt-4 font-semibold text-lg">Em Desenvolvimento</h3>
          <p className="text-[var(--muted)] mt-2 max-w-md mx-auto text-sm">
            O painel financeiro será activado com a integração Paysuite para
            depósitos e levantamentos. Comissão: 15% (12% BANCA + 3% Paysuite).
          </p>
        </div>
      </div>
    </AdminLayout>
  );
}
