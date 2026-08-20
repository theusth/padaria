# Padaria Santo Antônio — Admin / Balconista / Contadora

## Perfis
- admin: acesso total
- balconista: cadernetas, fiados, clientes e pagamentos
- contadora: financeiro, notas fiscais e fornecedores

## Caderneta
Cada lançamento salva automaticamente data/hora (`created_at`), tipo, descrição, valor e usuário responsável. O extrato pode ser impresso ou salvo em PDF pelo navegador.

## Instalação
1. Rode `supabase-schema.sql` e `supabase-update.sql` se ainda não rodou.
2. Rode `supabase-roles-caderneta.sql` como postgres (Superuser).
3. Em Authentication > Users, crie os usuários da balconista e contadora.
4. No SQL Editor, use os exemplos no final de `supabase-roles-caderneta.sql` para atribuir o role.
5. Configure na Vercel: NEXT_PUBLIC_SUPABASE_URL e NEXT_PUBLIC_SUPABASE_ANON_KEY (publishable key).
6. `npm install` e `npm run dev`.
