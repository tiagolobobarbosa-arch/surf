# Executive Surfing

## Passo 1 — configuração
1. Supabase: cria o projeto, abre **SQL Editor** e corre `supabase/migrations/001_esquema.sql`.
2. Na tabela `settings`, troca `coach_email` e `mbway_number` pelos valores reais.
3. **Authentication → URL Configuration**: Site URL = o teu domínio Vercel; adiciona `<domínio>/auth/callback` e `http://localhost:3000/auth/callback` aos Redirect URLs.
4. Copia `.env.example` para `.env.local` com a URL e a anon key do projeto.
5. `npm install && npm run dev`.

## Vercel
Importa o repositório em vercel.com/new e define as duas variáveis `NEXT_PUBLIC_SUPABASE_*`.
