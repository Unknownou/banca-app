"use client";

import { useEffect, useState } from "react";
import { supabase } from "@/lib/supabase";

let context: AudioContext | null = null;

// browsers only allow sound after the person has clicked the page once
function prime() {
  context ??= new AudioContext();
  context.resume();
}

function beep() {
  if (!context) return;
  let at = context.currentTime;
  for (const note of [880, 1175]) {
    const oscillator = context.createOscillator();
    const gain = context.createGain();
    oscillator.frequency.value = note;
    gain.gain.value = 0.15;
    oscillator.connect(gain).connect(context.destination);
    oscillator.start(at);
    oscillator.stop(at + 0.15);
    at += 0.18;
  }
}

/** Rings and shows each new notification of the signed-in administrator. */
export function useAlerts() {
  const [alert, setAlert] = useState<{ title: string; body: string } | null>(null);

  useEffect(() => {
    window.addEventListener("pointerdown", prime);
    let channel: ReturnType<typeof supabase.channel> | null = null;
    let timer: ReturnType<typeof setTimeout>;
    let closed = false;
    supabase.auth.getSession().then(({ data: { session } }) => {
      if (!session || closed) return;
      channel = supabase
        .channel(`alerts-${Math.random()}`)
        .on("postgres_changes", { event: "INSERT", schema: "public", table: "notifications", filter: `user_id=eq.${session.user.id}` }, (change) => {
          setAlert(change.new as { title: string; body: string });
          beep();
          clearTimeout(timer);
          timer = setTimeout(() => setAlert(null), 8000);
        })
        .subscribe();
    });
    return () => {
      closed = true;
      clearTimeout(timer);
      window.removeEventListener("pointerdown", prime);
      if (channel) supabase.removeChannel(channel);
    };
  }, []);

  return alert;
}
