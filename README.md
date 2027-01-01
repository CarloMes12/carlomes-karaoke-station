# Carlo.Mes Karaoke Station · V1.0 Premium

Tre pagine statiche in modalità esclusivamente reale, con un database Supabase indipendente dalla Music Station:

- `index.html`: richieste, ricerca dei brani, più cantanti, posizione delle proprie richieste.
- `dj.html`: regia, coda, avvio/fine manuali, copia per Grinta PC, archivio, storico, impostazioni.
- `screen.html`: proiezione 16:9, QR, coda, prossimi cantanti, applausi.

## Primo accesso DJ
Apri dj.html, crea un account con email e password, conferma l'email e accedi. Inserisci il codice monouso privato fornito in chat; non è presente nel repository. Se il link di conferma termina su localhost, torna manualmente al sito DJ dopo la conferma. Solo l'utente autorizzato può modificare la regia.

## Archivio reale
La schermata principale della regia mostra il pulsante Seleziona chiavetta USB e lo stato dell’importazione. Se il browser non consente la selezione persistente, Archivio USB > Importazione manuale acquisisce una fotografia del catalogo; con questa alternativa occorre riselezionare la cartella per aggiornare i file. Il controllo automatico delle modifiche è disponibile soltanto con la selezione USB normale.
Usa Chrome o Edge desktop via HTTPS. Regia > Archivio USB > Seleziona chiavetta USB. Seleziona la radice della chiavetta, autorizza la sola lettura e scegli l'ordine Titolo - Artista o Artista - Titolo. Scansione ricorsiva di tutti i .mid; il catalogo pubblica esclusivamente titolo, autore e testo da copiare, mai la musica. I duplicati numerati sono raggruppati euristicamente, preferendo il nome senza suffisso. Nomi senza separatore sono mostrati interi; la distinzione titolo/artista va verificata sui nomi reali Song Service. Nessun file viene modificato.

La regia controlla l'archivio ogni 60 secondi; tieni aperta la pagina. Se il browser perde la connessione o l'autorizzazione, il catalogo rimane salvato ma le nuove richieste reali vengono bloccate dopo tre minuti senza heartbeat. Riapri la chiavetta se necessario.

Dopo la prima scansione abilita Richieste aperte nella regia. Copia il brano e incollalo in Grinta PC. Avvia la base manualmente; premi Canzone partita e, al termine, Canzone conclusa. Grinta PC non viene comandato dal sito.

## Build
Eseguire `python build.py` dopo ogni modifica a core.js, ui.js, config.js, style.css, motion.html o music-motion.js. L’aspetto riutilizza il foglio di stile, il logo e le animazioni del progetto Carlo.Mes Music Station, adattati alle sole funzioni karaoke. Le tre pagine includono JavaScript e CSS nello stesso documento per evitare conflitti di versione e cache.

## Backend
`schema.sql` contiene la struttura iniziale e le policy RLS. È già stata applicata al nuovo progetto; non rieseguirla. Il setup monouso è stato configurato separatamente nella base dati e non è incluso nel repository. `config.js` contiene solamente l'URL del progetto e la chiave pubblicabile, mai una chiave segreta. Sincronizzazione mediante polling di due secondi, senza riproduzione automatica. Il catalogo è aggiornato per generazioni, così un upload incompleto non sostituisce l'archivio attivo.

## Limiti
Ricerca per parole normalizzate (accenti e maiuscole ignorati), con correzione indicativa dei piccoli errori tramite similarità trigramma; search.sql contiene la migrazione già applicata. Deduplicazione e parsing dipendono dai nomi reali dei file. Non c'è notifica push in background; la posizione è aggiornata e compare un avviso quando si avvicina il turno, mentre il cliente resta sulla pagina. L'antispam limita richieste duplicate/ravvicinate con lo stesso nome, ma non è una protezione assoluta contro un attacco distribuito. La sincronizzazione effettiva multi-dispositivo e la scansione dell'archivio reale vanno provate alla prima connessione USB.
