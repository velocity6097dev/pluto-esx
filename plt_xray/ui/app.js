// ============================================================
//  plt_xray | ui/app.js
// ============================================================

'use strict';

// ============================================================
//  Constantes & références DOM
// ============================================================

const IS_DUI     = window.location.search.includes('dui=true');
const IS_MONITOR = window.location.search.includes('monitor=true');

const app          = document.getElementById('app');
const vitalsApp    = document.getElementById('vitals-app');
const xrayImage    = document.getElementById('xray-image');
const scanningBar  = document.getElementById('scanning-bar');
const medOverlay   = document.getElementById('medical-overlay');
const boneResults  = document.getElementById('bone-results');
const noDataMsg    = document.getElementById('no-data-msg');
const patientName  = document.getElementById('patient-name');
const patientId    = document.getElementById('patient-id');
const cursor       = document.getElementById('cursor');

// ============================================================
//  Images radio par zone osseuse
// ============================================================

const XRAY_IMAGES = {
    head:      { healthy: '../assets/head-healthy.png',       broken: '../assets/head-broken.png' },
    chest:     { healthy: '../assets/chest-healthy.png',      broken: '../assets/chest-broken.png' },
    left_arm:  { healthy: '../assets/left-hand-healthy.png',  broken: '../assets/left-hand-broken.png' },
    right_arm: { healthy: '../assets/right-hand-healthy.png', broken: '../assets/right-hand-broken.png' },
    left_leg:  { healthy: '../assets/left-leg-healthy.png',   broken: '../assets/left-leg-broken.png' },
    right_leg: { healthy: '../assets/right-leg-healthy.png',  broken: '../assets/right-leg-broken.png' },
};

// ============================================================
//  État local
// ============================================================

let currentBone = 'head';
let lastResults  = null;

// ============================================================
//  Affichage initial selon le mode DUI
// ============================================================

if (IS_DUI) {
    if (IS_MONITOR) {
        vitalsApp.style.display = 'flex';
        initECG();
    } else {
        app.style.display = 'flex';
    }
}

// ============================================================
//  Horloge
// ============================================================

function updateClock() {
    const now     = new Date();
    const timeStr = now.toLocaleTimeString('fr-FR');
    const dateStr = now.toLocaleDateString('fr-FR');

    const elTime = document.getElementById('overlay-time');
    const elDate = document.getElementById('overlay-date');
    if (elTime) elTime.textContent = timeStr;
    if (elDate) elDate.textContent = dateStr;

    const elClock       = document.getElementById('vitals-clock');
    const elFooterClock = document.getElementById('vitals-footer-clock');
    if (elClock)       elClock.textContent       = timeStr;
    if (elFooterClock) elFooterClock.textContent = timeStr;
}

setInterval(updateClock, 1000);
updateClock();

// ============================================================
//  Sélection osseuse
// ============================================================

document.querySelectorAll('.bone-btn').forEach(btn => {
    btn.addEventListener('click', () => {
        document.querySelectorAll('.bone-btn').forEach(b => b.classList.remove('active'));
        btn.classList.add('active');
        currentBone = btn.dataset.bone;
        if (lastResults) updateXrayView(currentBone);
    });
});

// ============================================================
//  Bouton scan
// ============================================================

document.getElementById('scan-btn').addEventListener('click', () => {
    if (!patientName || patientName.textContent === 'NON IDENTIFIÉ') {
        boneResults.innerHTML = '<p style="color:#c00;">ERREUR : Aucun patient détecté sur le lit de scan.</p>';
        return;
    }
    triggerScan();
});

function triggerScan() {
    startScanning();
    fetch('https://plt_xray/syncInteraction', {
        method:  'POST',
        headers: { 'Content-Type': 'application/json' },
        body:    JSON.stringify({ type: 'startScan' }),
    });
}

function startScanning() {
    lastResults = null;
    clearDisplay();
    scanningBar.style.display = 'block';
    noDataMsg.textContent = 'SCAN EN COURS...';
    boneResults.innerHTML = '<p class="status-text">Initialisation de la séquence radiologique...<br>Analyse de la densité osseuse...<br>Détection des traumatismes...</p>';
}

function clearDisplay() {
    xrayImage.style.display   = 'none';
    scanningBar.style.display = 'none';
    medOverlay.style.display  = 'none';
    noDataMsg.style.display   = 'block';
    noDataMsg.textContent     = 'PAS DE SIGNAL';
}

