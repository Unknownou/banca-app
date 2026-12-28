"use client";

import { useEffect, useState } from "react";
import { useRouter } from "next/navigation";
import { getSession } from "@/lib/auth";
import { supabase } from "@/lib/supabase";
import Sidebar from "./Sidebar";
import { useAlerts } from "@/lib/useAlerts";
import { useCounters } from "@/lib/useCounters";
import CompanyCredits from "./CompanyCredits";

export default function AdminLayout({
  children,
}: {
  children: React.ReactNode;
}) {
  const router = useRouter();
  const [loading, setLoading] = useState(true);
  const [adminName, setAdminName] = useState("");
  const alert = useAlerts();
  const counts = useCounters();
  const waiting = Object.values(counts).reduce((sum, n) => sum + n, 0);
  // on a phone the menu is closed until asked for
  const [menu, setMenu] = useState(false);

  useEffect(() => {
    async function check() {
      const session = await getSession();
      if (!session) {
        router.push("/login");
        return;
      }

      const { data: profile } = await supabase
        .from("profile")
        .select("full_name, is_admin, status")
        .eq("id", session.user.id)
        .single();

      // suspended, banned or blocked admins stay out; no status means active
      if (!profile?.is_admin || (profile.status ?? "active") !== "active") {
        router.push("/login");
        return;
      }

      setAdminName(profile.full_name || "Admin");
      setLoading(false);
    }
    check();
  }, [router]);

  if (loading) {
    return (
      <div className="min-h-screen flex items-center justify-center">
        <div className="animate-spin w-8 h-8 border-4 border-[var(--primary)] border-t-transparent rounded-full" />
      </div>
    );
  }

  return (
    <div className="flex min-h-screen">
      <div className={menu ? "fixed inset-y-0 left-0 z-40 flex overflow-y-auto shadow-2xl" : "hidden md:flex"}>
        <Sidebar counts={counts} />
      </div>
      {menu && <button aria-label="Fechar menu" onClick={() => setMenu(false)} className="fixed inset-0 z-30 bg-black/40 md:hidden" />}
      {alert && (
        <div role="status" className="fixed bottom-6 right-6 z-50 max-w-sm rounded-xl bg-[var(--primary)] text-white p-4 shadow-lg">
          <p className="font-semibold text-sm">{alert.title}</p>
          <p className="text-sm">{alert.body}</p>
        </div>
      )}
      <main className="flex-1 min-w-0 overflow-auto">
        <header className="h-16 border-b border-[var(--border)] bg-white flex items-center justify-between px-4 md:px-8">
          <button aria-label="Abrir menu" onClick={() => setMenu(true)} className="md:hidden text-2xl px-2 relative">
            ☰
            {waiting > 0 && <span className="absolute -top-1 -right-1 min-w-5 px-1 rounded-full bg-red-500 text-white text-[11px] font-bold">{waiting}</span>}
          </button>
          <h2 className="hidden md:block text-lg font-semibold text-[var(--foreground)]">
            Painel de Administração
          </h2>
          <div className="flex items-center gap-3">
            <div className="w-8 h-8 bg-[var(--primary)] rounded-full flex items-center justify-center">
              <span className="text-white text-xs font-bold">
                {adminName.charAt(0).toUpperCase()}
              </span>
            </div>
            <span className="text-sm text-[var(--muted)]">{adminName}</span>
          </div>
        </header>
        <div className="p-4 md:p-8">{children}</div>
        <CompanyCredits />
      </main>
    </div>
  );
}
