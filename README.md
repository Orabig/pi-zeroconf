# pi-zeroconf

Scripts pour les Raspberry Pi de la maison (fire).

- `temp/` : lecture des sondes DS18B20 et de la température CPU (`push_temps.sh`),
  pilotage du relais du ventilateur (`do_temp.pl`)
- `auto-reconnect/` : relance du réseau ou reboot si la connexion est perdue (`reconnect.pl`)
- `netdata/` : configuration du Netdata local du Pi et dashboard `temp-fire.html`
- `web/` : mini-site du Pi sur le port 80 (`pi-zeroconf-web.py`) : dashboard,
  état du ventilateur et boutons Auto / Marche / Arrêt, graphiques Netdata relayés sous `/netdata`

## Architecture

```
scripts --StatsD--> Netdata du Pi --streaming--> Netdata du PC (~/SERVERS/Netdata)
                         ^                       http://localhost:19999/temp-fire.html
                         | /netdata
            http://fire.home/  (pi-zeroconf-web.py : + pilotage du ventilateur)
```

## Ventilateur

`do_temp.pl` est le seul script qui pilote le relais (GPIO 14) :

- mode **auto** : marche au-dessus de 25 °C, arrêt sous 24 °C, arrêt si aucune sonde
  ne répond pendant ~1 min ;
- modes **forcés** (marche / arrêt) depuis le site : ils restent actifs jusqu'au retour
  en auto ou jusqu'au redémarrage du Pi (stockés dans `/run/pi-zeroconf/fan-mode`).

```bash
do_temp.pl status            # {"state":"on","mode":"auto"}
do_temp.pl mode auto|on|off
```

API du site : `GET /api/fan`, `POST /api/fan` avec `{"mode": "auto"|"on"|"off"}`.
Pas d'authentification : le site est prévu pour le réseau local.

Le Netdata du Pi garde 7 jours de données à la seconde ; après une coupure,
le PC récupère automatiquement les données manquantes.

## Déploiement

Depuis le PC (ansible, repo `../raspberry`) :

```bash
./deploy.sh                      # tous les Pi du groupe [pi_zeroconf]
./deploy.sh --check              # simulation
./deploy.sh --tags temperature   # ou : reconnect, netdata, web
```

Configuration sur le Pi : `/etc/default/pi-zeroconf` (voir `pi-zeroconf.conf.example`).
