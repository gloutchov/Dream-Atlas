# Dream Atlas · Manuale

## 1. Requisiti e installazione

La base `0.0.0` richiede macOS 14 o successivo e la toolchain Xcode con Swift 6. Apri Terminale nella cartella del progetto, esegui `bash scripts/build-app.sh` e apri il bundle `Dream Atlas.app` dal percorso restituito. Puoi compilarlo e aprirlo in un passaggio con `open "$(bash scripts/build-app.sh)"`.

## 2. Primo avvio e preferenze

L’app apre la finestra del diario. In **Dream Atlas → Impostazioni** puoi scegliere **Lingua** e **Aspetto**. Per esempio, seleziona **Italiano** e **Scuro**, chiudi l’app e riaprila. Le scelte persistono. **Come il sistema** segue le preferenze di macOS, con interfaccia in inglese se la lingua preferita è diversa dall’italiano.

## 3. Aggiornamento e rimozione

Per provare una build successiva chiudi l’app, ripeti lo script e apri il nuovo bundle. Per rimuovere una build di prova, trascina nel Cestino il relativo `Dream Atlas.app`. Le preferenze utente sono gestite da macOS per l’identificativo `it.glaucosilvestri.dreamatlas`.

## 4. Problemi e limiti

Se `swift` non è disponibile o indica una toolchain precedente, seleziona l’installazione Xcode corretta e verifica con `swift --version`. La firma ad hoc permette il collaudo sulla macchina di sviluppo. Una copia trasferita può essere soggetta ai controlli di Gatekeeper.

L’editor, il database dei sogni, la mappa, il sito e le funzioni AI sono descritti in [PLAN.md](PLAN.md). I dati gestiti da questa versione sono indicati in [SECURITY_MODEL.md](SECURITY_MODEL.md).
