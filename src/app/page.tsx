import { redirect } from "next/navigation";
import { supabaseServer } from "@/lib/supabase/server";
import SairBtn from "./sair-btn";

export default async function Home() {
  const sb = supabaseServer();
  const { data: { user } } = await sb.auth.getUser();
  if (!user) redirect("/entrar");
  const { data: coach } = await sb.rpc("is_coach");
  if (coach) redirect("/coach");
  const { data: aluno } = await sb.from("students").select("name, active").eq("id", user.id).single();
  if (!aluno) redirect("/entrar?erro=sem-conta");
  return (
    <div className="card">
      <div className="b" style={{ fontSize: 18 }}>Olá, {aluno.name}</div>
      <p className="mu">{aluno.active ? "Conta ativa. As aulas chegam no passo 2." : "Conta inativa. Fala com o coach."}</p>
      <SairBtn />
    </div>
  );
}
