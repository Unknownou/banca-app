"use client";

import { supabase } from "./supabase";

export async function signIn(phone: string, password: string) {
  const localPhone = phone.replace(/^\+258/, "");
  const fakeEmail = `banca.${localPhone}@banca.app`;

  const { data, error } = await supabase.auth.signInWithPassword({
    email: fakeEmail,
    password,
  });

  if (error) throw error;

  const { data: profile } = await supabase
    .from("profile")
    .select("is_admin")
    .eq("id", data.user.id)
    .single();

  if (!profile?.is_admin) {
    await supabase.auth.signOut();
    throw new Error("Acesso restrito a administradores");
  }

  return data;
}

export async function signOut() {
  await supabase.auth.signOut();
}

export async function getSession() {
  const {
    data: { session },
  } = await supabase.auth.getSession();
  return session;
}
