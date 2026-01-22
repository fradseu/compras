# 🛒 LTA Shopping List App

**LTA Shopping List** é um aplicativo de lista de compras moderno, desenvolvido com **Flutter**, que oferece uma experiência fluida tanto em dispositivos móveis quanto na web. A persistência dos dados é feita localmente utilizando o banco de dados **Sembast**.

O projeto nasceu como uma solução pessoal para organizar compras, mas agora está público para inspirar outros desenvolvedores a criarem aplicativos funcionais, performáticos e visualmente atraentes!

---

## ✨ Funcionalidades

*   🔍 **Autocomplete Inteligente**: Busque produtos pelo nome com sugestões em tempo real.
*   ➕ **Adição Dinâmica**: Adicione produtos à lista definindo quantidade e valor unitário.
*   💰 **Cálculo Automático**: Totalização instantânea do valor da lista em Reais (R$).
*   🏷️ **Gestão de Categorias**: Crie, edite e personalize cores para organizar seus produtos.
*   🚀 **Sincronização com Catálogo**: Itens novos são automaticamente salvos no catálogo master para uso futuro.
*   📱 **Design Responsivo**: Layout mobile-first, totalmente compatível com Flutter Web.

---

## 💻 Tecnologias Utilizadas

*   **[Flutter](https://flutter.dev/)**: Framework UI para desenvolvimento multi-plataforma.
*   **[Dart](https://dart.dev/)**: Linguagem de programação robusta e otimizada.
*   **[Sembast](https://pub.dev/packages/sembast)**: Banco de dados NoSQL local (Singleton).
*   **[Provider](https://pub.dev/packages/provider)**: Gerenciamento de estado eficiente e escalável.
*   **Intl**: Formatadores de moeda e localização (PT-BR).

---

## 🛠️ Como Executar o Projeto

1. Certifique-se de ter o Flutter instalado em sua máquina.
2. Clone este repositório.
3. Execute `flutter pub get` para instalar as dependências.
4. Rode o projeto com:
   ```bash
   flutter run -d chrome  # Para Web
   flutter run            # Para Mobile (Android/iOS)
   ```

---

<p align="center">
  Desenvolvido com ❤️ por Felipe Reis
</p>