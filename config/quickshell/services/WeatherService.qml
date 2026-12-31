pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    // Coordinates loaded dynamically from Kova Studio (ShellState -> state.json)
    readonly property string city: ShellState.weatherCity || "Gorzów Wlkp."
    readonly property real latitude: (ShellState.weatherLat !== undefined && ShellState.weatherLat !== null && isFinite(Number(ShellState.weatherLat))) ? Number(ShellState.weatherLat) : 52.7325
    readonly property real longitude: (ShellState.weatherLon !== undefined && ShellState.weatherLon !== null && isFinite(Number(ShellState.weatherLon))) ? Number(ShellState.weatherLon) : 15.2369

    property bool loaded: false
    property bool loading: false
    property int retryAttempt: 0
    property int weatherCode: -1
    property string tempC: "--"
    property string feelsLikeC: "--"
    readonly property string description: loaded
        ? I18n.weatherDesc(weatherCode)
        : (loading || retryAttempt < 4 ? I18n.t("loadingWeather") : I18n.t("updOffline"))
    property string humidity: "--"
    property string windKmh: "--"
    property string rainPct: "0"
    property string pressureHpa: "--"
    property string uvIndex: "--"
    property real uvIndexVal: 0.0
    property int moonTick: 0
    property string icon: "󰖐"

    // Pure astronomical Moon Phase calculation (synodic month 29.53058867d — 0 network calls, 0% CPU)
    readonly property var moonInfo: {
        const _t = moonTick;
        const synodic = 29.53058867;
        const knownNewMoonMs = Date.UTC(2000, 0, 6, 18, 14, 0);
        const daysSince = (Date.now() - knownNewMoonMs) / 86400000.0;
        let phase = (daysSince % synodic) / synodic;
        if (phase < 0) phase += 1.0;
        const illumPct = Math.round(((1.0 - Math.cos(phase * Math.PI * 2.0)) * 0.5) * 100);
        const idx = Math.floor((phase * 8.0) + 0.5) % 8;
        const icons = ["󰽤", "󰽧", "󰽡", "󰽨", "󰽢", "󰽦", "󰽣", "󰽥"];
        const keys = ["moonNew", "moonWaxCres", "moonFirstQ", "moonWaxGib", "moonFull", "moonWanGib", "moonLastQ", "moonWanCres"];
        return {
            phase: phase,
            illumPct: illumPct,
            icon: icons[idx] || "󰽢",
            phaseKey: keys[idx] || "moonFull"
        };
    }
    property bool isDayNow: true
    property string sunriseStr: "06:30"
    property string sunsetStr: "19:30"
    property real solarProgress: 0.5
    property int currentSlotIndex: 4
    property var forecastDays: []

    onLatitudeChanged: refreshDebounce.restart()
    onLongitudeChanged: refreshDebounce.restart()

    Timer {
        id: refreshDebounce
        interval: 120
        repeat: false
        onTriggered: root.refresh()
    }

    Timer {
        id: retryTimer
        interval: root.retryAttempt <= 1 ? 15000 : 45000
        repeat: false
        onTriggered: {
            if (!root.loaded) root.refresh();
        }
    }

    function iconForWmo(code, isDay) {
        switch (code) {
            case 0:  return isDay ? "󰖙" : "󰖔";
            case 1:  return isDay ? "󰖕" : "󰖔";
            case 2:  return "󰖕";
            case 3:  return "󰖐";
            case 45:
            case 48: return "󰖑";
            case 51: case 53: case 55: case 56: case 57:
            case 61: case 63: case 80: case 81: return "󰖗";
            case 65: case 66: case 67: case 82: return "󰖖";
            case 71: case 73: case 75: case 77: case 85: case 86: return "󰖘";
            case 95: case 96: case 99: return "󰖓";
            default: return "󰖐";
        }
    }

    function extractHHMM(isoStr, fallback) {
        if (!isoStr || typeof isoStr !== "string") return fallback;
        const tIdx = isoStr.indexOf("T");
        if (tIdx >= 0 && isoStr.length >= tIdx + 6) {
            return isoStr.slice(tIdx + 1, tIdx + 6);
        }
        return fallback;
    }

    function hhmmToMinutes(hhmm, fallbackMin) {
        if (!hhmm || hhmm.indexOf(":") < 0) return fallbackMin;
        const parts = hhmm.split(":");
        const h = parseInt(parts[0], 10);
        const m = parseInt(parts[1], 10);
        if (isNaN(h) || isNaN(m)) return fallbackMin;
        return h * 60 + m;
    }

    function computeSolarProgress(srStr, ssStr, isDay) {
        const now = new Date();
        const nowMin = now.getHours() * 60 + now.getMinutes();
        const srMin = hhmmToMinutes(srStr, 390);
        const ssMin = hhmmToMinutes(ssStr, 1170);
        if (isDay && ssMin > srMin) {
            return Math.max(0.0, Math.min(1.0, (nowMin - srMin) / (ssMin - srMin)));
        }
        // Night arc progress (from sunset through midnight to sunrise)
        const nightSpan = (1440 - ssMin) + srMin;
        if (nightSpan <= 0) return 0.5;
        const elapsed = nowMin >= ssMin ? (nowMin - ssMin) : ((1440 - ssMin) + nowMin);
        return Math.max(0.0, Math.min(1.0, elapsed / nightSpan));
    }

    function dayShortName(dateIso) {
        if (!dateIso || typeof dateIso !== "string") return "";
        const p = dateIso.split("-");
        if (p.length !== 3) return dateIso;
        const dt = new Date(parseInt(p[0], 10), parseInt(p[1], 10) - 1, parseInt(p[2], 10));
        const wd = I18n.weekdays;
        // JS getDay(): 0=Sun..6=Sat -> I18n.weekdays: 0=Mon..6=Sun
        const idx = (dt.getDay() + 6) % 7;
        return (wd && wd.length === 7) ? wd[idx] : Qt.formatDate(dt, "ddd");
    }

    function parsePayload(rawText) {
        if (!rawText || rawText.trim().length === 0) return;
        try {
            const obj = JSON.parse(rawText);
            const cur = obj.current;
            const daily = obj.daily;
            const hourly = obj.hourly;
            const now = new Date();
            root.currentSlotIndex = Math.max(0, Math.min(7, Math.floor(now.getHours() / 3)));

            if (cur) {
                root.tempC = String(Math.round(cur.temperature_2m));
                root.feelsLikeC = String(Math.round(cur.apparent_temperature));
                root.humidity = String(Math.round(cur.relative_humidity_2m));
                root.windKmh = String(Math.round(cur.wind_speed_10m));
                root.rainPct = cur.precipitation_probability !== undefined && cur.precipitation_probability !== null
                    ? String(Math.round(cur.precipitation_probability))
                    : "0";
                root.pressureHpa = (cur.surface_pressure !== undefined && cur.surface_pressure !== null && isFinite(Number(cur.surface_pressure)))
                    ? String(Math.round(Number(cur.surface_pressure)))
                    : "--";
                root.weatherCode = cur.weather_code;
                root.isDayNow = (cur.is_day === 1);
                root.icon = root.iconForWmo(cur.weather_code, root.isDayNow);
                root.moonTick += 1;
                root.loaded = true;
            }

            // Build 5-day forecast + 8 three-hour checkpoints (00, 03, 06, 09, 12, 15, 18, 21) per day
            if (daily && Array.isArray(daily.time)) {
                const daysOut = [];
                const hTimes = (hourly && Array.isArray(hourly.time)) ? hourly.time : [];
                const hMap = Object.create(null);
                for (let hi = 0; hi < hTimes.length; hi++) {
                    hMap[hTimes[hi]] = hi;
                }

                const dayCount = Math.min(5, daily.time.length);
                for (let d = 0; d < dayCount; d++) {
                    const dIso = daily.time[d];
                    const sr = extractHHMM(daily.sunrise ? daily.sunrise[d] : "", "06:30");
                    const ss = extractHHMM(daily.sunset ? daily.sunset[d] : "", "19:30");
                    if (d === 0) {
                        root.sunriseStr = sr;
                        root.sunsetStr = ss;
                        root.solarProgress = root.computeSolarProgress(sr, ss, root.isDayNow);
                    }

                    const slots = [];
                    for (let s = 0; s < 8; s++) {
                        const hr = s * 3;
                        const hrPad = (hr < 10 ? "0" : "") + hr;
                        const key = dIso + "T" + hrPad + ":00";
                        const idx = hMap[key];
                        if (idx !== undefined && hourly) {
                            const tVal = hourly.temperature_2m ? Number(hourly.temperature_2m[idx]) : NaN;
                            const fVal = hourly.apparent_temperature ? Number(hourly.apparent_temperature[idx]) : NaN;
                            const humVal = hourly.relative_humidity_2m ? Number(hourly.relative_humidity_2m[idx]) : NaN;
                            const rainVal = Number(hourly.precipitation_probability ? hourly.precipitation_probability[idx] : 0);
                            const windVal = hourly.wind_speed_10m ? Number(hourly.wind_speed_10m[idx]) : NaN;
                            const uvVal = hourly.uv_index ? Number(hourly.uv_index[idx]) : NaN;
                            const wCode = hourly.weather_code ? Number(hourly.weather_code[idx]) : NaN;
                            const dayFlag = hourly.is_day ? (hourly.is_day[idx] === 1) : (hr >= 6 && hr < 20);
                            slots.push({
                                slotIndex: s,
                                hour: hr,
                                timeLabel: hrPad + ":00",
                                temp: isNaN(tVal) ? 0 : tVal,
                                tempStr: isNaN(tVal) ? "--" : (Math.round(tVal) + "°"),
                                feelsStr: isNaN(fVal) ? "--" : String(Math.round(fVal)),
                                humidityStr: isNaN(humVal) ? "--" : String(Math.round(humVal)),
                                rainStr: isNaN(rainVal) ? "0" : String(Math.round(rainVal)),
                                windStr: isNaN(windVal) ? "--" : String(Math.round(windVal)),
                                uvVal: isNaN(uvVal) ? 0 : uvVal,
                                uvStr: isNaN(uvVal) ? "--" : (uvVal >= 10 ? String(Math.round(uvVal)) : uvVal.toFixed(1)),
                                code: isNaN(wCode) ? 0 : wCode,
                                isDay: dayFlag,
                                icon: root.iconForWmo(isNaN(wCode) ? 0 : wCode, dayFlag)
                            });
                        }
                    }

                    const dCode = daily.weather_code ? Number(daily.weather_code[d]) : 0;
                    const tMax = daily.temperature_2m_max ? Math.round(Number(daily.temperature_2m_max[d])) : 0;
                    const tMin = daily.temperature_2m_min ? Math.round(Number(daily.temperature_2m_min[d])) : 0;
                    const rMax = daily.precipitation_probability_max ? Math.round(Number(daily.precipitation_probability_max[d])) : 0;
                    const uvMaxVal = daily.uv_index_max ? Number(daily.uv_index_max[d]) : NaN;

                    if (d === 0) {
                        const curHrPad = (now.getHours() < 10 ? "0" : "") + now.getHours();
                        const curHrIdx = hMap[dIso + "T" + curHrPad + ":00"];
                        const liveUv = (curHrIdx !== undefined && hourly && hourly.uv_index) ? Number(hourly.uv_index[curHrIdx]) : uvMaxVal;
                        if (isFinite(liveUv)) {
                            root.uvIndexVal = liveUv;
                            root.uvIndex = liveUv >= 10 ? String(Math.round(liveUv)) : liveUv.toFixed(1);
                        } else {
                            root.uvIndexVal = 0.0;
                            root.uvIndex = "--";
                        }
                    }

                    daysOut.push({
                        index: d,
                        dateIso: dIso,
                        isToday: d === 0,
                        code: isNaN(dCode) ? 0 : dCode,
                        icon: root.iconForWmo(isNaN(dCode) ? 0 : dCode, true),
                        tempMax: isNaN(tMax) ? 0 : tMax,
                        tempMin: isNaN(tMin) ? 0 : tMin,
                        rainMaxPct: isNaN(rMax) ? 0 : rMax,
                        uvMax: isNaN(uvMaxVal) ? 0 : uvMaxVal,
                        sunrise: sr,
                        sunset: ss,
                        slots: slots
                    });
                }
                root.forecastDays = daysOut;
            }
        } catch (e) {}
    }

    function refresh() {
        refreshDebounce.stop();
        if (weatherProc.running) weatherProc.running = false;
        loading = true;
        weatherProc.command = [
            "curl", "-fsSL", "--max-time", "8",
            "https://api.open-meteo.com/v1/forecast?latitude=" + root.latitude +
            "&longitude=" + root.longitude +
            "&current=temperature_2m,apparent_temperature,relative_humidity_2m,weather_code,wind_speed_10m,precipitation_probability,surface_pressure,is_day" +
            "&hourly=temperature_2m,apparent_temperature,relative_humidity_2m,precipitation_probability,weather_code,wind_speed_10m,uv_index,is_day" +
            "&daily=weather_code,temperature_2m_max,temperature_2m_min,sunrise,sunset,precipitation_probability_max,uv_index_max" +
            "&forecast_days=5&timezone=auto"
        ];
        weatherProc.running = true;
    }

    // Auto-refresh once immediately when network reconnects after an offline boot
    Connections {
        target: NetworkService
        function onWifiSsidChanged() {
            if (!root.loaded && !root.loading && NetworkService.wifiSsid.length > 0) {
                root.retryAttempt = 0;
                root.refresh();
            }
        }
        function onEthernetChanged() {
            if (!root.loaded && !root.loading && NetworkService.ethernet) {
                root.retryAttempt = 0;
                root.refresh();
            }
        }
    }

    Timer {
        interval: 900000 // Every 15 minutes
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refresh()
    }

    Process {
        id: weatherProc
        stdout: StdioCollector {
            id: weatherCollector
            waitForEnd: true
            onStreamFinished: {
                root.loading = false;
                const payload = String(weatherCollector.text || "");
                root.parsePayload(payload);
                if (root.loaded) {
                    root.retryAttempt = 0;
                    retryTimer.stop();
                } else if (root.retryAttempt < 4) {
                    root.retryAttempt += 1;
                    retryTimer.restart();
                }
            }
        }
        onRunningChanged: {
            if (!running) root.loading = false;
        }
    }
}
