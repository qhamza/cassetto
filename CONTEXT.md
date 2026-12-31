# Cassetto

App personale per una sola persona: raccoglie ciò che va pagato, le prove di ciò che è stato pagato e i documenti da conservare, così da ritrovarli in fretta e non mancare una scadenza.

## Language

**Bolletta**:
Una richiesta di pagamento con un importo e almeno una scadenza, qualunque ne sia l'origine: utenze, affitto, F24, bollo auto, condominio, assicurazione.
_Avoid_: Fattura, utenza, spesa

**Rata**:
Una parte di una Bolletta con importo, scadenza e stato di pagamento propri. Una Bolletta non rateizzata ha una sola Rata.
_Avoid_: Pagamento parziale, acconto

**Pagata**:
Lo stato di una Rata di cui la persona ha confermato il pagamento, indicandone la data. Una Bolletta è pagata quando lo sono tutte le sue Rate.
_Avoid_: Saldata, chiusa, archiviata

**Addebito automatico**:
Modalità di pagamento in cui è il fornitore a prelevare l'importo. Non rende Pagata la Rata finché la persona non lo conferma.
_Avoid_: SDD, RID, domiciliazione

**Ricevuta**:
La prova di una spesa già avvenuta. Può esistere da sola o essere collegata a una Bolletta.
_Avoid_: Scontrino, quietanza

**Documento personale**:
Un documento da conservare che non è né una richiesta di pagamento né la prova di una spesa: carta d'identità, contratto, referto. Può avere una scadenza.
_Avoid_: File, allegato

**Scaduta**:
Una Rata non Pagata la cui scadenza è trascorsa, oppure un Documento personale non più valido.
_Avoid_: In ritardo, arretrata

**Categoria**:
L'unico raggruppamento di un elemento, scelto da un elenco: Casa, Auto, Salute, Acquisti, Identità, Altro. Un elemento ne ha al massimo una.
_Avoid_: Cartella, etichetta, tag

**Originale**:
Il file o la scansione, anche di più pagine, da cui nasce un elemento. Una Bolletta può non averne uno.
_Avoid_: Allegato, copia

**Fornitore**:
Chi chiede il pagamento di una Bolletta. È una voce riutilizzabile, comune a tutte le sue Bollette.
_Avoid_: Azienda, creditore, emittente

**Da completare**:
Lo stato di un elemento salvato i cui dati non sono ancora stati confermati dalla persona. Una Bolletta Da completare non genera avvisi.
_Avoid_: Bozza, in sospeso

**Garanzia**:
Il periodo in cui un prodotto acquistato è coperto, indicato da una data di fine sulla sua Ricevuta. Non tutte le Ricevute ne hanno una.
_Avoid_: Assicurazione, copertura

**Elemento**:
Una Bolletta, una Ricevuta o un Documento personale, quando il tipo non conta.
_Avoid_: Voce, record

**Archivio**:
L'insieme di tutti gli elementi conservati, pagati o no.
_Avoid_: Libreria, raccolta
