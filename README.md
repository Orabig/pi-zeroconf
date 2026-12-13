# pi-zeroconf

Scripts pour les Raspberry Pi de la maison (fire).

- `temp/` : lecture des sondes DS18B20 et de la température CPU (`push_temps.sh`),
  pilotage du relais du ventilateur (`do_temp.pl`)
- `auto-reconnect/` : relance du réseau ou reboot si la connexion est perdue (`reconnect.pl`)
- `netdata/` : configuration du Netdata local du Pi et dashboard `temp-fire.html`

## Architecture

```
scripts --StatsD--> Netdata du Pi --streaming--> Netdata du PC (~/SERVERS/Netdata)
                    http://fire.home:19999/temp-fire.html    http://localhost:19999/temp-fire.html
```

Le Netdata du Pi garde 7 jours de données à la seconde ; après une coupure,
le PC récupère automatiquement les données manquantes.

## Déploiement

Depuis le PC (ansible, repo `../raspberry`) :

```bash
./deploy.sh                      # tous les Pi du groupe [pi_zeroconf]
./deploy.sh --check              # simulation
./deploy.sh --tags temperature   # ou : reconnect, netdata
```

Configuration sur le Pi : `/etc/default/pi-zeroconf` (voir `pi-zeroconf.conf.example`).
