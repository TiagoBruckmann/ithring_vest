# ithring_vest

Deixa de ter dor com o dinheiro para alcançar a liberdade financeira.

## Origem do nome

- Ithring = Liberdade
- Vest = Invest
- Zar'roc = Miséria / Dor

O nome "ithringVest" é uma combinação de "ithring", que é uma palavra retirada do livro Murtagh (cronologia de Eragon) que significa "Liberdade" e "vest", que vem de "Invest".
Juntos, eles refletem a missão do projeto de ajudar as pessoas a controlar suas finanças de forma inteligente e alcançar a liberdade financeira.

O peso de Ithring na história de Eragon é significativo, pois representa uma transformação enorme do personagem
a fim de se aceitar a ponto de conseguir alterar o verdadeiro nome de sua espada,  originalmente chamada de Zar'roc.

## :gear: Gerenciamento de versão

```sh
# Versionamento
#
# ┌────── Marcos: Mudanças importantes
# │ ┌─────── Épicos: Funcionalidade nova. (Indica quantas novas funcionalidades foram adicionadas na versão)
# │ │ ┌──────── Incrementado a cada ajuste de bug. (Indica a quantidade de bugs resolvido por versão)
# │ │ │ ┌──────── Incrementado a cada alteração no arquivo pubspec.yaml (indica a versão do código) 
# │ │ │ │   
# 1.1.X+XXX

```

---

### :star2: Versões utilizadas

Este projeto foi desenvolvido utilizando Flutter, logo as versões que foram utilizadas são:

<bold>Flutter:</bold> 3.50.4
<bold>Dart:</bold> 3.14.4
<bold>DevTools:</bold> 2.60.0

---

### :gear: .ENV exemplo

```sh
BASE_URL=TODO
CLIENT_NAME=TODO
X_API_KEY=TODO
    
ONESIGNAL_APP_ID=TODO
ONESIGNAL_TEMPLATE_UPD_CATEGORY=TODO
ONESIGNAL_TEMPLATE_BILLING_EXPIRED=TODO

AWESOME_API_URL=TODO
AWESOME_API_KEY=TODO
```

### :star: Compilação Bundle release da loja android

```sh
    flutter build appbundle --release --obfuscate --split-debug-info=build/symbols --no-tree-shake-icons --dart-define-from-file=.env
```

### :star2: Compilação APK release com ofuscação de codigo

```sh
    flutter build apk --split-per-abi --release --obfuscate --split-debug-info=build/symbols --no-tree-shake-icons --dart-define-from-file=.env
```

## :gear: Flutter Setup
```sh
    flutter pub get
    flutter pub run flutter_native_splash:create
    flutter pub run flutter_launcher_icons
    dart run build_runner build
    flutter run --dart-define-from-file=.env
```

## :bulb: Caso algo não estiver funcionando adequadamente
```sh
    flutter clean
    rm -rf pubspec.lock
    flutter pub get
    flutter pub run flutter_native_splash:create
    flutter pub run flutter_launcher_icons
    dart run build_runner build --delete-conflicting-outputs
    flutter run --dart-define-from-file=.env
```

## :apple: iOS

### Pré-requisitos

- macOS com Xcode atualizado (e `xcode-select --install`).
- CocoaPods: `sudo gem install cocoapods` (ou `brew install cocoapods`).
- Conta Apple Developer (obrigatória para App Attest, dispositivo físico e publicação).
- Arquivo `.env` na raiz (veja o exemplo acima).

Configuração do projeto (já versionada):

| Item | Valor |
|---|---|
| Bundle id | `dev.tiagobruckmann.ithringVest` |
| iOS mínimo | 15.0 (exigido pelo SDK do Firebase) |
| Firebase | `ios/Runner/GoogleService-Info.plist` + `lib/core/services/firebase_options.dart` |
| App Check | App Attest em release; provider de debug em debug |
| Entitlements | `ios/Runner/Runner.entitlements` (App Attest) |
| Orientação | Só retrato (iPad em tela cheia) |

### Primeira configuração (uma vez por Mac)

1. Abra `ios/Runner.xcworkspace` no Xcode (**nunca** o `.xcodeproj`).
2. Runner → *Signing & Capabilities*:
   - selecione o **Team**;
   - confira se a capability **App Attest** aparece (vem do `Runner.entitlements`).
3. Crashlytics (upload de dSYMs) — se ainda não existir em Runner → *Build Phases*:
   - rode `flutterfire configure` (escolha o projeto `ithring-vest` e as plataformas android/ios); ou
   - crie um *New Run Script Phase* depois de "Embed Frameworks" com:
     ```sh
     "${PODS_ROOT}/FirebaseCrashlytics/run"
     ```
     e em *Input Files*:
     ```
     ${DWARF_DSYM_FOLDER_PATH}/${DWARF_DSYM_FILE_NAME}
     ${DWARF_DSYM_FOLDER_PATH}/${DWARF_DSYM_FILE_NAME}/Contents/Resources/DWARF/${PRODUCT_NAME}
     ${DWARF_DSYM_FOLDER_PATH}/${DWARF_DSYM_FILE_NAME}/Contents/Info.plist
     $(TARGET_BUILD_DIR)/$(UNLOCALIZED_RESOURCES_FOLDER_PATH)/GoogleService-Info.plist
     $(TARGET_BUILD_DIR)/$(EXECUTABLE_PATH)
     ```
