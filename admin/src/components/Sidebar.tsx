"use client";

import Link from "next/link";
import { usePathname } from "next/navigation";
import {
  LayoutDashboard,
  Users,
  Store,
  Package,
  ShoppingCart,
  Wallet, Landmark, Truck,
 
  Star,
  Megaphone,
  BadgeDollarSign,
  Ticket,
  ShieldAlert,
  Headphones,
  UserCog,
  ClipboardList,
  LogOut,
} from "lucide-react";
import BancaLogo from "@/components/BancaLogo";
import { signOut } from "@/lib/auth";
import { useRouter } from "next/navigation";

const navSections = [
  {
    label: "Principal",
    items: [
      { href: "/dashboard", label: "Dashboard", icon: LayoutDashboard },
      { href: "/users", label: "Utilizadores", icon: Users },
      { href: "/sellers", label: "Vendedores & KYC", icon: Store },
    ],
  },
  {
    label: "Negócio",
    items: [
      { href: "/products", label: "Produtos", icon: Package },
      { href: "/orders", label: "Encomendas", icon: ShoppingCart },
      { href: "/finances", label: "Finanças", icon: Wallet },
      { href: "/treasury", label: "Tesouraria", icon: Landmark },
      { href: "/logistics", label: "Logística", icon: Truck },
    ],
  },
  {
    label: "Moderação",
    items: [
            { href: "/reviews", label: "Avaliações", icon: Star },
      { href: "/support", label: "Suporte e Reclamações", icon: Headphones },
    ],
  },
  {
    label: "Gestão",
    items: [
      { href: "/marketing", label: "Marketing", icon: Megaphone },
      { href: "/ads", label: "Publicidade", icon: BadgeDollarSign },
      { href: "/coupons", label: "Cupões", icon: Ticket },
      { href: "/security", label: "Segurança", icon: ShieldAlert },
      { href: "/admins", label: "Administradores", icon: UserCog },
      { href: "/audit", label: "Auditoria", icon: ClipboardList },
    ],
  },
];

export default function Sidebar({ counts = {} }: { counts?: Record<string, number> }) {
  const pathname = usePathname();
  const router = useRouter();

  async function handleLogout() {
    await signOut();
    router.push("/login");
  }

  return (
    <aside className="w-64 bg-[var(--sidebar)] min-h-screen flex flex-col text-white shrink-0">
      <div className="p-6 border-b border-white/10">
        <div className="flex items-center gap-3">
          <BancaLogo size={40} animate />
          <div>
            <h1 className="font-bold text-lg">BANCA</h1>
            <p className="text-xs text-white/50">Administração</p>
          </div>
        </div>
      </div>

      <nav className="flex-1 p-4 space-y-4 overflow-y-auto">
        {navSections.map((section) => (
          <div key={section.label}>
            <p className="text-[10px] uppercase tracking-wider text-white/30 font-semibold px-4 mb-1">
              {section.label}
            </p>
            <div className="space-y-0.5">
              {section.items.map((item) => {
                const Icon = item.icon;
                const active = pathname.startsWith(item.href);
                return (
                  <Link
                    key={item.href}
                    href={item.href}
                    className={`flex items-center gap-3 px-4 py-2.5 rounded-lg transition text-sm font-medium ${
                      active
                        ? "bg-white/15 text-[var(--yellow)]"
                        : "text-white/70 hover:bg-white/5 hover:text-white"
                    }`}
                  >
                    <Icon size={16} />
                    {item.label}
                    {counts[item.href] > 0 && (
                      <span aria-label={`${counts[item.href]} por tratar`} className="ml-auto min-w-5 px-1.5 py-0.5 rounded-full bg-red-500 text-white text-[11px] font-bold text-center">
                        {counts[item.href]}
                      </span>
                    )}
                  </Link>
                );
              })}
            </div>
          </div>
        ))}
      </nav>

      <div className="p-4 border-t border-white/10">
        <button
          onClick={handleLogout}
          className="flex items-center gap-3 px-4 py-3 rounded-lg text-white/50 hover:text-white hover:bg-white/5 transition text-sm w-full"
        >
          <LogOut size={18} />
          Sair
        </button>
      </div>
    </aside>
  );
}