function showResults(injuries) {
    lastResults = injuries || [];
    scanningBar.style.display = 'none';
    noDataMsg.style.display   = 'none';
    medOverlay.style.display  = 'block';

    updateXrayView(currentBone);

    const parts = [
        { key: 'head',      label: 'Crâne/Tête' },
        { key: 'chest',     label: 'Thorax/Poitrine' },
        { key: 'left_arm',  label: 'Humérus G.' },
        { key: 'right_arm', label: 'Humérus D.' },
        { key: 'left_leg',  label: 'Fémur G.' },
        { key: 'right_leg', label: 'Fémur D.' },
    ];

    let html = '<div style="margin-top:4px;">';
    parts.forEach(part => {
        const injury = lastResults.find(i => i.part === part.key);
        let cls  = 'color-ok';
        let text = 'SAIN';
        if (injury) {
            if (injury.type === 'fracture') { cls = 'color-fracture'; text = 'FRACTURE'; }
            else if (injury.type === 'bullet') { cls = 'color-bullet'; text = 'CORPS ÉTRANGER'; }
        }
        html += `<div class="data-row">
            <span class="data-label" style="font-size:10px;">${part.label} :</span>
            <span class="${cls}" style="font-size:10px;">${text}</span>
        </div>`;
    });
    html += '</div>';
    boneResults.innerHTML = html;
}

function updateXrayView(bone) {
    const imgs = XRAY_IMAGES[bone];
    if (!imgs) return;
    const isBroken = lastResults && lastResults.some(i => i.part === bone && i.type === 'fracture');
    xrayImage.src           = isBroken ? imgs.broken : imgs.healthy;
    xrayImage.style.display = 'block';
}

// ============================================================
//  Fermeture UI (Échap)
// ============================================================

window.addEventListener('keydown', e => {
    if (e.key === 'Escape') {
        fetch('https://plt_xray/closeUI', {
            method:  'POST',
            headers: { 'Content-Type': 'application/json' },
            body:    JSON.stringify({}),
        });
    }
});

// ============================================================
//  Messages depuis le client Lua
// ============================================================

window.addEventListener('message', e => {
    const data = e.data;
    if (!data || !data.type) return;

    switch (data.type) {

        // Afficher / masquer l'interface
        case 'show':
            if (IS_MONITOR) {
                vitalsApp.style.display = data.state ? 'flex' : 'none';
            } else {
                app.style.display = data.state ? 'flex' : 'none';
            }
            break;

        // Données patient
        case 'setPatient':
            if (IS_MONITOR) {
                setMonitorPatient(data.patient);
            } else {
                setXrayPatient(data.patient);
            }
            break;

        // Résultats du scan
        case 'scanResults':
            showResults(data.injuries);
            break;

        // Curseur 3D NUI
        case 'dui_cursor':
            if (data.show) {
                cursor.style.display = 'block';
                cursor.style.left    = (data.u * 100) + '%';
                cursor.style.top     = (data.v * 100) + '%';
            } else {
                cursor.style.display = 'none';
            }
            break;

        // Vitaux moniteur
        case 'updateVitals':
            if (IS_MONITOR) updateMonitorVitals(data);
            break;
    }
});

// ============================================================
//  Helpers interface X-Ray
// ============================================================

function setXrayPatient(patient) {
    if (patient) {
        patientName.textContent = String(patient.name || 'Inconnu').toUpperCase();
        patientId.textContent   = 'SID_' + String(patient.id || 'N/A');
        clearDisplay();
    } else {
        patientName.textContent = 'NON IDENTIFIÉ';
        patientId.textContent   = 'N/A';
        clearDisplay();
        boneResults.innerHTML = '<p class="status-text">En attente d\'un patient sur le lit de scan...</p>';
    }
}

// ============================================================
//  Helpers moniteur vitaux
// ============================================================

function setMonitorPatient(patient) {
    const elName = document.getElementById('vitals-name');
    const elSid  = document.getElementById('vitals-sid');
    if (patient) {
        if (elName) elName.textContent = String(patient.name || 'Inconnu').toUpperCase();
        if (elSid)  elSid.textContent  = 'SID: ' + String(patient.id || 'N/A');
        setMonitorStatus('status-watch', 'PATIENT CONNECTÉ');
    } else {
        if (elName) elName.textContent = 'AUCUN PATIENT';
        if (elSid)  elSid.textContent  = 'SID: N/A';
        resetMonitorVitals();
        setMonitorStatus('status-watch', 'EN ATTENTE PATIENT...');
    }
}

