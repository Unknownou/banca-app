"use client";

import AdminLayout from "@/components/AdminLayout";
import { ShoppingCart } from "lucide-react";

export default function OrdersPage() {
  return (
    <AdminLayout>
      <div className="space-y-6">
        <div>
          <h1 className="text-2xl font-bold">Encomendas</h1>
          <p className="text-[var(--muted)] mt-1">
            Acompanhamento de encomendas
          </p>
        </div>

        <div className="bg-white rounded-xl border border-[var(--border)] shadow-sm p-16 text-center">
          <ShoppingCart className="mx-auto text-[var(--muted)]" size={48} />
          <h3 className="mt-4 font-semibold text-lg">Em Desenvolvimento</h3>
          <p className="text-[var(--muted)] mt-2 max-w-md mx-auto text-sm">
            O painel de encomendas será activado quando as primeiras compras
            forem realizadas na plataforma.
          </p>
        </div>
      </div>
    </AdminLayout>
  );
}
