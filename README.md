# Renda na Rota

App Flutter para motoristas de aplicativo acompanharem ganhos e despesas de diferentes plataformas.

## Primeiro ciclo

Este projeto é uma prática guiada de Flutter, BLoC e regras de negócio. Uma tarefa será trabalhada por vez: você implementa e eu reviso o código, explicando o fluxo e as correções.

### Tarefa 0 — conectar Firebase

1. Use ou crie um projeto Firebase seu.
2. Ative autenticação por e-mail e senha e crie o banco Cloud Firestore.
3. Instale o FlutterFire CLI e execute `flutterfire configure` na raiz deste projeto, selecionando Android e iOS.
4. Inicialize Firebase em `main.dart` usando as opções geradas em `lib/firebase_options.dart`.

**Aceite:** o app abre com Firebase inicializado; `firebase_options.dart` foi gerado pelo FlutterFire CLI; nenhum segredo ou arquivo de credencial privada foi adicionado ao Git.

Quando essa etapa estiver concluída, a próxima será implementar cadastro, login, restauração de sessão e logout com BLoC e Firebase Auth.

## Regras do MVP

- Cada motorista acessa somente os próprios registros.
- Um ganho possui valor, data, plataforma e observação opcional.
- Uma despesa possui valor, data, categoria e observação opcional.
- Valores são em reais, positivos, armazenados em centavos; não há lançamentos futuros.
- Datas são civis no fuso `America/Sao_Paulo`.
- Plataformas iniciais: Uber, 99 e Outra.
- Categorias iniciais: combustível, manutenção, alimentação, telefone/internet e outra.
- O resumo mostra ganhos, despesas e saldo registrado (ganhos menos despesas) para hoje, semana e mês.
- O app não calcula impostos, depreciação nem lucro contábil e não integra com plataformas de corrida.

## Trilha

1. Configuração Firebase e autenticação.
2. Modelo de domínio, validações e testes das regras.
3. Repositório Firestore, BLoC e cadastro/edição/exclusão de lançamentos.
4. Histórico e resumo por período.
5. Regras de segurança do Firestore, revisão final e documentação de portfólio.

## Executar

```sh
flutter pub get
flutter run
```
