"use client";

import { useEffect, useState } from "react";
import { useRouter } from "next/navigation";
import { getSession } from "@/lib/auth";
import { supabase } from "@/lib/supabase";
import Sidebar from "./Sidebar";
import { useAlerts } from "@/lib/useAlerts";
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

  useEffect(() => {
    async function check() {
      const session = await getSession();
      if (!session) {
        router.push("/login");
        return;
      }

      const { data: profile } = await supabase
        .from("profile")
        .select("full_name, is_admin")
        .eq("id", session.user.id)
        .single();

      if (!profile?.is_admin) {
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
      <Sidebar />
      {alert && (
        <div role="status" className="fixed bottom-6 right-6 z-50 max-w-sm rounded-xl bg-[var(--primary)] text-white p-4 shadow-lg">
          <p className="font-semibold text-sm">{alert.title}</p>
          <p className="text-sm">{alert.body}</p>
        </div>
      )}
      <main className="flex-1 overflow-auto">
        <header className="h-16 border-b border-[var(--border)] bg-white flex items-center justify-between px-8">
          <h2 className="text-lg font-semibold text-[var(--foreground)]">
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
        <div className="p-8">{children}</div>
        <CompanyCredits />
      </main>
    </div>
  );
}
