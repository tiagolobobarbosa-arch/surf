import { redirect } from "next/navigation";
import { supabaseServer } from "@/lib/supabase/server";
import SairBtn from "../sair-btn";

export default async function Coach() {
  const sb = supabaseServer();
  const { data: coach } = await sb.rpc("is_coach");
  if (!coach) redirect("/");
  return (
    <div className="card">
      <div className="b" style={{ fontSize: 18 }}>Vista coach</div>
      <p className="mu">Pendentes, Aulas, Alunos, Contas e Histórico chegam no passo 3.</p>
      <SairBtn />
    </div>
  );
}
