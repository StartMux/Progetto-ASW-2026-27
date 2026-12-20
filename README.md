# BetterMusic

Progetto di Architettura dei Sistemi Software, A.A. 2026/27. Quattro microservizi gestiscono album, recensioni, connessioni e recensioni seguite. Il gateway sulla porta 8080 usa Consul per raggiungere le istanze disponibili.

## Gruppo
Gruppo F
Inserire prima della consegna nomi, cognomi e matricole dei componenti effettivi.

| Nome e cognome | Matricola |
| Filippo Cocozza | 563478 |
| Marco Mancino   | 644155 |
| Francesco Rago  | 647572 |

## Costruzione e demo

Servono Docker con Compose v2 recente (supporto a `--wait`), Bash e Python 3.10 o superiore. Su Windows si possono eseguire i comandi da WSL con l’integrazione Docker Desktop attiva. L’immagine di build contiene il JDK 21 e usa il wrapper Gradle 8.5 del progetto. Il primo build scarica immagini, Gradle e dipendenze. Spring Boot è alla versione 3.5.6, Spring Cloud alla 2025.0.0.

Dalla cartella contenente `compose.yaml`, eseguire la demo Kafka con questi comandi.

```bash
export COMPOSE_PROJECT_NAME=bettermusic-demo-kafka
bash scripts/build.sh
bash scripts/start.sh kafka
docker compose ps
python3 scripts/test-minimale.py
python3 scripts/test-cancellazione.py
python3 scripts/test-autonomia.py
bash scripts/stop.sh
```

Per ripetere la prova in modalità REST con un dataset vuoto, usare un secondo progetto Compose dopo aver arrestato il primo. Le immagini sono comuni e i volumi sono separati per progetto.

```bash
export COMPOSE_PROJECT_NAME=bettermusic-demo-rest
bash scripts/start.sh rest
python3 scripts/test-minimale.py
python3 scripts/test-cancellazione.py
bash scripts/stop.sh
```

Lo stop conserva i volumi. Per un’altra prova da zero si può scegliere un nuovo valore di `COMPOSE_PROJECT_NAME`. Il test minimale verifica che i tre archivi sorgente siano vuoti prima di inserire dati. Per cambiare modalità sugli stessi dati, mantenere il nome progetto e lanciare `bash scripts/start.sh rest` o `bash scripts/start.sh kafka`.

Il gateway risponde su `http://localhost:8080` e la UI di Consul su `http://localhost:8500`. Per ispezionare la configurazione usare `docker compose config`. Per diagnosticare un avvio usare `docker compose logs -f recensioni recensioni-seguite kafka`. Le rotte del corso mantengono il prefisso del servizio, ad esempio `GET /recensioni/recensioni/{id}` e `GET /recensioni-seguite/recensioniseguite/Alice`.

## Scelta dell’implementazione

La proprietà Spring `asw.recensioniseguiteservice.implementation` è definita negli `application.yml` di **recensioni** e **recensioni-seguite**. Lo script di avvio la imposta per entrambi tramite `BETTERMUSIC_MODE`. I valori sono `rest` e `kafka` (default). È ammesso anche il valore lungo `RecensioniSeguiteServiceRestBasedImpl` usato dallo script REST storico.

| Operazione | Modalità REST | Modalità Kafka |
| --- | --- | --- |
| Creare una recensione | Cerca l’album per titolo e artista con una richiesta HTTP ad album. | Cerca titolo e artista nella tabella album del database recensioni. |
| Leggere il feed di un utente | Interroga connessioni, risolve artisti e generi tramite album, raccoglie le recensioni e le deduplica per ID. | Esegue una query sul solo database di recensioni-seguite. |

I servizi pubblicano gli eventi e aggiornano le copie anche durante le letture REST. Al cambio di modalità, la vista raggiunge lo stato corrente elaborando gli eventi in attesa.

Il test di autonomia crea una recensione per un album già replicato mentre il servizio album è spento. Poi verifica il feed di Alice dal gateway e direttamente da **entrambe** le istanze, con album, recensioni e connessioni spenti. Alla fine riavvia i tre servizi. Si esegue nel progetto Kafka della demo dopo il test di cancellazione.

## Eventi e dati replicati

| Topic | Eventi | Consumatori e uso dei dati |
| --- | --- | --- |
| `albums` | `AlbumCreatedEvent` | Recensioni replica gli album per validarli in scrittura. Recensioni-seguite replica ID, artista, titolo e insieme dei generi. |
| `recensioni` | `RecensioneCreatedEvent`, `RecensioneDeletedEvent` | Recensioni-seguite salva ID, recensore, ID album e sunto. Una cancellazione rimuove la riga per ID. |
| `connessioni` | `ConnessioneCreatedEvent`, `ConnessioneDeletedEvent` | Recensioni-seguite salva ID, utente, seguito e ruolo. La rimozione usa l’ID della specifica connessione. Un successivo follow riceve un nuovo ID. |

