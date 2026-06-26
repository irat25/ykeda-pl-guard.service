# Ykeda PL Guard Service

Ykeda PL Guard is a small HiveOS service for NVIDIA rigs with a Ykeda Fan Controller. It adjusts GPU power limit (PL) using the average speed of external case fans, so the rig can mine harder while keeping case fans near a target percentage.

Коротко: сервис стремится держать средние обороты корпусных вентиляторов около заданной цели, например `65%`. Если корпусные кулеры ниже цели, PL плавно поднимается. Если кулеры выше цели, PL снижается. Так ферма не работает слишком холодно с потерей доходности, но и не даёт кулерам резко улетать вверх.

## One-command install

Run on the HiveOS rig:

```bash
curl -fsSL https://raw.githubusercontent.com/irat25/ykeda-pl-guard.service/main/install.sh | sudo bash
```

With custom defaults:

```bash
curl -fsSL https://raw.githubusercontent.com/irat25/ykeda-pl-guard.service/main/install.sh | sudo FAN_MAX=65 PL_MIN=120 PL_MAX=170 bash
```

## Requirements

- HiveOS
- NVIDIA GPUs with `nvidia-smi`
- Ykeda Fan Controller at `/hive/opt/ykeda/ykeda_autofan`
- root or passwordless sudo on the rig

## Default Profile

The default profile targets about 65% average external fan speed:

- below about 64%: slowly raise PL by 2 W
- around 64-65%: hold PL
- above 65%: lower PL by 5 W
- above 75%: lower PL urgently
- after each PL change: wait about 30 seconds before another normal change

```bash
sudo ykeda-pl-guard set \
  enabled=1 \
  pl_min=120 \
  pl_max=170 \
  fan_max=65 \
  hysteresis=1 \
  step_down=5 \
  step_up=2 \
  up_hold=3 \
  settle=3 \
  panic_fan=75 \
  min_valid_fan=20 \
  interval=10
sudo systemctl restart ykeda-pl-guard.service
```

## Commands

Show current config, last action, external fan average, and GPU PL:

```bash
sudo ykeda-pl-guard status
```

Enable or disable automatic PL control:

```bash
sudo ykeda-pl-guard enable
sudo ykeda-pl-guard disable
```

Change only the case fan target:

```bash
sudo ykeda-pl-guard set fan_max=65
```

Change PL range:

```bash
sudo ykeda-pl-guard set pl_min=120 pl_max=170
```

Restart the service:

```bash
sudo systemctl restart ykeda-pl-guard.service
```

Follow logs:

```bash
sudo tail -f /var/log/ykeda-pl-guard.log
```

## Manual install

Copy this directory to the rig, then run:

```bash
cd ykeda-pl-guard.service
sudo bash install.sh
```

The installer places files here:

```text
/hive/opt/ykeda/ykeda_pl_guard
/etc/systemd/system/ykeda-pl-guard.service
/usr/local/bin/ykeda-pl-guard
/hive-config/ykeda_pl_guard.conf
```

## How It Works

The service reads Ykeda case fan data from HiveOS agent stats in `/run/hive/last_stat.json`. If those stats are missing or stale, it can fall back to `/hive/opt/ykeda/ykeda_autofan --get_json`.

It writes runtime status to:

```text
/run/hive/ykeda_pl_guard.state
/run/hive/ykeda_pl_guard.json
```

It stores persistent settings in:

```text
/hive-config/ykeda_pl_guard.conf
```

## Tuning

Useful knobs:

- `pl_min`: minimum PL in watts
- `pl_max`: maximum PL in watts
- `fan_max`: target external case fan limit, percent
- `hysteresis`: lower side of the hold band; `fan_max=65 hysteresis=1` raises PL only below about 64%
- `step_up`: watts to add when cooling has spare room
- `step_down`: watts to remove when fans are above target
- `up_hold`: number of cool cycles before raising PL
- `settle`: cycles to wait after each PL change
- `panic_fan`: fan percent where the service skips settle wait and lowers PL immediately
- `interval`: check interval in seconds

For smoother behavior, keep `step_up` small and `settle` at `3` or higher.