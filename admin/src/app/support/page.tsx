"use client";

import { useEffect, useState } from "react";
import AdminLayout from "@/components/AdminLayout";
import { supabase } from "@/lib/supabase";
import { useLive } from "@/lib/useLive";
import { Headphones, MessageCircle, Clock, CheckCircle, Send } from "lucide-react";

type Ticket = {
  id: string;
  user_id: string;
  subject: string;
  description: string;
  category: string;
  status: string;
  priority: string;
  created_at: string;
};

type Message = {
  id: string;
  ticket_id: string;
  sender_id: string;
  message: string;
  is_admin: boolean;
  created_at: string;
  attachment_path: string | null;
};

// private images open through a short-lived link
function Attachment({ path }: { path: string }) {
  const [url, setUrl] = useState("");
  useEffect(() => {
    supabase.storage.from("support-attachments").createSignedUrl(path, 3600).then(({ data }) => setUrl(data?.signedUrl ?? ""));
  }, [path]);
  if (!url) return <p className="text-xs opacity-70">A carregar imagem…</p>;
  return <a href={url} target="_blank" rel="noreferrer"><img src={url} alt="Anexo" className="mt-2 max-h-64 rounded-lg" /></a>;
}

const statusMap: Record<string, { label: string; cls: string }> = {
  open: { label: "Aberto", cls: "bg-amber-100 text-amber-700" },
  in_progress: { label: "Em progresso", cls: "bg-blue-100 text-blue-700" },
  waiting_user: { label: "Aguarda resposta", cls: "bg-purple-100 text-purple-700" },
  resolved: { label: "Resolvido", cls: "bg-green-100 text-green-700" },
  closed: { label: "Fechado", cls: "bg-gray-100 text-gray-700" },
};

const categoryLabels: Record<string, string> = { general: "Geral", payment: "Pagamento", order: "Encomenda", account: "Conta", technical: "Técnico", other: "Outro" };

