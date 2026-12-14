pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    // Współrzędne pobierane dynamicznie z Ustawień Vitrum (ShellState -> state.json)
    readonly property string city: ShellState.weatherCity || "Gorzów Wlkp."
    readonly property real latitude: ShellState.weatherLat || 52.7325
    readonly property real longitude: ShellState.weatherLon || 15.2369

    property bool loaded: false
    property int weatherCode: -1
    property string tempC: "--"
    property string feelsLikeC: "--"
    readonly property string description: loaded ? I18n.weatherDesc(weatherCode) : I18n.t("loadingWeather")
    property string humidity: "--"
    property string windKmh: "--"
    property string icon: "󰖐"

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

    function refresh() {
        if (!weatherProc.running) weatherProc.running = true;
    }

    Timer {
        interval: 900000 // Co 15 minut
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refresh()
    }

    Process {
        id: weatherProc
        command: [
            "curl", "-fsSL", "--max-time", "6",
            "https://api.open-meteo.com/v1/forecast?latitude=" + root.latitude +
            "&longitude=" + root.longitude +
            "&current=temperature_2m,apparent_temperature,relative_humidity_2m,weather_code,wind_speed_10m,is_day&timezone=Europe%2FWarsaw"
        ]
        stdout: SplitParser {
            splitMarker: ""
            onRead: data => {
                if (!data || data.trim().length === 0) return;
                try {
                    const obj = JSON.parse(data);
                    const cur = obj.current;
                    if (cur) {
                        root.tempC = String(Math.round(cur.temperature_2m));
                        root.feelsLikeC = String(Math.round(cur.apparent_temperature));
                        root.humidity = String(Math.round(cur.relative_humidity_2m));
                        root.windKmh = String(Math.round(cur.wind_speed_10m));
                        root.weatherCode = cur.weather_code;
                        root.icon = root.iconForWmo(cur.weather_code, cur.is_day === 1);
                        root.loaded = true;
                    }
                } catch (e) {}
            }
        }
    }
}
