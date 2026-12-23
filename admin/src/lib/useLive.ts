"use client";

import { useEffect, useRef } from "react";
import { supabase } from "@/lib/supabase";

/** Calls `reload` whenever one of the tables changes, so no refresh is needed. */
export function useLive(tables: string[], reload: () => void) {
  const latest = useRef(reload);
  useEffect(() => {
    latest.current = reload;
  });
  const key = tables.join(",");
  useEffect(() => {
    let timer: ReturnType<typeof setTimeout>;
    const channel = supabase.channel(`live-${key}-${Math.random()}`);
    for (const table of key.split(",")) {
      channel.on("postgres_changes", { event: "*", schema: "public", table }, () => {
        clearTimeout(timer);
        timer = setTimeout(() => latest.current(), 400);
      });
    }
    channel.subscribe();
    const onFocus = () => latest.current();
    window.addEventListener("focus", onFocus);
    return () => {
      clearTimeout(timer);
      window.removeEventListener("focus", onFocus);
      supabase.removeChannel(channel);
    };
  }, [key]);
}
