import json, time, uuid

# Swift's default Date encoding counts seconds from 2001-01-01, not 1970.
now = time.time() - 978307200
DAY, HOUR = 86400, 3600
midnight = time.mktime(time.localtime()[:3] + (0, 0, 0, 0, 0, -1)) - 978307200
hours = [8, 8, 13, 15, 8, 10, 18, 21]
new = lambda **kw: {"id": str(uuid.uuid4()).upper(), **kw}
triggers = ["Café", "Après repas", "Stress", "Café", "Pause", "Stress", "Café", "Ennui"]

print(json.dumps({
    "onboarded": True,
    "quitDate": now - 23 * DAY,
    "plan": [new(mg=mg, days=28) for mg in (21, 14, 7)],
    "patchHour": 8, "patchMinute": 0, "tabletCap": 12, "cigsPerDay": 15, "weeklySpend": 60,
    "patches": [new(date=now - 2 * HOUR, site="Bras gauche")],
    "tablets": [now - 5 * HOUR, now - 150 * 60],
    "cravings": [new(date=midnight - (d + 1) * DAY + hours[d % len(hours)] * HOUR + d * 120, intensity=1 + (d * 3) % 5,
                     trigger=triggers[d % len(triggers)]) for d in range(16)],
    "slips": [],
    "cashOuts": [new(date=midnight - DAY + 19 * HOUR, amount=40, note="Resto")],
}, ensure_ascii=False))