I tre servizi sorgente inseriscono la modifica e una riga in `event_outbox` nella **stessa transazione PostgreSQL**. Un processo periodico blocca la prima riga, invia il JSON a Kafka e attende la conferma del broker prima di eliminarla. Se il servizio si arresta dopo la conferma e prima del commit, può reinviare l’evento. Le repliche salvano usando l’ID della sorgente e la cancellazione di una riga già rimossa conserva il risultato. Gli eventi della stessa entità usano lo stesso topic e la stessa chiave Kafka, così creazione e cancellazione raggiungono la medesima partizione in ordine.

I gruppi consumer `recensioni` e `recensioni-seguite` ricevono entrambi gli album. Le due istanze di recensioni-seguite appartengono allo stesso gruppo e condividono il PostgreSQL di quel servizio. Una richiesta alla seconda istanza legge anche le modifiche elaborate dalla prima. La query usa confronti esatti su artista, recensore e singolo genere. Se più connessioni rendono visibile la stessa recensione, l’utente la vede una volta.

Il Compose avvia quattro PostgreSQL 16 con volumi distinti, Consul, un broker Kafka KRaft e cinque immagini applicative, con due container dall’immagine recensioni-seguite. Il broker pubblicizza `kafka:9092` sulla rete interna. La prima istanza del feed inizializza lo schema. La seconda attende che sia pronta e lo valida. I manifest Kubernetes e i precedenti script di laboratorio sono conservati come materiale storico. Per la dimostrazione si usa il Compose nella radice.

## Test minimale e cancellazione

I dati in `scripts/dati-test.json` riproducono le operazioni `do-init-*` e `do-update-*` dello ZIP. Gli script con questi nomi usano lo stesso dataset. I test leggono gli ID assegnati dal database e verificano ID e contenuto delle recensioni per ciascun utente, inclusi duplicati e un utente senza follow. `TEST_TIMEOUT` imposta l’attesa massima per la convergenza di ciascun controllo (default 60 secondi).

| Fase | Album | Recensioni | Connessioni | Alice | Bob | Carlo | Dario | Elisa | Francesca |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Inizializzazione | 6 | 6 | 14 | 5 | 6 | 5 | 4 | 5 | 3 |
| Aggiunta album | 8 | 6 | 14 | 5 | 6 | 5 | 4 | 5 | 3 |
| Aggiunta recensioni | 8 | 9 | 14 | 6 | 8 | 7 | 5 | 8 | 3 |
| Modifica connessioni | 8 | 9 | 17 | 7 | 5 | 8 | 5 | 8 | 3 |
| Cancellazione recensione | 8 | 8 | 17 | 6 | 5 | 7 | 4 | 7 | 3 |

L’ultima riga corrisponde a `DELETE /recensioni/{id}` nel servizio, ossia `DELETE /recensioni/recensioni/{id}` dal gateway. Si elimina la recensione di **OndaRock su Abbey Road**. Alice la perde perché segue i Beatles. Bob ha già smesso di seguire OndaRock e conserva le sue cinque recensioni. Il servizio restituisce 204 alla prima DELETE e 404 a una seconda DELETE o GET dello stesso ID. Lo script verifica anche le ricerche per album e recensore.

## Limiti e stato della verifica

- In modalità Kafka la consistenza è eventuale. Un POST di recensione inviato subito dopo un nuovo album può restituire 404 fino a quando la replica dell’album è aggiornata. Lo script ritenta solo dopo questo esito esplicito.
- Kafka e ciascun PostgreSQL hanno una sola istanza. L’outbox invia un evento alla volta, una scelta adeguata al carico della demo. I volumi di Kafka e dei database conservano dati e offset tra avvii. Questa versione si avvia su volumi nuovi. Per riutilizzare dati di un precedente rilascio Kubernetes occorre migrare le vecchie proiezioni e i topic che tenevano separati creazioni e cancellazioni.
- Durante la revisione sono stati controllati la sintassi dei sorgenti con il parser del JDK 21, la compilazione dei cinque contratti evento, le configurazioni e gli script. Il test minimale e quello di cancellazione sono stati esercitati contro un’API locale di riferimento. La build completa e le prove sullo stack Spring/Kafka reale restano da eseguire con Docker.

## Versione di consegna

Lo ZIP di partenza era privo della directory `.git`. Questa copia contiene un repository locale con l’importazione dei sorgenti e il commit della revisione. Se il gruppo dispone del proprio repository con la cronologia originale, applicare le modifiche a quel repository. Completare i componenti nel README, eseguire le prove e committare la versione approvata. Dal commit definitivo, con l’identità Git del gruppo configurata, eseguire:

```bash
git tag -a consegna -m "Consegna del progetto"
git show consegna --no-patch
```

Per la consegna tramite repository remoto, pubblicare il ramo approvato e poi il tag con `git push origin consegna`. Per la consegna come archivio, includere la directory `.git` che contiene il tag annotato.
