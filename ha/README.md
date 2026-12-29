# Home Assistant (the hub)

Runs on an always-on box: Raspberry Pi, mini-PC, or any spare Linux machine
with Docker. The app talks to this over the LAN.

## Start it

```bash
cd ha
docker compose up -d
```

First run takes a few minutes (onboarding wizard at
`http://<box-ip>:8123` — `homeassistant.local:8123` if mDNS works on your LAN).

## One-time setup

1. **Onboarding** — create the HA user (this is the *hub* account, separate
   from any Apple ID).
2. **Add integrations** for each device (Settings → Devices & services →
   Add integration). Search by brand; the popular ones all exist:
   - Robot vacuum: *Roborock*, *Dreame*, *Ecovacs*, *Xiaomi Miocloud*…
   - Washer: *Miele!@ home*, *Home Connect* (Bosch/Siemens), *LG ThinQ*,
     *SmartThings* (Samsung)…
   - Heating: *tado°*, *Netatmo*, *Hive*, *Boiler Control* (Worcester/Baxi
     eBUS)…
   > Exact brands/models still TBC — the app is entity-driven, so **any**
   > integration works without app changes.
3. **Create a long-lived access token:**
   profile (bottom-left) → **Security** → **Long-lived access tokens** →
   *Create Token* → copy it.
4. **App:** paste the hub URL + token into the app's Connect screen.

## Notes

- `network_mode: host` is required for discovery/mDNS — on Docker Desktop
  for Windows, host networking works but test it; if entities don't appear,
  switch to `ports: ["8123:8123"]` and use the box's IP.
- The app needs to reach the hub: same Wi-Fi, or WireGuard/Tailscale when
  out of the house.
- Everything lives in `ha/config/` (gitignored) — back that folder up.
- Bonus: HA can also expose devices to **Apple Home** (HomeKit Bridge
  integration), so you get zero-code control on day one, before the app
  even exists.