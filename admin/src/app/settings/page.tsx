"use client";

import { useEffect, useState } from "react";
import type { FormEvent } from "react";
import AdminLayout from "@/components/AdminLayout";
import { supabase } from "@/lib/supabase";
import { CheckCircle2, CircleDollarSign, Loader2, Phone, Save, ShieldCheck } from "lucide-react";

type Operator = "mpesa" | "emola" | "mkesh";

type PlatformSettings = {
  commission_recipient_phone: string | null;
  commission_recipient_operator: Operator | null;
  updated_at?: string;
};

const operators: Array<{ value: Operator; label: string }> = [
  { value: "mpesa", label: "M-Pesa" },
  { value: "emola", label: "e-Mola" },
  { value: "mkesh", label: "mKesh" },
];

export default function PlatformSettingsPage() {
  const [phone, setPhone] = useState("");
  const [operator, setOperator] = useState<Operator>("mpesa");
  const [loading, setLoading] = useState(true);
  const [saving, setSaving] = useState(false);
  const [error, setError] = useState("");
  const [success, setSuccess] = useState("");
  const [lastUpdated, setLastUpdated] = useState<string | null>(null);

  useEffect(() => {
    let active = true;

    async function loadSettings() {
      setLoading(true);
      setError("");
      const { data, error: queryError } = await supabase
        .from("platform_settings")
        .select("commission_recipient_phone, commission_recipient_operator, updated_at")
        .eq("id", 1)
        .maybeSingle();

      if (!active) return;
      if (queryError) {
        setError(queryError.message);
      } else if (data) {
        const settings = data as PlatformSettings;
        setPhone(settings.commission_recipient_phone || "");
        setOperator(settings.commission_recipient_operator || "mpesa");
        setLastUpdated(settings.updated_at || null);
      }
      setLoading(false);
    }

    loadSettings();
    return () => { active = false; };
  }, []);

  async function handleSave(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    setError("");
    setSuccess("");

    const digits = phone.replace(/\s+/g, "").replace(/^\+258/, "");
    if (!/^[89][0-9]{8}$/.test(digits)) {
      setError("Introduza um número moçambicano válido com 9 dígitos (ex.: 84 123 4567).");
      return;
    }

    setSaving(true);
    try {
      const { data: { user }, error: authError } = await supabase.auth.getUser();
      if (authError || !user) throw new Error("Sessão de administrador inválida. Volte a iniciar sessão.");

      const normalizedPhone = `+258${digits}`;
      const { error: saveError } = await supabase
        .from("platform_settings")
        .upsert({
          id: 1,
          commission_recipient_phone: normalizedPhone,
          commission_recipient_operator: operator,
          updated_by: user.id,
        }, { onConflict: "id" });

      if (saveError) throw saveError;
      setPhone(normalizedPhone);
      setLastUpdated(new Date().toISOString());
      setSuccess("Número de recebimento das comissões actualizado com sucesso.");
    } catch (saveError) {
      setError(saveError instanceof Error ? saveError.message : "Não foi possível guardar a configuração.");
    } finally {
      setSaving(false);
    }
  }

  return (
    <AdminLayout>
      <div className="max-w-3xl space-y-6">
        <div>
          <div className="flex items-center gap-2 text-sm text-[var(--primary)] font-medium mb-2">
            <CircleDollarSign size={18} /> Configuração financeira
          </div>
          <h1 className="text-2xl font-bold">Destino das comissões</h1>
          <p className="text-[var(--muted)] mt-1">
            Defina o número móvel que a BANCA deverá utilizar como destino das comissões da plataforma.
          </p>
        </div>

        <section className="bg-white rounded-xl border border-[var(--border)] shadow-sm p-6">
          <div className="flex items-start gap-3 mb-6">
            <div className="w-11 h-11 rounded-xl bg-blue-50 text-[var(--primary)] flex items-center justify-center shrink-0">
              <Phone size={21} />
            </div>
            <div>
              <h2 className="font-semibold">Número de recebimento</h2>
              <p className="text-sm text-[var(--muted)] mt-1">
                Este contacto pertence à plataforma, não a um vendedor individual.
              </p>
            </div>
          </div>

          {loading ? (
            <div className="py-10 flex justify-center"><Loader2 className="animate-spin text-[var(--primary)]" /></div>
          ) : (
            <form onSubmit={handleSave} className="space-y-5">
              <div>
                <label htmlFor="operator" className="block text-sm font-medium mb-2">Operadora</label>
                <select
                  id="operator"
                  value={operator}
                  onChange={(event) => setOperator(event.target.value as Operator)}
                  className="w-full rounded-lg border border-[var(--border)] bg-white px-3 py-3 text-sm outline-none focus:ring-2 focus:ring-blue-200"
                >
                  {operators.map((item) => <option key={item.value} value={item.value}>{item.label}</option>)}
                </select>
              </div>

              <div>
                <label htmlFor="phone" className="block text-sm font-medium mb-2">Número móvel</label>
                <div className="flex">
                  <span className="inline-flex items-center px-3 rounded-l-lg border border-r-0 border-[var(--border)] bg-gray-50 text-sm text-[var(--muted)]">+258</span>
                  <input
                    id="phone"
                    inputMode="numeric"
                    autoComplete="tel-national"
                    placeholder="84 123 4567"
                    value={phone.replace(/^\+258/, "")}
                    onChange={(event) => setPhone(event.target.value.replace(/[^0-9\s]/g, ""))}
                    className="min-w-0 flex-1 rounded-r-lg border border-[var(--border)] px-3 py-3 text-sm outline-none focus:ring-2 focus:ring-blue-200"
                    maxLength={11}
                    required
                  />
                </div>
                <p className="text-xs text-[var(--muted)] mt-2">Formato moçambicano: 9 dígitos, começando por 8 ou 9.</p>
              </div>

              {error && <div role="alert" className="rounded-lg border border-red-200 bg-red-50 text-red-700 p-3 text-sm">{error}</div>}
              {success && <div role="status" className="rounded-lg border border-green-200 bg-green-50 text-green-700 p-3 text-sm flex items-center gap-2"><CheckCircle2 size={17} />{success}</div>}

              {lastUpdated && <p className="text-xs text-[var(--muted)]">Última actualização: {new Date(lastUpdated).toLocaleString("pt-MZ")}</p>}

              <div className="flex justify-end">
                <button
                  type="submit"
                  disabled={saving}
                  className="inline-flex items-center gap-2 rounded-lg bg-[var(--primary)] px-5 py-3 text-sm font-semibold text-white hover:opacity-90 disabled:opacity-60"
                >
                  {saving ? <Loader2 size={17} className="animate-spin" /> : <Save size={17} />}
                  {saving ? "A guardar..." : "Guardar configuração"}
                </button>
              </div>
            </form>
          )}
        </section>

        <div className="rounded-xl border border-amber-200 bg-amber-50 p-4 flex gap-3 text-sm text-amber-900">
          <ShieldCheck size={19} className="shrink-0 mt-0.5" />
          <p><strong>Nota operacional:</strong> esta configuração guarda o destino preferencial na base de dados. A transferência automática das comissões só ficará activa quando o serviço de pagamentos no backend consultar este registo e executar a transferência com validação do fornecedor. Não introduza aqui PINs, palavras-passe ou códigos OTP.</p>
        </div>
      </div>
    </AdminLayout>
  );
}