function updateMonitorVitals(data) {
    const pulse = Number(data.pulse || 0);
    const o2    = Number(data.o2    || 0);

    monitorPulse = pulse;
    monitorSpo2  = o2;

    const elPulse = document.getElementById('pulse-val');
    const elO2    = document.getElementById('o2-val');
    const elBp    = document.getElementById('bp-val');
    if (elPulse) elPulse.textContent = String(pulse);
    if (elO2)    elO2.textContent    = String(o2);
    if (elBp)    elBp.textContent    = data.bp || '0/0';

    if (pulse > 0) {
        ecgActive = true;
        vitalsApp.classList.add('vitals-active');
        if (pulse < 40 || pulse > 130 || o2 < 90) {
            setMonitorStatus('status-alert', 'ALARME — VÉRIFIER PATIENT');
        } else if (pulse < 55 || pulse > 110 || o2 < 94) {
            setMonitorStatus('status-watch', 'SURVEILLANCE — ATTENTION');
        } else {
            setMonitorStatus('status-ok', 'SURVEILLANCE — STABLE');
        }
    } else {
        resetMonitorVitals();
        setMonitorStatus('status-watch', 'PATIENT DÉTECTÉ — PAS DE SIGNAL');
    }
}

function resetMonitorVitals() {
    ecgActive    = false;
    monitorPulse = 0;
    monitorSpo2  = 0;
    vitalsApp.classList.remove('vitals-active');
    const elPulse = document.getElementById('pulse-val');
    const elO2    = document.getElementById('o2-val');
    const elBp    = document.getElementById('bp-val');
    if (elPulse) elPulse.textContent = '0';
    if (elO2)    elO2.textContent    = '0';
    if (elBp)    elBp.textContent    = '0/0';
}

function setMonitorStatus(level, text) {
    vitalsApp.classList.remove('status-ok', 'status-watch', 'status-alert');
    vitalsApp.classList.add(level);
    const el = document.getElementById('vitals-status');
    if (el) el.textContent = text;
}

// ============================================================
//  ECG — tracé canvas
// ============================================================

let waveHrCanvas, waveHrCtx;
let waveSpo2Canvas, waveSpo2Ctx;
let waveBpCanvas, waveBpCtx;

let waveX = 0, lastX = 0;
let ecgActive    = false;
let monitorPulse = 0;
let monitorSpo2  = 0;

let lastYHr = 0, lastYSpo2 = 0, lastYBp = 0;
let smoothHrY = 0, smoothSpo2Y = 0, smoothBpY = 0;
let hrPhase = 0, spo2Phase = 0, bpPhase = 0;
let lastFrameTs = 0;

function initECG() {
    waveHrCanvas   = document.getElementById('wave-hr');
    waveSpo2Canvas = document.getElementById('wave-spo2');
    waveBpCanvas   = document.getElementById('wave-bp');
    if (!waveHrCanvas || !waveSpo2Canvas || !waveBpCanvas) return;

    waveHrCtx   = waveHrCanvas.getContext('2d');
    waveSpo2Ctx = waveSpo2Canvas.getContext('2d');
    waveBpCtx   = waveBpCanvas.getContext('2d');

    const resize = () => {
        [waveHrCanvas, waveSpo2Canvas, waveBpCanvas].forEach(c => {
            c.width  = c.offsetWidth;
            c.height = c.offsetHeight;
        });
        lastYHr    = waveHrCanvas.height   / 2;
        lastYSpo2  = waveSpo2Canvas.height / 2;
        lastYBp    = waveBpCanvas.height   / 2;
        smoothHrY  = lastYHr;
        smoothSpo2Y = lastYSpo2;
        smoothBpY  = lastYBp;
    };

    window.addEventListener('resize', resize);
    resize();
    requestAnimationFrame(drawECG);
}

