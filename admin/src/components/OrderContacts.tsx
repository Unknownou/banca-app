"use client";

import { useCallback, useEffect, useState } from "react";
import { Phone, Send } from "lucide-react";
import { supabase } from "@/lib/supabase";
import { useLive } from "@/lib/useLive";

type Info = {
  people: { role: string; name: string | null; phone: string | null }[];
  money: { type: string; mt: number; status: string; who: string }[] | null;
};
type Message = { id: string; sender_role: string; body: string; created_at: string };

const roles: Record<string, string> = { buyer: "Cliente", seller: "Loja", courier: "Estafeta", admin: "Equipa BANCA" };
const moneyTypes: Record<string, string> = { purchase: "Pagamento do cliente", sale: "Venda creditada", delivery: "Entrega creditada", refund: "Reembolso" };

/** Calls, chat and money of one order, so staff can find out what is going on. */
export default function OrderContacts({ orderId }: { orderId: string }) {
  const [info, setInfo] = useState<Info | null>(null);
  const [messages, setMessages] = useState<Message[]>([]);
  const [text, setText] = useState("");
  const [error, setError] = useState("");

  const load = useCallback(async () => {
    const [contacts, chat] = await Promise.all([
      supabase.rpc("order_contacts", { p_ref: orderId }),
      supabase.from("order_message").select("id,sender_role,body,created_at").eq("purchase_id", orderId).order("created_at"),
    ]);
    setError(contacts.error?.message ?? chat.error?.message ?? "");
    setInfo((contacts.data as Info) ?? null);
    setMessages((chat.data as Message[]) ?? []);
  }, [orderId]);

  useEffect(() => { load(); }, [load]);
  useLive(["order_message", "wallet_transactions"], () => { load(); });

  async function send(e: React.FormEvent) {
    e.preventDefault();
    if (!text.trim()) return;
    const { error } = await supabase.rpc("send_order_message", { p_ref: orderId, p_body: text });
    if (error) return setError(error.message);
    setText("");
    load();
  }

  return (
    <div className="space-y-3 border-t border-[var(--border)] pt-3 text-sm">
      {error && <p className="text-red-600">{error}</p>}
      <div className="flex flex-wrap gap-2">
        {info?.people.filter((p) => p.phone).map((p) => (
          <a key={p.role} href={`tel:+258${p.phone!.replace(/\D/g, "").replace(/^258/, "")}`} className="flex items-center gap-1.5 px-3 py-1.5 rounded-lg border border-[var(--border)] hover:bg-gray-50">
            <Phone size={14} /> {roles[p.role]}: {p.name || "—"} · {p.phone}
          </a>
        ))}
      </div>
      {info?.money && (
        <div>
          <p className="font-semibold">Dinheiro desta encomenda</p>
          {info.money.length === 0 && <p className="text-[var(--muted)]">Sem movimentos nas carteiras.</p>}
          {info.money.map((m, i) => (
            <p key={i} className="flex justify-between gap-3">
              <span>{moneyTypes[m.type] ?? m.type} · {m.who}</span>
              <span className="font-medium whitespace-nowrap">{Number(m.mt).toFixed(2)} MT · {m.status === "completed" ? "confirmado" : m.status}</span>
            </p>
          ))}
        </div>
      )}
      <div>
        <p className="font-semibold">Conversa da encomenda</p>
        <div className="max-h-40 overflow-y-auto space-y-1 my-2">
          {messages.length === 0 && <p className="text-[var(--muted)]">Ainda sem mensagens.</p>}
          {messages.map((m) => (
            <p key={m.id}><span className="font-medium text-[var(--primary)]">{roles[m.sender_role] ?? m.sender_role}:</span> {m.body}</p>
          ))}
        </div>
        <form onSubmit={send} className="flex gap-2">
          <input value={text} onChange={(e) => setText(e.target.value)} maxLength={1000} placeholder="Escrever à loja, cliente e estafeta..." className="flex-1 px-3 py-2 border border-[var(--border)] rounded-lg" />
          <button type="submit" aria-label="Enviar" className="px-3 rounded-lg bg-[var(--primary)] text-white"><Send size={16} /></button>
        </form>
      </div>
    </div>
  );
}
