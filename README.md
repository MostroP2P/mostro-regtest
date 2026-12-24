# Mostro Regtest

![TESTS](https://github.com/lnbits/legend-regtest-enviroment/actions/workflows/ci.yml/badge.svg)

# Services

Here is the complete list of services:
* mostro
* nostr-relay
* bitcoind
* lnd: Lightning Node
* thunderhub

# Installing regtest 
Get the regtest environment ready
```sh
# Install docker https://docs.docker.com/engine/install/
# Make sure your user has permission to use docker 'sudo usermod -aG docker ${USER}' then reboot
# Stop/start docker 'sudo systemctl stop docker' 'sudo systemctl start docker'

git clone https://github.com/MostroP2P/mostro-regtest.git
cd mostro-regtest
./devenv start
```

## Stopping regtest
Stop the regtest environment
```
./devenv stop
```

# Mostro config
```txt
- mnemonic: monster monster monster monster monster monster monster monster monster monster monster trade
- private key: e074ab631273b52479eccda1e1aea6ed5e8400906f5a9dd20422e14e56b5da59
- public key: 724497f34e6c4f55f9aa90f5e9dcc326c76a9f2ed817b0f0eb940ee7218ac8d5
```

Use the public key to communicate with Regtest Mostro instance.

# Using mostro-cli

`./devenv mostro_cli` runs `mostro-cli` inside the `mostro` container,
against the regtest mostrod and relay. Each user has its own identity
store. Pick it with `MOSTRO_CLI_USER` (default: `default`; letters, digits,
`_` and `-`) and create it once with `identity init`.
`./devenv create_random_orders` does this for `alice` and `bob`. The stores
live in the `mostro` volume, so they survive container recreation;
`./devenv restart` removes them.

```sh
MOSTRO_CLI_USER=carol ./devenv mostro_cli identity init
MOSTRO_CLI_USER=carol ./devenv mostro_cli order new --side sell --currency USD --fiat-amount 10 --sats 1000 --payment-method F2F --yes
./devenv mostro_cli order list
```

These identities are created by `mostro-cli`. They are not derived from
the mnemonics of the dev environment.

# Troubleshooting

Use `./devenv start` rather than `docker compose up`: it loads the `dev`
wallet that `./devenv bitcoin_cli -generate` needs. It can be run again on an
existing environment: it skips funding and channel opening when the three
channels already exist.

A regtest chain only advances when a block is mined. If the environment
is left idle for several hours, its last block gets old and LND reports
`synced_to_chain = false`. This has two visible effects:

- `./devenv start` keeps printing `waiting for ... to sync...`.
- After LND has been unsynced for 10 minutes, mostrod enters maintenance
  mode and rejects new orders and takes with
  `The node refused the request. (reason: maintenance_mode)`. Trades in
  progress can still be released, canceled or disputed.

The fix is to mine one block, from another terminal if `start` is waiting:

```sh
./devenv bitcoin_cli -generate 1
```

LND syncs within seconds and `./devenv start` continues. mostrod leaves
maintenance mode only after LND has stayed synced for 5 minutes, so new
orders can still be rejected for a few minutes after mining. Both delays
are mostrod defaults (`[health].lnd_unsynced_fail_after = 600` and
`lnd_resynced_clear_after = 300`).

Regtest has no miners: a block exists only when you mine it. Lightning nodes
use the chain to confirm channels and to know they are synced, so after a long
idle period they can report `synced_to_chain: false` until a new block
arrives. A new public channel is announced only after it is confirmed, so mine
blocks after opening one (`./devenv bitcoin_cli -generate 6`). The
`num_channels` value from `getnetworkinfo` can change from one reading to the
next and differ between nodes. To check that a channel is ready, use
`pendingchannels`, `listchannels` or `describegraph` instead; they were stable
in testing.

# Docker published ports:

- bitcoind
  - 18443 -> RPC
  - 29000 -> ZMQ TX
  - 29001 -> ZMQ BLOCK
  - 29002 -> ZMQ HASH BLOCK
- lnd
  - 10001 -> RPC
  - 8081 -> REST
- nostr_relay
  - 8080 -> WS
- thunderhub
  - 3000 -> HTTP

Access Thunderhub as a logged in user from:
`http://localhost:3000/sso?token=1`

# Debugging Docker logs
```sh
docker compose logs bitcoin -f
docker compose logs mostro_lnd -f
docker compose logs nostr_relay -f
docker compose logs mostro -f
```