export default function SupportPage() {
  const [tickets, setTickets] = useState<Ticket[]>([]);
  const [filter, setFilter] = useState("all");
  const [loading, setLoading] = useState(true);
  const [selected, setSelected] = useState<Ticket | null>(null);
  const [messages, setMessages] = useState<Message[]>([]);
  const [reply, setReply] = useState("");
  const [sending, setSending] = useState(false);
  const [people, setPeople] = useState<Record<string, string>>({});

  // who is writing: name, number and whether they buy, sell or deliver
  async function loadPeople(ids: string[]) {
    if (ids.length === 0) return;
    const [{ data: profiles }, { data: couriers }] = await Promise.all([
      supabase.from("profile").select("id, full_name, phone, role, public_id").in("id", ids),
      supabase.from("courier").select("profile_id").in("profile_id", ids),
    ]);
    const delivering = new Set((couriers ?? []).map((c) => c.profile_id));
    setPeople(Object.fromEntries((profiles ?? []).map((p) => [
      p.id,
      `${p.full_name} · ${p.phone} · ${p.public_id} · ${p.role === "seller" ? "Vendedor" : delivering.has(p.id) ? "Estafeta" : "Cliente"}`,
    ])));
  }

  useLive(["support_tickets", "ticket_messages"], () => { fetchTickets(); });
  useEffect(() => { fetchTickets(); }, [filter]);

  async function fetchTickets() {
    setLoading(true);
    let q = supabase.from("support_tickets").select("*").order("created_at", { ascending: false });
    if (filter !== "all") q = q.eq("status", filter);
    const { data } = await q;
    setTickets(data || []);
    loadPeople([...new Set((data || []).map((t) => t.user_id as string))]);
    setLoading(false);
  }

  async function openTicket(t: Ticket) {
    setSelected(t);
    const { data } = await supabase.from("ticket_messages").select("*").eq("ticket_id", t.id).order("created_at", { ascending: true });
    setMessages(data || []);
  }

  async function sendReply() {
    if (!reply.trim() || !selected) return;
    setSending(true);
    const { data: { session } } = await supabase.auth.getSession();
    const { error } = await supabase.from("ticket_messages").insert({ ticket_id: selected.id, sender_id: session?.user.id, message: reply, is_admin: true });
    // Keep the typed reply when it could not be sent.
    if (error) { setSending(false); alert(`Não foi possível enviar: ${error.message}`); return; }
    const { data: changed, error: statusError } = await supabase.from("support_tickets").update({ status: "waiting_user" }).eq("id", selected.id).select("id");
    if (statusError || !changed?.length) alert(`Resposta enviada, mas o estado do ticket não mudou: ${statusError?.message || "sem permissão"}`);
    setReply("");
    const { data } = await supabase.from("ticket_messages").select("*").eq("ticket_id", selected.id).order("created_at", { ascending: true });
    setMessages(data || []);
    setSending(false);
    fetchTickets();
  }

  async function updateStatus(id: string, status: string) {
    const { data: { session } } = await supabase.auth.getSession();
    const { data: changed, error } = await supabase.from("support_tickets").update({ status, ...(status === "resolved" ? { resolved_at: new Date().toISOString() } : {}) }).eq("id", id).select("id");
    // RLS can block an update without an error, so check that a row changed.
    if (error || !changed?.length) { alert(`Não foi possível actualizar o ticket: ${error?.message || "sem permissão"}`); return; }
    await supabase.from("admin_audit_log").insert({ admin_id: session?.user.id, action: `ticket_${status}`, target_type: "support_ticket", target_id: id, details: { status } });
    if (selected?.id === id) setSelected({ ...selected, status });
    fetchTickets();
  }

  const fmtDate = (d: string) => new Date(d).toLocaleDateString("pt-MZ", { day: "2-digit", month: "short", hour: "2-digit", minute: "2-digit" });

  return (
    <AdminLayout>
      <div className="space-y-6">
        <div>
          <h1 className="text-2xl font-bold">Suporte e Reclamações</h1>
          <p className="text-[var(--muted)] mt-1">Reclamações e pedidos de clientes, vendedores e estafetas</p>
        </div>
        <div className="flex gap-2 flex-wrap">
          {[{ v: "all", l: "Todos" }, { v: "open", l: "Abertos" }, { v: "in_progress", l: "Em progresso" }, { v: "waiting_user", l: "Aguarda resposta" }, { v: "resolved", l: "Resolvidos" }].map((f) => (
            <button key={f.v} onClick={() => setFilter(f.v)} className={`px-3 py-1.5 rounded-lg text-xs font-medium transition ${filter === f.v ? "bg-[var(--primary)] text-white" : "bg-white border border-[var(--border)] text-[var(--muted)] hover:bg-gray-50"}`}>{f.l}</button>
          ))}
        </div>

        <div className="grid grid-cols-1 lg:grid-cols-3 gap-6">
          <div className={`${selected ? "lg:col-span-1" : "lg:col-span-3"} bg-white rounded-xl border border-[var(--border)] shadow-sm overflow-hidden`}>
            {loading ? (
              <div className="flex justify-center py-16"><div className="animate-spin w-8 h-8 border-4 border-[var(--primary)] border-t-transparent rounded-full" /></div>
            ) : tickets.length === 0 ? (
              <div className="p-16 text-center"><Headphones className="mx-auto text-[var(--muted)]" size={48} /><p className="mt-4 text-[var(--muted)]">Nenhum ticket encontrado.</p></div>
            ) : (
              <div className="divide-y divide-[var(--border)]">
                {tickets.map((t) => {
                  const st = statusMap[t.status] || statusMap.open;
                  return (
                    <button key={t.id} onClick={() => openTicket(t)} className={`w-full text-left p-4 hover:bg-gray-50 transition ${selected?.id === t.id ? "bg-blue-50" : ""}`}>
                      <div className="flex items-start justify-between">
                        <div className="flex-1 min-w-0">
                          <p className="font-medium text-sm truncate">{t.subject}</p>
                          <p className="text-xs truncate">{people[t.user_id]}</p>
                          <p className="text-xs text-[var(--muted)] mt-0.5">{categoryLabels[t.category]} · {fmtDate(t.created_at)}</p>
                        </div>
                        <span className={`text-[10px] font-semibold px-2 py-0.5 rounded-full shrink-0 ml-2 ${st.cls}`}>{st.label}</span>
                      </div>
                    </button>
                  );
                })}
              </div>
            )}
          </div>

          {selected && (
            <div className="lg:col-span-2 bg-white rounded-xl border border-[var(--border)] shadow-sm flex flex-col h-[600px]">
              <div className="p-4 border-b border-[var(--border)]">
                <div className="flex justify-between items-start">
                  <div>
                    <h3 className="font-semibold">{selected.subject}</h3>
                    <p className="text-sm">{people[selected.user_id]}</p>
                    <p className="text-xs text-[var(--muted)]">{categoryLabels[selected.category]} · {fmtDate(selected.created_at)}</p>
                  </div>
                  <div className="flex gap-1">
                    {selected.status !== "resolved" && selected.status !== "closed" && (
                      <>
                        <button onClick={() => updateStatus(selected.id, "in_progress")} className="px-2.5 py-1 text-xs bg-blue-50 text-blue-600 rounded-lg hover:bg-blue-100">Em progresso</button>
                        <button onClick={() => updateStatus(selected.id, "resolved")} className="px-2.5 py-1 text-xs bg-green-50 text-green-600 rounded-lg hover:bg-green-100">Resolver</button>
                      </>
                    )}
                  </div>
                </div>
                <div className="mt-2 p-3 bg-gray-50 rounded-lg text-sm">{selected.description}</div>
              </div>
              <div className="flex-1 overflow-y-auto p-4 space-y-3">
                {messages.map((m) => (
                  <div key={m.id} className={`flex ${m.is_admin ? "justify-end" : "justify-start"}`}>
                    <div className={`max-w-[80%] px-4 py-2.5 rounded-2xl text-sm ${m.is_admin ? "bg-[var(--primary)] text-white" : "bg-gray-100"}`}>
                      <p>{m.message}</p>
                      {m.attachment_path && <Attachment path={m.attachment_path} />}
                      <p className={`text-[10px] mt-1 ${m.is_admin ? "text-white/60" : "text-[var(--muted)]"}`}>{fmtDate(m.created_at)}</p>
                    </div>
                  </div>
                ))}
              </div>
              <div className="p-4 border-t border-[var(--border)]">
                  <div className="flex gap-2">
                    <input type="text" value={reply} onChange={(e) => setReply(e.target.value)} onKeyDown={(e) => e.key === "Enter" && sendReply()} placeholder="Escrever resposta..." className="flex-1 px-4 py-2.5 border border-[var(--border)] rounded-lg text-sm focus:outline-none focus:ring-2 focus:ring-[var(--primary)]" />
                    <button onClick={sendReply} disabled={sending || !reply.trim()} className="px-4 py-2.5 bg-[var(--primary)] text-white rounded-lg hover:opacity-90 transition disabled:opacity-50"><Send size={16} /></button>
                  </div>
                </div>
            </div>
          )}
        </div>
      </div>
    </AdminLayout>
  );
}
