# Renda na Rota

Aplicativo Flutter para motoristas de aplicativo acompanharem corridas, ganhos e despesas.

## Funcionalidades

- Cadastro, login e recuperação de senha por e-mail; login com Google.
- Restauração da sessão autenticada e logout.
- Dashboard reativo com resumo do dia, semana e mês.
- Criação, edição, detalhes, compartilhamento e exclusão de corridas e despesas.
- Histórico com filtros por tipo e plataforma/categoria.
- Perfil com dados autenticados e resumo mensal.
- Sincronização em tempo real no Cloud Firestore, isolada por usuário.
- Estimativa de combustível por quilômetro configurável; o padrão é R$ 0,50/km.

## Regras do MVP

- Cada motorista acessa somente os próprios documentos em `users/{uid}/activities`.
- Valores são informados em reais, validados como positivos e armazenados em centavos inteiros.
- O saldo de uma corrida desconta taxa da plataforma e combustível; despesas reduzem o saldo.
- A taxa de combustível pode ser alterada em cada corrida. Campo vazio usa R$ 0,50/km.
- Não são permitidas datas futuras. Datas e períodos usam o fuso local configurado no dispositivo.
- Plataformas disponíveis: Uber, 99, Particular e outras.
- Categorias de despesas disponíveis: combustível, alimentação, manutenção, lavagem e outras.
- O app não calcula impostos, depreciação ou lucro contábil, nem se integra às plataformas de corrida.

## Organização

O projeto segue Clean Architecture por feature:

- `features/auth`: autenticação e sessão.
- `features/activities`: entidade, repositório, Firestore e BLoC compartilhados.
- `features/dashboard`, `features/history`, `features/profile`, `features/activity_form` e `features/activity_details`: telas e componentes próprios.
- `core`: rotas, injeção de dependências, tema e widgets compartilhados.

## Imagens

<img width="446" height="1600" alt="Colado 2026-12-01 às 18 06 16" src="https://github.com/user-attachments/assets/f0c4f75b-ce59-45ac-aaf0-e6eb1266fba9" />
<img width="706" height="1600" alt="Colado 2026-12-01 às 18 06 03" src="https://github.com/user-attachments/assets/3b104a97-2642-41c6-a953-6438ac38a79e" />
<img width="634" height="1600" alt="Colado 2026-12-01 às 18 05 48" src="https://github.com/user-attachments/assets/5b9c564d-82cf-4b09-b2f8-ed08fd7dcc76" />
<img width="539" height="1600" alt="Colado 2026-12-01 às 18 05 36" src="https://github.com/user-attachments/assets/12546352-9d15-474e-ba9f-647c2cf3b69b" />
<img width="520" height="1600" alt="Colado 2026-12-01 às 18 05 27" src="https://github.com/user-attachments/assets/dbdfd746-367e-4c88-a5f3-fa763f446416" />
<img width="520" height="1600" alt="Colado 2026-12-01 às 18 05 10" src="https://github.com/user-attachments/assets/80fca4d8-ff17-47fe-b026-b455138635ca" />
