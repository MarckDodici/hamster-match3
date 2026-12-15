# Ostacoli (originali, ispirati alle meccaniche del genere)
Un ostacolo per cella; `hp` = stati prima della rimozione. Obiettivo livello: chiave stringa = numero di ostacoli da rimuovere.
- crate: blocca la cella. Danno: match adiacente (1) o colpo diretto da power-up (1; doppia esplosione dorata = 2).
- color_crate: come crate, ma i match adiacenti la colpiscono solo se dello stesso colore; i colpi diretti sempre.
- cage: tessera immobile (non scambiabile, funge da barriera per la gravita'). Un match con la tessera rompe 1 strato e la tessera resta.
- carpet: sotto la tessera; 1 strato per ogni volta che la tessera sulla cella viene eliminata.
Il criceto volante preferisce come bersaglio gli ostacoli che sono obiettivo. Comparsa per livello: config `level_gen.json` > `obstacles`.
