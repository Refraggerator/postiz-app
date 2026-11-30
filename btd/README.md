# Beyond the Decks: Postiz deployment

Branch `instagram-unified-login` = official Postiz `main` + one reviewed commit
(Instagram via Meta Unified Login, from gitroomhq/postiz-app#2404) + this folder
and `.github/workflows/btd-build-deploy.yml`.

## How a deploy works

1. Push to `instagram-unified-login` (or run the workflow manually).
2. GitHub Actions builds an arm64 image on `ubuntu-24.04-arm` and pushes
   `ghcr.io/refraggerator/postiz-app:btd` (+ `:btd-<sha>` for rollbacks).
3. The deploy job connects with `DEPLOY_SSH_KEY`. On the server that key may
   only run `/home/ubuntu/postiz/deploy.sh` (forced command), which pulls the
   image, restarts the stack and checks `http://127.0.0.1:5000/`.

Nothing is built on the server: the build needs several GB of RAM and the
host also runs Minecraft and Nightbreach.

## Server layout (`/home/ubuntu/postiz`)

| File | Source |
|---|---|
| `docker-compose.yml` | `btd/docker-compose.yml` |
| `deploy.sh` | `btd/deploy.sh` |
| `dynamicconfig/` | `dynamicconfig/` (Temporal) |
| `.env` | from `btd/env.template`, random values generated on the server, `chmod 600`, **never committed** |

Nginx: `/etc/nginx/sites-available/postiz.beyondthedecks.de` from
`btd/nginx-postiz.beyondthedecks.de.conf`, SSL via Certbot. All containers
listen on `127.0.0.1` only.

Deploy key line in `~/.ssh/authorized_keys`:

```
command="/home/ubuntu/postiz/deploy.sh",no-port-forwarding,no-X11-forwarding,no-agent-forwarding,no-pty ssh-ed25519 AAAA... github-actions-postiz-deploy
```

## Updating to a new Postiz version

```bash
git fetch upstream
git switch instagram-unified-login
git rebase upstream/main   # replays the Instagram commit + btd files
git push --force-with-lease
```

Once Postiz supports Unified Login itself (gitroomhq/postiz-app#2350), drop the
Instagram commit and keep only `btd/` and the workflow.

## Rollback

On the server: set `image: ghcr.io/refraggerator/postiz-app:btd-<sha>` in
`docker-compose.yml`, then `docker compose up -d`.