function drawECG() {
    if (!waveHrCtx) return;

    const w   = waveHrCanvas.width;
    const now = performance.now();
    const dt  = lastFrameTs > 0 ? Math.min(50, now - lastFrameTs) : 16.67;
    lastFrameTs = now;

    if (w <= 0) { requestAnimationFrame(drawECG); return; }

    const trace = (ctx, canvas, color, curY, prevY) => {
        ctx.clearRect(waveX, 0, 20, canvas.height);
        ctx.strokeStyle = color;
        ctx.lineWidth   = 2.5;
        ctx.lineJoin    = 'round';
        ctx.lineCap     = 'round';
        ctx.shadowBlur  = 4;
        ctx.shadowColor = color;
        ctx.beginPath();
        ctx.moveTo(lastX, prevY);
        ctx.lineTo(waveX, curY);
        ctx.stroke();
    };

    lastX  = waveX;
    waveX += 2;

    if (waveX > w) {
        waveX = 0; lastX = 0;
        waveHrCtx.clearRect(0, 0, waveHrCanvas.width, waveHrCanvas.height);
        waveSpo2Ctx.clearRect(0, 0, waveSpo2Canvas.width, waveSpo2Canvas.height);
        waveBpCtx.clearRect(0, 0, waveBpCanvas.width, waveBpCanvas.height);
        lastYHr = waveHrCanvas.height / 2;
        lastYSpo2 = waveSpo2Canvas.height / 2;
        lastYBp = waveBpCanvas.height / 2;
        smoothHrY = lastYHr; smoothSpo2Y = lastYSpo2; smoothBpY = lastYBp;
    }

    // ECG (vert)
    const hrMid = waveHrCanvas.height / 2;
    let tHr = hrMid;
    if (ecgActive && monitorPulse > 0) {
        const beatMs = Math.max(360, Math.floor(60000 / monitorPulse));
        hrPhase = (hrPhase + dt / beatMs) % 1;
        const g = (x, mu, s) => Math.exp(-0.5 * ((x - mu) / s) ** 2);
        const ecg = 0.015 * Math.sin(2 * Math.PI * hrPhase)
            + 0.12 * g(hrPhase, 0.18, 0.030)
            - 0.16 * g(hrPhase, 0.39, 0.012)
            + 1.05 * g(hrPhase, 0.42, 0.010)
            - 0.28 * g(hrPhase, 0.45, 0.013)
            + 0.30 * g(hrPhase, 0.70, 0.060);
        tHr = hrMid - ecg * 42 + (Math.random() * 0.6 - 0.3);
    } else {
        hrPhase = 0;
        tHr = hrMid + (Math.random() * 2 - 1);
    }
    smoothHrY = smoothHrY * 0.72 + tHr * 0.28;
    trace(waveHrCtx, waveHrCanvas, '#58e19f', smoothHrY, lastYHr);
    lastYHr = smoothHrY;

    // SpO2 (bleu)
    const spo2Mid = waveSpo2Canvas.height / 2;
    let tSpo2 = spo2Mid;
    if (ecgActive && monitorPulse > 0) {
        const beatMs = Math.max(380, Math.floor(60000 / Math.max(45, monitorPulse - 3)));
        spo2Phase = (spo2Phase + dt / beatMs) % 1;
        const amp   = monitorSpo2 > 0 ? Math.max(8, Math.min(18, monitorSpo2 - 82)) : 10;
        const rise  = Math.sin(Math.PI * Math.min(1, spo2Phase * 1.25));
        const notch = spo2Phase > 0.46 && spo2Phase < 0.56 ? 3 : 0;
        tSpo2 = spo2Mid + 5 - rise * amp + notch + (Math.random() * 0.5 - 0.25);
    } else {
        spo2Phase = 0;
        tSpo2 = spo2Mid + (Math.random() * 2 - 1);
    }
    smoothSpo2Y = smoothSpo2Y * 0.68 + tSpo2 * 0.32;
    trace(waveSpo2Ctx, waveSpo2Canvas, '#6ab7ff', smoothSpo2Y, lastYSpo2);
    lastYSpo2 = smoothSpo2Y;

    // NIBP (jaune)
    const bpMid = waveBpCanvas.height / 2;
    let tBp = bpMid;
    if (ecgActive && monitorPulse > 0) {
        bpPhase = (bpPhase + dt / 4000) % 1;
        const wave = 0.55 * Math.sin(2 * Math.PI * bpPhase) + 0.45 * Math.sin(4 * Math.PI * bpPhase - 0.8);
        tBp = bpMid + 7 - wave * 11 + (Math.random() * 0.35 - 0.175);
    } else {
        bpPhase = 0;
        tBp = bpMid + (Math.random() * 2 - 1);
    }
    smoothBpY = smoothBpY * 0.74 + tBp * 0.26;
    trace(waveBpCtx, waveBpCanvas, '#ffd27b', smoothBpY, lastYBp);
    lastYBp = smoothBpY;

    requestAnimationFrame(drawECG);
}
