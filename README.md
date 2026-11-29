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

## Configuração do Firebase

1. Configure um projeto Firebase e ative Email/Password; ative Google Sign-In se for utilizar esse provedor.
2. Crie o banco Cloud Firestore.
3. Configure os apps com FlutterFire CLI:

   ```sh
   flutterfire configure
   ```

4. Publique as regras do Firestore no projeto escolhido:

   ```sh
   firebase deploy --only firestore:rules
   ```

As regras versionadas em `firestore.rules` limitam leitura e escrita ao UID autenticado. O deploy acima é uma ação explícita no projeto Firebase; não é executado pelos testes.

## Executar

```sh
flutter pub get
flutter run
```

## Validar

Testes de widgets e análise estática:

```sh
flutter test
flutter analyze
```

Teste local das regras com Firebase Auth e Firestore Emulator (requer Firebase CLI, Java e Node.js):

```sh
firebase emulators:exec --project demo-renda-na-rota --only auth,firestore "node test/firestore_rules_emulator_test.mjs"
```

O teste usa o projeto `demo-renda-na-rota` e os emuladores locais; não publica regras nem acessa dados do projeto Firebase real.
