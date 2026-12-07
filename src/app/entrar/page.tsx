"use client";
import { useState } from "react";
import { supabaseBrowser } from "@/lib/supabase/client";

export default function Entrar() {
  const [coach, setCoach] = useState(false);
  const [nome, setNome] = useState("");
  const [tel, setTel] = useState("");
  const [email, setEmail] = useState("");
  const [erro, setErro] = useState("");
  const [enviado, setEnviado] = useState(false);
  const [a, setA] = useState(false);

  async function enviar() {
    const t = tel.replace(/\s/g, "");
    if (!coach) {
      if (nome.trim().length < 2) return setErro("Escreve o teu nome.");
      if (!/^9\d{8}$/.test(t)) return setErro("Telemóvel inválido (9 dígitos, começa por 9).");
    }
    if (!/^\S+@\S+\.\S+$/.test(email)) return setErro("Email inválido.");
    setErro(""); setA(true);
    const { error } = await supabaseBrowser().auth.signInWithOtp({
      email: email.trim(),
      options: {
        emailRedirectTo: `${location.origin}/auth/callback`,
        data: coach ? {} : { name: nome.trim(), phone: t },
      },
    });
    setA(false);
    if (error) return setErro(error.message.includes("phone") || error.message.includes("Database")
      ? "Este telemóvel já está registado." : "Não foi possível enviar o link. Tenta de novo.");
    setEnviado(true);
  }

  if (enviado) return (
    <div className="card">
      <div className="b" style={{ fontSize: 18 }}>Verifica o teu email</div>
      <p className="mu">Enviámos um link para <b>{email}</b>. Abre-o neste telemóvel para entrares.</p>
    </div>
  );

  return (
    <div className="card">
      <div className="b" style={{ fontSize: 18 }}>{coach ? "Entrada do coach" : "Criar conta ou entrar"}</div>
      <div className="mu" style={{ margin: "4px 0 12px" }}>Confirmas o acesso com um link enviado para o teu email.</div>
      {!coach && <>
        <input placeholder="Nome (ex. João Silva)" value={nome} onChange={(e) => setNome(e.target.value)} />
        <input type="tel" inputMode="numeric" placeholder="Telemóvel (9xx xxx xxx)" value={tel} onChange={(e) => setTel(e.target.value)} />
      </>}
      <input type="email" inputMode="email" placeholder="Email" value={email} onChange={(e) => setEmail(e.target.value)} />
      <div className="erro">{erro}</div>
      <button style={{ width: "100%" }} disabled={a} onClick={enviar}>{a ? "A enviar…" : "Enviar link"}</button>
      <p style={{ textAlign: "center", marginBottom: 0 }}>
        <button className="chip" onClick={() => { setCoach(!coach); setErro(""); }}>{coach ? "Sou aluno" : "Sou o coach"}</button>
      </p>
    </div>
  );
}
