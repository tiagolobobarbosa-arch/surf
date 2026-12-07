"use client";
import { supabaseBrowser } from "@/lib/supabase/client";
export default function SairBtn() {
  return <button className="o" onClick={async () => { await supabaseBrowser().auth.signOut(); location.href = "/entrar"; }}>Sair</button>;
}
