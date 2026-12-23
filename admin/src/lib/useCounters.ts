"use client";

import { useCallback, useEffect, useState } from "react";
import { supabase } from "@/lib/supabase";
import { useLive } from "@/lib/useLive";

/** What is waiting for an administrator, per menu entry. */
export function useCounters() {
  const [counts, setCounts] = useState<Record<string, number>>({});
  const load = useCallback(() => {
    supabase.rpc("admin_counters").then(({ data }) => setCounts((data as Record<string, number>) ?? {}));
  }, []);
  useLive(["notifications", "support_tickets", "ticket_messages", "ad_requests", "ad_campaigns", "product", "seller_kyc"], load);
  useEffect(() => {
    load();
    // covers tables that do not stream changes
    const timer = setInterval(load, 30000);
    return () => clearInterval(timer);
  }, [load]);
  return counts;
}
