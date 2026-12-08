# Organizai Mobile

Aplicativo móvel de gerenciamento de tarefas e compromissos com geolocalização, desenvolvido em **Flutter** e integrado à API REST **Organizai (FastAPI)** com persistência híbrida local via **SQLite**.

## Arquitetura e Estrutura de Pastas

O projeto segue uma arquitetura limpa em camadas dentro de `lib/`:

```text
lib/
├── controllers/      # Regras de negócio e gerenciamento de estado (ChangeNotifier)
│   ├── auth_controller.dart
│   └── task_controller.dart
├── models/           # Modelos de dados e serialização JSON / SQLite
│   ├── task_model.dart
│   └── user_model.dart
├── services/         # Integrações externas, API REST, banco local e GPS
│   ├── api_service.dart
│   ├── database_service.dart
│   ├── google_auth_service.dart
│   └── location_service.dart
├── utils/            # Tema visual (Clean UX) e constantes globais
│   ├── app_theme.dart
│   └── constants.dart
├── views/            # Telas e componentes de interface com acessibilidade
│   ├── auth/
│   │   ├── login_view.dart
│   │   └── register_view.dart
│   ├── home/
│   │   └── home_view.dart
│   └── map/
│       └── map_view.dart
└── main.dart         # Ponto de entrada da aplicação