4. Console do Firebase → *App Check* → app iOS → registre o provider **App Attest** (Team ID da Apple).

### Executar

```sh
flutter pub get
cd ios && pod install && cd ..
flutter run --dart-define-from-file=.env            # simulador ou dispositivo conectado
```

- Na primeira execução em debug, o console do Xcode/terminal mostra
  `Firebase App Check debug token: <token>`. Cadastre-o em Firebase → *App Check* → app iOS → *Manage debug tokens*.
  Sem isso, Firestore/Auth podem recusar as requisições se o App Check estiver com *enforcement* ligado.
- Dispositivo físico: ative o *Modo de desenvolvedor* (Ajustes → Privacidade e Segurança) e confie no certificado
  (Ajustes → Geral → VPN e Gerenciamento de Dispositivos).

### Build de release

```sh
flutter build ipa --release --obfuscate --split-debug-info=build/symbols --no-tree-shake-icons --dart-define-from-file=.env
```

- O `.ipa` fica em `build/ios/ipa/`; envie pelo Xcode (*Organizer*) ou pelo app **Transporter**.
- Envie os símbolos Dart ao Crashlytics (por causa do `--obfuscate`):
  ```sh
  firebase crashlytics:symbols:upload --app=1:533777709323:ios:5da99e2c42b7434b154a0e build/symbols
  ```

### Problemas comuns

| Sintoma | Solução |
|---|---|
| `DefaultFirebaseOptions have not been configured for iOS` | Rode `flutterfire configure` e confira se `firebase_options.dart` tem a configuração `ios`. |
| `pod install`: *required a higher minimum deployment target* | Confira `platform :ios, '15.0'` no `ios/Podfile` e `IPHONEOS_DEPLOYMENT_TARGET = 15.0` no Xcode. |
| `pod install`: *CocoaPods could not find compatible versions* | `cd ios && pod repo update && pod install` |
| Pods quebrados / erros estranhos de build | Use a "Limpeza completa do iOS" abaixo. |
| *No profiles for 'dev.tiagobruckmann.ithringVest' were found* / erro de assinatura | Selecione o Team em *Signing & Capabilities* com *Automatically manage signing* marcado. |
| *Provisioning profile doesn't include the App Attest capability* | developer.apple.com → Identifiers → bundle id → ative **App Attest**; no Xcode, desmarque e marque *Automatically manage signing*. |
| Firestore/Auth com `permission-denied` / *App Check token is invalid* | Debug: cadastre o debug token. Release: confira o App Attest registrado no Firebase com o Team ID correto. |
| App Attest falhando no simulador | Normal: o simulador não suporta App Attest; em debug o app usa o provider de debug. |
| Crashes sem símbolos no Crashlytics | Confira a *Run Script Phase* do Crashlytics e rode o `crashlytics:symbols:upload`. |
| `GoogleService-Info.plist` não encontrado em runtime | No Xcode, confira se o arquivo está no target **Runner** (*Target Membership*). |
| *Sandbox: rsync... deny file-write* ao compilar | Runner → *Build Settings* → `ENABLE_USER_SCRIPT_SANDBOXING = No`. |
| Atualizou Xcode/macOS e nada compila | `sudo xcode-select -s /Applications/Xcode.app` e `flutter doctor -v`. |

### Limpeza completa do iOS

```sh
flutter clean
rm -rf ios/Pods ios/Podfile.lock ios/.symlinks
rm -rf ~/Library/Developer/Xcode/DerivedData/*
pod cache clean --all
flutter pub get
cd ios && pod deintegrate && pod install --repo-update && cd ..
flutter run --dart-define-from-file=.env
```

### :gear: Configurações do firebase debug - ANDROID
Para que os dados do firebase não sejam poluidos com dados do desenvolvimento precisa ser utilizado o comando abaixo para que todos os logs e ações dentro do app de desenvolvimento seja realocada no setor de dev do proprio firebase. Este comando ativará o modo depuração do analytics até que seja desativado.

```
adb shell setprop debug.firebase.analytics.app dev.tiagobruckmann.ithringvest

Execute o app em modo debug -> Vá para as opções de desenvolvedor -> Selecione app debug -> selecione o app IthringVest

o processo acima irá exibir o dispositivo no debugview.
```

Desativar depuração

```
adb shell setprop debug.firebase.analytics.app .none.
```
