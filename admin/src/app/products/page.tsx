"use client";

import AdminLayout from "@/components/AdminLayout";
import { Package } from "lucide-react";

export default function ProductsPage() {
  return (
    <AdminLayout>
      <div className="space-y-6">
        <div>
          <h1 className="text-2xl font-bold">Produtos</h1>
          <p className="text-[var(--muted)] mt-1">
            Moderação e gestão de produtos
          </p>
        </div>

        <div className="bg-white rounded-xl border border-[var(--border)] shadow-sm p-16 text-center">
          <Package className="mx-auto text-[var(--muted)]" size={48} />
          <h3 className="mt-4 font-semibold text-lg">Em Desenvolvimento</h3>
          <p className="text-[var(--muted)] mt-2 max-w-md mx-auto text-sm">
            A gestão de produtos será activada quando os vendedores começarem a
            publicar produtos na plataforma.
          </p>
        </div>
      </div>
    </AdminLayout>
  );
}
