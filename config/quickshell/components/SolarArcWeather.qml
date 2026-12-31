import QtQuick
import QtQuick.Layouts
import "../services"

Item {
    id: wxRoot

    // Kova Solar Arc Weather — Original Material 3 Expressive Celestial Weather Dome
    // Zero idle GPU: Canvas repaints strictly on day/slot/theme/data change (no frame loops).
    property int selectedDayIndex: 0
    property int scrubbedSlotIndex: -1 // -1 = Live (on Today) or Noon preview (on future days)

    readonly property var days: WeatherService.forecastDays || []
    readonly property var activeDay: (days.length > 0 && selectedDayIndex >= 0 && selectedDayIndex < days.length)
        ? days[selectedDayIndex]
        : null
    readonly property var activeSlots: (activeDay && Array.isArray(activeDay.slots)) ? activeDay.slots : []

    readonly property bool isLiveNow: selectedDayIndex === 0 && scrubbedSlotIndex < 0
    readonly property int effectiveSlotIdx: {
        if (scrubbedSlotIndex >= 0 && scrubbedSlotIndex < activeSlots.length) return scrubbedSlotIndex;
        if (selectedDayIndex === 0) return Math.max(0, Math.min(activeSlots.length - 1, WeatherService.currentSlotIndex));
        return Math.min(4, Math.max(0, activeSlots.length - 1)); // 12:00 noon for future days
    }
    readonly property var activeSlot: (activeSlots.length > 0 && effectiveSlotIdx >= 0 && effectiveSlotIdx < activeSlots.length)
        ? activeSlots[effectiveSlotIdx]
        : null

    readonly property string heroIcon: isLiveNow ? WeatherService.icon : (activeSlot ? activeSlot.icon : WeatherService.icon)
    readonly property string heroTemp: isLiveNow
        ? (WeatherService.tempC + "°C")
        : (activeSlot ? (Math.round(activeSlot.temp) + "°C") : (WeatherService.tempC + "°C"))
    readonly property string heroDesc: isLiveNow
        ? WeatherService.description
        : (activeSlot ? I18n.weatherDesc(activeSlot.code) : WeatherService.description)
    readonly property string heroFeels: isLiveNow ? WeatherService.feelsLikeC : (activeSlot ? activeSlot.feelsStr : WeatherService.feelsLikeC)
    readonly property string heroRain: isLiveNow ? WeatherService.rainPct : (activeSlot ? activeSlot.rainStr : WeatherService.rainPct)
    readonly property string heroWind: isLiveNow ? WeatherService.windKmh : (activeSlot ? activeSlot.windStr : WeatherService.windKmh)
    readonly property string heroHum: isLiveNow ? WeatherService.humidity : (activeSlot ? activeSlot.humidityStr : WeatherService.humidity)
    readonly property string heroUv: isLiveNow ? WeatherService.uvIndex : (activeSlot && activeSlot.uvStr ? activeSlot.uvStr : WeatherService.uvIndex)
    readonly property real heroUvVal: isLiveNow ? WeatherService.uvIndexVal : (activeSlot && activeSlot.uvVal !== undefined ? activeSlot.uvVal : WeatherService.uvIndexVal)
    readonly property bool heroIsDay: isLiveNow ? WeatherService.isDayNow : (activeSlot ? activeSlot.isDay : true)
    readonly property int heroCode: isLiveNow ? WeatherService.weatherCode : (activeSlot ? activeSlot.code : 0)
    readonly property string activeSunrise: activeDay ? activeDay.sunrise : WeatherService.sunriseStr
    readonly property string activeSunset: activeDay ? activeDay.sunset : WeatherService.sunsetStr

    // Subtle atmospheric accent mood blended with Material You palette
    readonly property color moodColor: {
        if (!heroIsDay) return Theme.primary;
        if (heroCode >= 51 && heroCode <= 82) return Theme.secondary;
        if (heroCode >= 95) return Theme.errorColor;
        return Theme.tertiary;
    }

    // Min/max temperature across the 8 checkpoints of the selected day (for curve normalization)
    readonly property real dayTempMin: {
        if (activeSlots.length === 0) return 0;
        let lo = activeSlots[0].temp;
        for (let i = 1; i < activeSlots.length; i++) if (activeSlots[i].temp < lo) lo = activeSlots[i].temp;
        return lo;
    }
    readonly property real dayTempMax: {
        if (activeSlots.length === 0) return 10;
        let hi = activeSlots[0].temp;
        for (let i = 1; i < activeSlots.length; i++) if (activeSlots[i].temp > hi) hi = activeSlots[i].temp;
        return hi;
    }

    function normalizedTemp(t) {
        const span = Math.max(2.0, dayTempMax - dayTempMin);
        return Math.max(0.0, Math.min(1.0, (t - dayTempMin) / span));
    }

    // Target celestial arc progress (0..1) — smooth for BOTH daytime solar arc & nighttime lunar arc
    readonly property real targetSolarProgress: {
        const srM = WeatherService.hhmmToMinutes(activeSunrise, 390);
        const ssM = WeatherService.hhmmToMinutes(activeSunset, 1170);
        let hMin = 0;
        if (isLiveNow) {
            const now = new Date();
            hMin = now.getHours() * 60 + now.getMinutes();
        } else if (activeSlot) {
            hMin = activeSlot.hour * 60;
        } else {
            return WeatherService.solarProgress;
        }
        if (hMin >= srM && hMin <= ssM && ssM > srM) {
            return Math.max(0.05, Math.min(0.95, (hMin - srM) / (ssM - srM)));
        }
        // Night arc progress (sunset -> midnight -> sunrise) so 18:00 / 21:00 / 00:00 / 03:00 / 06:00 glide smoothly!
        const nightSpan = (1440 - ssM) + srM;
        if (nightSpan <= 0) return 0.5;
        const elapsed = hMin >= ssM ? (hMin - ssM) : ((1440 - ssM) + hMin);
        return Math.max(0.05, Math.min(0.95, elapsed / nightSpan));
    }

    // Smooth animated celestial progress & temperature-wave bead (0% idle GPU: animates only on slot/day change)
    property real animatedSolarProgress: targetSolarProgress
    Behavior on animatedSolarProgress {
        NumberAnimation { duration: ShellState.animMs(360); easing.type: Easing.OutCubic }
    }
    onAnimatedSolarProgressChanged: triggerPaint()

    property real animatedDayFactor: heroIsDay ? 1.0 : 0.0
    Behavior on animatedDayFactor {
        NumberAnimation { duration: ShellState.animMs(300); easing.type: Easing.OutCubic }
    }
    onAnimatedDayFactorChanged: triggerPaint()

    property real animatedSlotIndex: effectiveSlotIdx
    Behavior on animatedSlotIndex {
        NumberAnimation { duration: ShellState.animMs(240); easing.type: Easing.OutExpo }
    }
    onAnimatedSlotIndexChanged: triggerPaint()

    function triggerPaint() {
        if (solarCanvas.available) solarCanvas.requestPaint();
    }

    onSelectedDayIndexChanged: triggerPaint()
    onScrubbedSlotIndexChanged: triggerPaint()
    onActiveSlotsChanged: triggerPaint()
    onHeroIsDayChanged: triggerPaint()
    onMoodColorChanged: triggerPaint()

    Connections {
        target: WeatherService
        function onForecastDaysChanged() { wxRoot.triggerPaint(); }
        function onLoadedChanged() { wxRoot.triggerPaint(); }
    }
    Connections {
        target: Theme
        function onPrimaryChanged() { wxRoot.triggerPaint(); }
        function onIsDarkChanged() { wxRoot.triggerPaint(); }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 9

        // ── TOP STATUS STRIP: City + Active Time Badge + Now Reset + Refresh ──
        RowLayout {
            Layout.fillWidth: true
            spacing: 7

            Rectangle {
                implicitWidth: cityRow.implicitWidth + 16
                implicitHeight: 26
                radius: 13
                color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.14)

                RowLayout {
                    id: cityRow
                    anchors.centerIn: parent
                    spacing: 5
                    Text {
                        text: "󰍎"
                        font.family: Theme.fontIcon
                        font.pixelSize: 12
                        color: Theme.primary
                    }
                    Text {
                        text: WeatherService.city
                        font.family: Theme.fontUi
                        font.pixelSize: 11
                        font.weight: Font.DemiBold
                        color: Theme.primary
                    }
                }
            }

            Rectangle {
                implicitWidth: slotLbl.implicitWidth + 14
                implicitHeight: 26
                radius: 13
                color: Theme.tonalMid

                Text {
                    id: slotLbl
                    anchors.centerIn: parent
                    text: {
                        const dayStr = wxRoot.selectedDayIndex === 0
                            ? I18n.t("weatherToday")
                            : (wxRoot.activeDay ? WeatherService.dayShortName(wxRoot.activeDay.dateIso) : "");
                        if (wxRoot.isLiveNow) return dayStr + "  ·  " + I18n.t("weatherNow");
                        const tm = wxRoot.activeSlot ? wxRoot.activeSlot.timeLabel : "12:00";
                        return dayStr + "  ·  " + tm;
                    }
                    font.family: Theme.fontMono
                    font.pixelSize: 10
                    font.weight: Font.DemiBold
                    color: Theme.fgSurfaceVariant
                }
            }

            Item { Layout.fillWidth: true }

            // Quick "Now" snap-back pill when inspecting another day or scrubbing an hour
            Rectangle {
                visible: !wxRoot.isLiveNow
                implicitWidth: nowPillRow.implicitWidth + 14
                implicitHeight: 26
                radius: 13
                color: nowM.containsMouse ? Theme.primary : Theme.primaryContainer
                Behavior on color { ColorAnimation { duration: ShellState.animMs(110) } }

                RowLayout {
                    id: nowPillRow
                    anchors.centerIn: parent
                    spacing: 4
                    Text {
                        text: "󰥔"
                        font.family: Theme.fontIcon
                        font.pixelSize: 11
                        color: nowM.containsMouse ? Theme.contrastInk(Theme.primary) : Theme.fgPrimaryContainer
                    }
                    Text {
                        text: I18n.t("weatherNow")
                        font.family: Theme.fontUi
                        font.pixelSize: 10
                        font.weight: Font.Bold
                        color: nowM.containsMouse ? Theme.contrastInk(Theme.primary) : Theme.fgPrimaryContainer
                    }
                }
                MouseArea {
                    id: nowM
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        wxRoot.selectedDayIndex = 0;
                        wxRoot.scrubbedSlotIndex = -1;
                    }
                }
            }

            // Refresh button
            Rectangle {
                implicitWidth: 26
                implicitHeight: 26
                radius: 13
                color: refM.containsMouse ? Theme.tonalHover : Theme.tonalMid
                Behavior on color { ColorAnimation { duration: ShellState.animMs(100) } }

                Text {
                    anchors.centerIn: parent
                    text: "󰑐"
                    font.family: Theme.fontIcon
                    font.pixelSize: 13
                    color: WeatherService.loading ? Theme.primary : Theme.fgSurfaceVariant
                    rotation: WeatherService.loading ? 180 : 0
                    Behavior on rotation { NumberAnimation { duration: 420; easing.type: Easing.OutCubic } }
                }

                MouseArea {
                    id: refM
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: WeatherService.refresh()
                }
            }
        }

        // ── SCULPTURAL CELESTIAL HORIZON DOME (Solar Arc + Temp Wave + 8 Scrub Nodes) ──
        Rectangle {
            id: domeCard
            Layout.fillWidth: true
            Layout.fillHeight: true
            implicitHeight: 214
            radius: Theme.rLg
            color: Theme.tonalLow
            clip: true

            // Subtle atmospheric gradient wash behind the arc
            Rectangle {
                anchors.fill: parent
                radius: parent.radius
                gradient: Gradient {
                    GradientStop { position: 0.0; color: Qt.rgba(wxRoot.moodColor.r, wxRoot.moodColor.g, wxRoot.moodColor.b, Theme.isDark ? 0.16 : 0.11) }
                    GradientStop { position: 0.58; color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, Theme.isDark ? 0.05 : 0.03) }
                    GradientStop { position: 1.0; color: "transparent" }
                }
            }

            // 2D Canvas: Solar Horizon Parabolic Arc + Sun/Moon Orb + Smooth Cubic Temp Spline
            Canvas {
                id: solarCanvas
                anchors.fill: parent
                antialiasing: true
                renderStrategy: Canvas.Cooperative

                onWidthChanged: requestPaint()
                onHeightChanged: requestPaint()

                onPaint: {
                    const ctx = getContext("2d");
                    if (!ctx) return;
                    const W = width;
                    const H = height;
                    ctx.clearRect(0, 0, W, H);
                    if (W < 40 || H < 40) return;

                    const padX = 24;
                    const horizonY = H * 0.46;
                    const arcPeakY = 18;
                    const arcLeft = W * 0.45;
                    const arcRight = W - 20;
                    const arcSpan = Math.max(60, arcRight - arcLeft);

                    // 1. Subtle dashed celestial horizon line (right half under solar arc)
                    ctx.save();
                    ctx.beginPath();
                    ctx.setLineDash([3, 4]);
                    ctx.moveTo(arcLeft - 6, horizonY);
                    ctx.lineTo(arcRight + 6, horizonY);
                    ctx.strokeStyle = Qt.rgba(Theme.outline.r, Theme.outline.g, Theme.outline.b, 0.34).toString();
                    ctx.lineWidth = 1;
                    ctx.stroke();
                    ctx.restore();

                    // Use smoothly animated celestial progress 0..1 along the horizon arc
                    const prog = Math.max(0.04, Math.min(0.96, wxRoot.animatedSolarProgress));
                    const dayFac = Math.max(0.0, Math.min(1.0, wxRoot.animatedDayFactor));

                    // Helper for parabolic arc point at t in [0..1]
                    const arcPt = (t) => {
                        const x = arcLeft + t * arcSpan;
                        const lift = 4 * t * (1 - t); // 0 at ends, 1 at 0.5
                        const y = horizonY - lift * (horizonY - arcPeakY);
                        return { x: x, y: y };
                    };

                    // 2. Full faint solar/lunar arc track
                    ctx.save();
                    ctx.beginPath();
                    for (let i = 0; i <= 40; i++) {
                        const p = arcPt(i / 40);
                        if (i === 0) ctx.moveTo(p.x, p.y);
                        else ctx.lineTo(p.x, p.y);
                    }
                    ctx.strokeStyle = Qt.rgba(Theme.outline.r, Theme.outline.g, Theme.outline.b, 0.28).toString();
                    ctx.lineWidth = 1.6;
                    ctx.stroke();
                    ctx.restore();

                    // 3. Illuminated traveled arc segment + soft glow under traveled curve
                    ctx.save();
                    ctx.beginPath();
                    const steps = Math.max(4, Math.round(prog * 44));
                    for (let i = 0; i <= steps; i++) {
                        const t = (i / steps) * prog;
                        const p = arcPt(t);
                        if (i === 0) ctx.moveTo(p.x, p.y);
                        else ctx.lineTo(p.x, p.y);
                    }
                    ctx.strokeStyle = wxRoot.moodColor.toString();
                    ctx.lineWidth = 2.4;
                    ctx.lineCap = "round";
                    ctx.stroke();

                    // Soft dome fill beneath traveled arc
                    const orb = arcPt(prog);
                    ctx.lineTo(orb.x, horizonY);
                    ctx.lineTo(arcLeft, horizonY);
                    ctx.closePath();
                    const arcGrad = ctx.createLinearGradient(0, arcPeakY, 0, horizonY);
                    arcGrad.addColorStop(0.0, Qt.rgba(wxRoot.moodColor.r, wxRoot.moodColor.g, wxRoot.moodColor.b, 0.24).toString());
                    arcGrad.addColorStop(1.0, Qt.rgba(wxRoot.moodColor.r, wxRoot.moodColor.g, wxRoot.moodColor.b, 0.0).toString());
                    ctx.fillStyle = arcGrad;
                    ctx.fill();
                    ctx.restore();

                    // 4. Animated Sun (golden corona + rays) / Moon (crescent glow) riding the arc
                    ctx.save();
                    const haloR = 14 + dayFac * 4;
                    const halo = ctx.createRadialGradient(orb.x, orb.y, 1, orb.x, orb.y, haloR);
                    halo.addColorStop(0.0, Qt.rgba(wxRoot.moodColor.r, wxRoot.moodColor.g, wxRoot.moodColor.b, 0.68).toString());
                    halo.addColorStop(1.0, Qt.rgba(wxRoot.moodColor.r, wxRoot.moodColor.g, wxRoot.moodColor.b, 0.0).toString());
                    ctx.fillStyle = halo;
                    ctx.beginPath();
                    ctx.arc(orb.x, orb.y, haloR, 0, Math.PI * 2);
                    ctx.fill();

                    // Subtle rotating solar rays during daytime (rotation tied to prog so it turns as sun travels!)
                    if (dayFac > 0.08) {
                        ctx.save();
                        ctx.translate(orb.x, orb.y);
                        ctx.rotate(prog * Math.PI * 1.4);
                        ctx.strokeStyle = Qt.rgba(wxRoot.moodColor.r, wxRoot.moodColor.g, wxRoot.moodColor.b, 0.72 * dayFac).toString();
                        ctx.lineWidth = 1.4;
                        ctx.lineCap = "round";
                        for (let r = 0; r < 8; r++) {
                            const ang = (r / 8) * Math.PI * 2;
                            ctx.beginPath();
                            ctx.moveTo(Math.cos(ang) * 7.2, Math.sin(ang) * 7.2);
                            ctx.lineTo(Math.cos(ang) * (9.5 + 1.2 * dayFac), Math.sin(ang) * (9.5 + 1.2 * dayFac));
                            ctx.stroke();
                        }
                        ctx.restore();
                    }

                    // Core celestial disc
                    ctx.fillStyle = wxRoot.moodColor.toString();
                    ctx.beginPath();
                    ctx.arc(orb.x, orb.y, 5.2, 0, Math.PI * 2);
                    ctx.fill();

                    if (dayFac >= 0.5) {
                        // Bright sunlit core highlight
                        ctx.fillStyle = Theme.surface.toString();
                        ctx.beginPath();
                        ctx.arc(orb.x, orb.y, 2.0, 0, Math.PI * 2);
                        ctx.fill();
                    } else {
                        // Crisp night crescent cutout
                        const moonCut = (1.0 - dayFac * 2.0);
                        ctx.fillStyle = Theme.tonalLow.toString();
                        ctx.beginPath();
                        ctx.arc(orb.x + 2.5, orb.y - 1.6, 3.8 * moonCut, 0, Math.PI * 2);
                        ctx.fill();
                    }
                    ctx.restore();

                    // 5. Smooth 24-hour Temperature Wave Spline across all 8 checkpoints
                    const slots = wxRoot.activeSlots;
                    if (!slots || slots.length < 2) return;

                    const waveTop = H * 0.59;
                    const waveBot = H * 0.69;
                    const usableW = W - padX * 2;
                    const pts = [];
                    for (let i = 0; i < slots.length; i++) {
                        const x = padX + (usableW / (slots.length - 1)) * i;
                        const norm = wxRoot.normalizedTemp(slots[i].temp);
                        const y = waveBot - norm * (waveBot - waveTop);
                        pts.push({ x: x, y: y });
                    }

                    // Translucent area fill below wave
                    ctx.save();
                    ctx.beginPath();
                    ctx.moveTo(pts[0].x, pts[0].y);
                    for (let i = 0; i < pts.length - 1; i++) {
                        const cx = (pts[i].x + pts[i + 1].x) * 0.5;
                        ctx.bezierCurveTo(cx, pts[i].y, cx, pts[i + 1].y, pts[i + 1].x, pts[i + 1].y);
                    }
                    ctx.lineTo(pts[pts.length - 1].x, H);
                    ctx.lineTo(pts[0].x, H);
                    ctx.closePath();
                    const wGrad = ctx.createLinearGradient(0, waveTop, 0, H);
                    wGrad.addColorStop(0.0, Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, Theme.isDark ? 0.16 : 0.12).toString());
                    wGrad.addColorStop(1.0, Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.0).toString());
                    ctx.fillStyle = wGrad;
                    ctx.fill();

                    // Crisp temperature spline stroke
                    ctx.beginPath();
                    ctx.moveTo(pts[0].x, pts[0].y);
                    for (let i = 0; i < pts.length - 1; i++) {
                        const cx = (pts[i].x + pts[i + 1].x) * 0.5;
                        ctx.bezierCurveTo(cx, pts[i].y, cx, pts[i + 1].y, pts[i + 1].x, pts[i + 1].y);
                    }
                    ctx.strokeStyle = Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.72).toString();
                    ctx.lineWidth = 2.0;
                    ctx.stroke();

                    // Static subtle dots on spline checkpoints + smoothly gliding active bead
                    for (let i = 0; i < pts.length; i++) {
                        ctx.beginPath();
                        ctx.arc(pts[i].x, pts[i].y, 2.3, 0, Math.PI * 2);
                        ctx.fillStyle = Qt.rgba(Theme.fgSurface.r, Theme.fgSurface.g, Theme.fgSurface.b, 0.45).toString();
                        ctx.fill();
                    }
                    const sIdx = Math.max(0, Math.min(pts.length - 1, wxRoot.animatedSlotIndex));
                    const i0 = Math.floor(sIdx);
                    const i1 = Math.min(pts.length - 1, i0 + 1);
                    const frac = sIdx - i0;
                    // Cubic Hermite interpolation along the exact Bézier segment (horizontal tangents)
                    const f2 = frac * frac;
                    const f3 = f2 * frac;
                    const bx = pts[i0].x + (pts[i1].x - pts[i0].x) * frac;
                    const by = pts[i0].y * (2 * f3 - 3 * f2 + 1) + pts[i1].y * (-2 * f3 + 3 * f2);

                    ctx.beginPath();
                    ctx.arc(bx, by, 4.6, 0, Math.PI * 2);
                    ctx.fillStyle = Theme.primary.toString();
                    ctx.fill();
                    ctx.beginPath();
                    ctx.arc(bx, by, 8.2, 0, Math.PI * 2);
                    ctx.strokeStyle = Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.38).toString();
                    ctx.lineWidth = 1.6;
                    ctx.stroke();
                    ctx.restore();
                }
            }

            // Hero Weather Readout (Top-Left of Dome)
            RowLayout {
                anchors.left: parent.left
                anchors.top: parent.top
                anchors.leftMargin: 16
                anchors.topMargin: 14
                spacing: 12

                Text {
                    text: wxRoot.heroIcon
                    font.family: Theme.fontIcon
                    font.pixelSize: 40
                    color: wxRoot.moodColor
                    Behavior on color { ColorAnimation { duration: ShellState.animMs(180) } }
                }

                ColumnLayout {
                    spacing: 1
                    Text {
                        text: wxRoot.heroTemp
                        font.family: Theme.fontMono
                        font.pixelSize: 30
                        font.weight: Font.Bold
                        color: Theme.fgSurface
                    }
                    Text {
                        text: wxRoot.heroDesc
                        font.family: Theme.fontUi
                        font.pixelSize: 12
                        font.weight: Font.Medium
                        color: Theme.fgSurfaceVariant
                        elide: Text.ElideRight
                        Layout.maximumWidth: 180
                    }
                }
            }

            // Sunrise & Sunset Horizon Ticks (crisp right below the dashed Solar Horizon)
            RowLayout {
                x: Math.round(domeCard.width * 0.45) - 6
                y: Math.round(domeCard.height * 0.46) + 5
                width: Math.round(domeCard.width * 0.55) - 10

                RowLayout {
                    spacing: 4
                    Text { text: "󰖜"; font.family: Theme.fontIcon; font.pixelSize: 11; color: Theme.tertiary }
                    Text {
                        text: wxRoot.activeSunrise
                        font.family: Theme.fontMono
                        font.pixelSize: 10
                        font.weight: Font.DemiBold
                        color: Theme.fgSurfaceVariant
                    }
                }

                Item { Layout.fillWidth: true }

                RowLayout {
                    spacing: 4
                    Text {
                        text: wxRoot.activeSunset
                        font.family: Theme.fontMono
                        font.pixelSize: 10
                        font.weight: Font.DemiBold
                        color: Theme.fgSurfaceVariant
                    }
                    Text { text: "󰖛"; font.family: Theme.fontIcon; font.pixelSize: 11; color: Theme.primary }
                }
            }

            // 8 Interactive 3-Hour Scrub Pills along the bottom of the Dome
            RowLayout {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.leftMargin: 8
                anchors.rightMargin: 8
                anchors.bottomMargin: 8
                spacing: 4

                Repeater {
                    model: wxRoot.activeSlots

                    Rectangle {
                        id: slotPill
                        required property var modelData
                        required property int index
                        readonly property bool isSel: index === wxRoot.effectiveSlotIdx

                        Layout.fillWidth: true
                        implicitHeight: 54
                        radius: Theme.rMd
                        color: isSel
                            ? Theme.primaryContainer
                            : (slotM.containsMouse ? Theme.tonalHover : Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, Theme.isDark ? 0.34 : 0.45))
                        border.width: isSel ? 1 : 0
                        border.color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.55)
                        scale: slotM.pressed ? 0.94 : (isSel ? 1.03 : 1.0)
                        Behavior on color { ColorAnimation { duration: ShellState.animMs(110) } }
                        Behavior on scale { NumberAnimation { duration: ShellState.animMs(130); easing.type: Easing.OutCubic } }

                        ColumnLayout {
                            anchors.centerIn: parent
                            spacing: 1

                            Text {
                                Layout.alignment: Qt.AlignHCenter
                                text: slotPill.modelData.timeLabel
                                font.family: Theme.fontMono
                                font.pixelSize: 9
                                font.weight: slotPill.isSel ? Font.Bold : Font.Medium
                                color: slotPill.isSel ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant
                            }
                            Text {
                                Layout.alignment: Qt.AlignHCenter
                                text: slotPill.modelData.icon
                                font.family: Theme.fontIcon
                                font.pixelSize: 14
                                color: slotPill.isSel ? Theme.primary : Theme.fgSurface
                            }
                            Text {
                                Layout.alignment: Qt.AlignHCenter
                                text: slotPill.modelData.tempStr
                                font.family: Theme.fontMono
                                font.pixelSize: 10
                                font.weight: Font.Bold
                                color: slotPill.isSel ? Theme.fgPrimaryContainer : Theme.fgSurface
                            }
                        }

                        MouseArea {
                            id: slotM
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onEntered: wxRoot.scrubbedSlotIndex = slotPill.index
                            onClicked: wxRoot.scrubbedSlotIndex = slotPill.index
                        }
                    }
                }
            }
        }

        // ── 4 COMPACT M3 TELEMETRY CHIPS (Feels Like, Rain %, Wind, Humidity) ──
        RowLayout {
            Layout.fillWidth: true
            spacing: 7

            Repeater {
                model: [
                    { icon: "󰔏", lbl: I18n.t("feelsLike"),       val: wxRoot.heroFeels + "°C",   col: Theme.tertiary },
                    { icon: "󰖗", lbl: I18n.t("weatherRain"),     val: wxRoot.heroRain + "%",     col: Theme.primary },
                    { icon: "󰖝", lbl: I18n.t("wind"),            val: wxRoot.heroWind + " km/h", col: Theme.secondary },
                    { icon: "󰖎", lbl: I18n.t("weatherHumidity"), val: wxRoot.heroHum + "%",      col: Theme.primary }
                ]

                Rectangle {
                    id: metPill
                    required property var modelData
                    Layout.fillWidth: true
                    implicitHeight: 40
                    radius: Theme.rMd
                    color: Theme.tonalLow

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 8
                        spacing: 7

                        Text {
                            text: metPill.modelData.icon
                            font.family: Theme.fontIcon
                            font.pixelSize: 15
                            color: metPill.modelData.col
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0
                            Text {
                                text: metPill.modelData.val
                                font.family: Theme.fontMono
                                font.pixelSize: 11
                                font.weight: Font.Bold
                                color: Theme.fgSurface
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                            }
                            Text {
                                text: metPill.modelData.lbl
                                font.family: Theme.fontUi
                                font.pixelSize: 9
                                color: Theme.fgSurfaceVariant
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                            }
                        }
                    }
                }
            }
        }

        // ── CELESTIAL & ATMOSPHERE STRIP (Moon Phase %, UV Index, Atmospheric Pressure) ──
        RowLayout {
            Layout.fillWidth: true
            spacing: 7

            // Moon Phase + Illumination %
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredWidth: 1.4
                implicitHeight: 34
                radius: Theme.rMd
                color: Theme.tonalLow

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    anchors.rightMargin: 10
                    spacing: 6
                    Text {
                        text: WeatherService.moonInfo.icon
                        font.family: Theme.fontIcon
                        font.pixelSize: 15
                        color: Theme.primary
                    }
                    Text {
                        text: I18n.t(WeatherService.moonInfo.phaseKey)
                        font.family: Theme.fontUi
                        font.pixelSize: 10
                        font.weight: Font.Medium
                        color: Theme.fgSurface
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }
                    Text {
                        text: WeatherService.moonInfo.illumPct + "%"
                        font.family: Theme.fontMono
                        font.pixelSize: 10
                        font.bold: true
                        color: Theme.primary
                    }
                }
            }

            // UV Index (color-coded by intensity)
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredWidth: 0.85
                implicitHeight: 34
                radius: Theme.rMd
                color: Theme.tonalLow

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    anchors.rightMargin: 10
                    spacing: 5
                    Text {
                        text: "󰖙"
                        font.family: Theme.fontIcon
                        font.pixelSize: 13
                        color: wxRoot.heroUvVal >= 6 ? Theme.errorColor : (wxRoot.heroUvVal >= 3 ? Theme.tertiary : Theme.secondary)
                    }
                    Text {
                        text: I18n.t("weatherUv")
                        font.family: Theme.fontUi
                        font.pixelSize: 10
                        color: Theme.fgSurfaceVariant
                        Layout.fillWidth: true
                    }
                    Text {
                        text: wxRoot.heroUv
                        font.family: Theme.fontMono
                        font.pixelSize: 11
                        font.bold: true
                        color: wxRoot.heroUvVal >= 6 ? Theme.errorColor : (wxRoot.heroUvVal >= 3 ? Theme.tertiary : Theme.fgSurface)
                    }
                }
            }

            // Atmospheric Pressure (hPa)
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredWidth: 1.05
                implicitHeight: 34
                radius: Theme.rMd
                color: Theme.tonalLow

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    anchors.rightMargin: 10
                    spacing: 5
                    Text {
                        text: "󰞌"
                        font.family: Theme.fontIcon
                        font.pixelSize: 13
                        color: Theme.secondary
                    }
                    Text {
                        text: I18n.t("weatherPressure")
                        font.family: Theme.fontUi
                        font.pixelSize: 10
                        color: Theme.fgSurfaceVariant
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }
                    Text {
                        text: WeatherService.pressureHpa === "--" ? "--" : (WeatherService.pressureHpa + " hPa")
                        font.family: Theme.fontMono
                        font.pixelSize: 10
                        font.bold: true
                        color: Theme.fgSurface
                    }
                }
            }
        }

        // ── 5-DAY INTERACTIVE FORECAST SELECTOR ──
        RowLayout {
            Layout.fillWidth: true
            spacing: 7

            Repeater {
                model: wxRoot.days

                Rectangle {
                    id: dayCard
                    required property var modelData
                    required property int index
                    readonly property bool isSel: index === wxRoot.selectedDayIndex

                    Layout.fillWidth: true
                    implicitHeight: 74
                    radius: Theme.rMd
                    color: isSel
                        ? Theme.primaryContainer
                        : (dayM.containsMouse ? Theme.tonalHover : Theme.tonalLow)
                    border.width: isSel ? 1 : 0
                    border.color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.55)
                    scale: dayM.pressed ? 0.95 : 1.0
                    Behavior on color { ColorAnimation { duration: ShellState.animMs(110) } }
                    Behavior on scale { NumberAnimation { duration: ShellState.animMs(100) } }

                    ColumnLayout {
                        anchors.centerIn: parent
                        spacing: 2

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: dayCard.modelData.isToday
                                ? I18n.t("weatherToday")
                                : WeatherService.dayShortName(dayCard.modelData.dateIso)
                            font.family: Theme.fontUi
                            font.pixelSize: 10
                            font.weight: dayCard.isSel ? Font.Bold : Font.DemiBold
                            color: dayCard.isSel ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant
                        }

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: dayCard.modelData.icon
                            font.family: Theme.fontIcon
                            font.pixelSize: 18
                            color: dayCard.isSel ? Theme.primary : Theme.tertiary
                        }

                        RowLayout {
                            Layout.alignment: Qt.AlignHCenter
                            spacing: 4
                            Text {
                                text: dayCard.modelData.tempMax + "°"
                                font.family: Theme.fontMono
                                font.pixelSize: 11
                                font.weight: Font.Bold
                                color: dayCard.isSel ? Theme.fgPrimaryContainer : Theme.fgSurface
                            }
                            Text {
                                text: dayCard.modelData.tempMin + "°"
                                font.family: Theme.fontMono
                                font.pixelSize: 10
                                color: dayCard.isSel ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant
                                opacity: 0.72
                            }
                        }
                    }

                    // Subtle rain badge in top-right corner when rain chance >= 20%
                    Text {
                        visible: dayCard.modelData.rainMaxPct >= 20
                        anchors.top: parent.top
                        anchors.right: parent.right
                        anchors.topMargin: 4
                        anchors.rightMargin: 6
                        text: dayCard.modelData.rainMaxPct + "%"
                        font.family: Theme.fontMono
                        font.pixelSize: 8
                        font.weight: Font.Bold
                        color: dayCard.isSel ? Theme.primary : Theme.secondary
                        opacity: 0.90
                    }

                    MouseArea {
                        id: dayM
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            wxRoot.selectedDayIndex = dayCard.index;
                            wxRoot.scrubbedSlotIndex = -1;
                        }
                    }
                }
            }
        }
    }
}
