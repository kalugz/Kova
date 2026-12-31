pragma Singleton
import QtQuick

// Kova Local PL & EN Calendar Holidays Service (100% offline, 0 processes, 0 timers, 0 KB idle overhead)
// Uses exact Gregorian Meeus/Jones/Butcher Easter algorithm for movable holidays.
QtObject {
    id: root

    // Returns JS Date (local midnight) for Gregorian Easter Sunday of `year`
    function easterDate(year) {
        const a = year % 19;
        const b = Math.floor(year / 100);
        const c = year % 100;
        const d = Math.floor(b / 4);
        const e = b % 4;
        const f = Math.floor((b + 8) / 25);
        const g = Math.floor((b - f + 1) / 3);
        const h = (19 * a + b - d - g + 15) % 30;
        const i = Math.floor(c / 4);
        const k = c % 4;
        const l = (32 + 2 * e + 2 * i - h - k) % 7;
        const m = Math.floor((a + 11 * h + 22 * l) / 451);
        const month = Math.floor((h + l - 7 * m + 114) / 31); // 3=Mar, 4=Apr
        const day = ((h + l - 7 * m + 114) % 31) + 1;
        return new Date(year, month - 1, day);
    }

    function addDays(baseDate, offsetDays) {
        return new Date(baseDate.getFullYear(), baseDate.getMonth(), baseDate.getDate() + offsetDays);
    }

    // 1-indexed nth weekday (weekday: 0=Sun..6=Sat, month0: 0..11)
    function nthWeekday(year, month0, weekday, n) {
        const firstDow = new Date(year, month0, 1).getDay();
        const delta = (weekday - firstDow + 7) % 7;
        return 1 + delta + (n - 1) * 7;
    }

    function lastWeekday(year, month0, weekday) {
        const lastDay = new Date(year, month0 + 1, 0).getDate();
        const lastDow = new Date(year, month0, lastDay).getDay();
        const delta = (lastDow - weekday + 7) % 7;
        return lastDay - delta;
    }

    // Returns map { [dayInt]: { day, name, publicHoliday } } for (year, month0 0..11)
    function holidaysForMonth(year, month0, langCode) {
        const lang = String(langCode || ShellState.lang || "en").toLowerCase();
        const out = {};
        function put(m0, d, name, pub) {
            if (m0 !== month0) return;
            if (!out[d] || pub) {
                out[d] = { day: d, name: name, publicHoliday: !!pub };
            }
        }
        function putDate(dt, name, pub) {
            if (dt.getFullYear() === year && dt.getMonth() === month0) {
                put(dt.getMonth(), dt.getDate(), name, pub);
            }
        }

        const easter = easterDate(year);

        if (lang === "pl") {
            // Statutory Polish public holidays + widely celebrated days
            put(0,  1,  "Nowy Rok", true);
            put(0,  6,  "Trzech Króli", true);
            put(0,  21, "Dzień Babci", false);
            put(0,  22, "Dzień Dziadka", false);
            put(1,  14, "Walentynki", false);
            put(2,  8,  "Dzień Kobiet", false);
            put(4,  1,  "Święto Pracy", true);
            put(4,  2,  "Dzień Flagi RP", false);
            put(4,  3,  "Konstytucja 3 Maja", true);
            put(4,  26, "Dzień Matki", false);
            put(5,  1,  "Dzień Dziecka", false);
            put(5,  23, "Dzień Ojca", false);
            put(7,  15, "Wniebowzięcie / Wojsko Polskie", true);
            put(9,  31, "Halloween", false);
            put(10, 1,  "Wszystkich Świętych", true);
            put(10, 11, "Święto Niepodległości", true);
            put(11, 6,  "Mikołajki", false);
            put(11, 24, "Wigilia Bożego Narodzenia", true);
            put(11, 25, "Boże Narodzenie (I dzień)", true);
            put(11, 26, "Boże Narodzenie (II dzień)", true);
            put(11, 31, "Sylwester", false);

            // Movable Polish holidays
            putDate(addDays(easter, -52), "Tłusty Czwartek", false);
            putDate(easter,               "Wielkanoc", true);
            putDate(addDays(easter, 1),   "Poniedziałek Wielkanocny", true);
            putDate(addDays(easter, 49),  "Zielone Świątki", true);
            putDate(addDays(easter, 60),  "Boże Ciało", true);
        } else {
            // International / English holidays
            put(0,  1,  "New Year's Day", true);
            put(0,  nthWeekday(year, 0, 1, 3), "MLK Jr. Day", true);
            put(1,  14, "Valentine's Day", false);
            put(2,  17, "St. Patrick's Day", false);
            put(3,  22, "Earth Day", false);
            put(4,  nthWeekday(year, 4, 0, 2), "Mother's Day", false);
            put(4,  lastWeekday(year, 4, 1),   "Memorial Day", true);
            put(5,  19, "Juneteenth", true);
            put(5,  nthWeekday(year, 5, 0, 3), "Father's Day", false);
            put(6,  4,  "Independence Day", true);
            put(8,  nthWeekday(year, 8, 1, 1), "Labor Day", true);
            put(9,  31, "Halloween", false);
            put(10, 11, "Veterans Day", true);
            put(10, nthWeekday(year, 10, 4, 4), "Thanksgiving", true);
            put(11, 24, "Christmas Eve", false);
            put(11, 25, "Christmas Day", true);
            put(11, 31, "New Year's Eve", false);

            // Movable Christian/International holidays
            putDate(addDays(easter, -2), "Good Friday", false);
            putDate(easter,              "Easter Sunday", true);
        }

        return out;
    }

    function monthHolidayList(year, month0, langCode) {
        const map = holidaysForMonth(year, month0, langCode);
        const days = Object.keys(map).map(k => parseInt(k, 10)).sort((a, b) => a - b);
        const list = [];
        for (let i = 0; i < days.length; i++) {
            list.push(map[days[i]]);
        }
        return list;
    }

    function nextHolidayInMonth(year, month0, langCode) {
        const list = monthHolidayList(year, month0, langCode);
        if (list.length === 0) return null;
        const now = new Date();
        const isCurrentMonth = (now.getFullYear() === year && now.getMonth() === month0);
        const todayD = isCurrentMonth ? now.getDate() : 1;
        for (let i = 0; i < list.length; i++) {
            if (list[i].day >= todayD) return list[i];
        }
        return list[list.length - 1];
    }
}
