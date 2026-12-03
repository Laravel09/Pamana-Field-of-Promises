#!/usr/bin/env node
// PAMANA: Fields of Promise — Post-Export Web & Mobile Patcher for Vercel
// 1. Splits web_build/index.pck into <= 45 MB SHA-256-verified chunks (GitHub/Vercel 100 MB limit).
// 2. Injects the streaming ReadableStream PCK loader + mobile shell UX into web_build/index.html:
//    - iOS/Android web-app meta tags + viewport-fit=cover + overscroll lock
//    - Portrait "Rotate to Landscape" hint (touch portrait only, with "Play Anyway" dismiss)
//    - Subtle top-center Fullscreen toggle button (touch devices only, clear of HUD)
//    - First-tap WebAudio resume for iOS Safari / Android Chrome

import fs from 'node:fs';
import path from 'node:path';
import crypto from 'node:crypto';

const PROJECT_DIR = path.resolve(path.dirname(new URL(import.meta.url).pathname.replace(/^\/([A-Za-z]:)/, '$1')), '..');
const WEB_DIR = path.join(PROJECT_DIR, 'web_build');
const PCK_PATH = path.join(WEB_DIR, 'index.pck');
const HTML_PATH = path.join(WEB_DIR, 'index.html');
const MANIFEST_PATH = path.join(WEB_DIR, 'pck_parts.json');
const CHUNK_SIZE = 45 * 1024 * 1024; // 45 MiB

function sha256File(filePath) {
	const hash = crypto.createHash('sha256');
	const fd = fs.openSync(filePath, 'r');
	const buf = Buffer.allocUnsafe(4 * 1024 * 1024);
	try {
		while (true) {
			const n = fs.readSync(fd, buf, 0, buf.length, null);
			if (n <= 0) break;
			hash.update(buf.subarray(0, n));
		}
	} finally {
		fs.closeSync(fd);
	}
	return hash.digest('hex');
}

function splitPck() {
	if (!fs.existsSync(PCK_PATH)) {
		if (fs.existsSync(MANIFEST_PATH)) {
			console.log('[patch_web_build] index.pck already split; keeping existing pck_parts.json.');
			return;
		}
		throw new Error('Missing web_build/index.pck — run Godot Web export first.');
	}

	const totalSize = fs.statSync(PCK_PATH).size;
	const origSha = sha256File(PCK_PATH);
	console.log(`[patch_web_build] Splitting index.pck (${(totalSize / (1024 * 1024)).toFixed(2)} MiB, sha256=${origSha.slice(0, 12)}...)`);

	// Remove any stale part files before writing fresh ones
	for (const f of fs.readdirSync(WEB_DIR)) {
		if (/^index\.pck\.part\d+$/.test(f)) {
			fs.unlinkSync(path.join(WEB_DIR, f));
		}
	}

	const parts = [];
	const verifyHash = crypto.createHash('sha256');
	const fd = fs.openSync(PCK_PATH, 'r');
	let offset = 0;
	let idx = 0;
	try {
		while (offset < totalSize) {
			const len = Math.min(CHUNK_SIZE, totalSize - offset);
			const chunk = Buffer.allocUnsafe(len);
			let readTotal = 0;
			while (readTotal < len) {
				const n = fs.readSync(fd, chunk, readTotal, len - readTotal, offset + readTotal);
				if (n <= 0) break;
				readTotal += n;
			}
			const slice = chunk.subarray(0, readTotal);
			const partName = `index.pck.part${String(idx).padStart(2, '0')}`;
			fs.writeFileSync(path.join(WEB_DIR, partName), slice);
			verifyHash.update(slice);
			parts.push(partName);
			console.log(`  -> ${partName} (${(slice.length / (1024 * 1024)).toFixed(2)} MiB)`);
			offset += readTotal;
			idx++;
		}
	} finally {
		fs.closeSync(fd);
	}

	const reassembledSha = verifyHash.digest('hex');
	if (reassembledSha !== origSha) {
		throw new Error(`SHA-256 mismatch! orig=${origSha} reassembled=${reassembledSha}`);
	}

	fs.writeFileSync(
		MANIFEST_PATH,
		JSON.stringify({ totalSize, sha256: origSha, chunkSize: CHUNK_SIZE, parts }, null, 2) + '\n',
		'utf8'
	);
	fs.unlinkSync(PCK_PATH);
	console.log(`[patch_web_build] Verified ${parts.length} chunks (SHA-256 exact match) and removed monolithic index.pck.`);
}

const MOBILE_META_BLOCK = `		<meta name="viewport" content="width=device-width, user-scalable=no, initial-scale=1.0, maximum-scale=1.0, viewport-fit=cover">
		<meta name="apple-mobile-web-app-capable" content="yes">
		<meta name="apple-mobile-web-app-status-bar-style" content="black-translucent">
		<meta name="mobile-web-app-capable" content="yes">
		<meta name="theme-color" content="#0f1f14">`;

const MOBILE_CSS_BLOCK = `
html, body {
	width: 100%;
	height: 100%;
	background-color: #0b160e;
	display: flex;
	align-items: center;
	justify-content: center;
	overscroll-behavior: none;
	-webkit-user-select: none;
	user-select: none;
	-webkit-touch-callout: none;
	-webkit-tap-highlight-color: transparent;
}

#canvas.pamana-windowed-frame {
	border: 2px solid rgba(212, 161, 62, 0.62);
	border-radius: 4px;
	box-shadow: 0 12px 38px rgba(0, 0, 0, 0.72);
}

#pamana-rotate-overlay {
	position: fixed;
	inset: 0;
	z-index: 9999;
	display: none;
	flex-direction: column;
	align-items: center;
	justify-content: center;
	gap: 12px;
	padding: 24px;
	text-align: center;
	background: radial-gradient(circle at center, rgba(24, 48, 30, 0.96), rgba(11, 22, 14, 0.98));
	color: #f8f0da;
	font-family: Georgia, 'Times New Roman', serif;
}

#pamana-rotate-card {
	max-width: 320px;
	padding: 22px 20px;
	border-radius: 12px;
	background: rgba(54, 31, 18, 0.92);
	border: 2px solid #d4a13e;
	box-shadow: 0 12px 32px rgba(0, 0, 0, 0.55);
}

#pamana-rotate-icon {
	font-size: 38px;
	margin-bottom: 8px;
	animation: pamanaTilt 2.2s ease-in-out infinite;
}

@keyframes pamanaTilt {
	0%, 100% { transform: rotate(0deg); }
	50% { transform: rotate(-90deg); }
}

#pamana-rotate-title {
	font-size: 18px;
	font-weight: bold;
	color: #ffe27a;
	margin: 0 0 8px 0;
}

#pamana-rotate-desc {
	font-size: 14px;
	line-height: 1.45;
	color: #f3e6c8;
	margin: 0 0 16px 0;
}

#pamana-rotate-dismiss {
	background: #1f542c;
	color: #fff6db;
	border: 1.5px solid #e0ad42;
	border-radius: 6px;
	padding: 9px 18px;
	font-family: Georgia, serif;
	font-size: 14px;
	font-weight: bold;
	cursor: pointer;
}

#pamana-top-bar {
	position: fixed;
	top: max(6px, env(safe-area-inset-top));
	left: 50%;
	transform: translateX(-50%);
	z-index: 9000;
	display: flex;
	align-items: center;
	gap: 6px;
}

#pamana-fs-btn, #pamana-dl-btn {
	display: inline-flex;
	align-items: center;
	gap: 5px;
	padding: 4px 10px;
	border-radius: 999px;
	background: rgba(24, 48, 30, 0.74);
	border: 1px solid rgba(224, 173, 66, 0.78);
	color: #f8f0da;
	font-family: Georgia, serif;
	font-size: 11px;
	font-weight: bold;
	letter-spacing: 0.3px;
	cursor: pointer;
	backdrop-filter: blur(2px);
}

#pamana-fs-btn {
	display: none;
}

body.pamana-in-fs #pamana-dl-btn {
	display: none;
}

#pamana-download-overlay {
	position: fixed;
	inset: 0;
	z-index: 9998;
	display: none;
	align-items: center;
	justify-content: center;
	padding: 16px;
	background: rgba(8, 16, 10, 0.86);
	color: #f8f0da;
	font-family: Georgia, 'Times New Roman', serif;
}

#pamana-download-card {
	width: 100%;
	max-width: 440px;
	max-height: 92vh;
	overflow-y: auto;
	padding: 20px 20px 18px 20px;
	border-radius: 12px;
	background: rgba(54, 31, 18, 0.97);
	border: 2px solid #d4a13e;
	box-shadow: 0 14px 40px rgba(0, 0, 0, 0.7);
	text-align: center;
}

#pamana-download-card h2 {
	margin: 0 0 6px 0;
	font-size: 18px;
	color: #ffe27a;
}

#pamana-download-card p {
	margin: 0 0 12px 0;
	font-size: 12.5px;
	line-height: 1.45;
	color: #f3e6c8;
}

.pamana-dl-grid {
	display: grid;
	grid-template-columns: 1fr 1fr;
	gap: 8px;
	margin-bottom: 12px;
}

.pamana-dl-link {
	display: block;
	padding: 8px 10px;
	border-radius: 6px;
	background: #1f542c;
	border: 1.5px solid #e0ad42;
	color: #fff6db;
	text-decoration: none;
	font-size: 12.5px;
	font-weight: bold;
}

.pamana-dl-link.secondary {
	background: #4b2b16;
	border-color: #b88a36;
}

.pamana-qr-row {
	display: flex;
	justify-content: center;
	gap: 14px;
	flex-wrap: wrap;
	margin: 10px 0 12px 0;
}

.pamana-qr-box {
	background: #fffdf6;
	padding: 8px;
	border-radius: 8px;
	border: 1.5px solid #d4a13e;
	color: #2c190e;
	font-size: 11px;
	font-weight: bold;
	width: 148px;
}

.pamana-qr-box img {
	display: block;
	width: 132px;
	height: 132px;
	margin: 0 auto 5px auto;
}

#pamana-dl-close {
	background: #6b291f;
	color: #fff6db;
	border: 1.5px solid #d4a13e;
	border-radius: 6px;
	padding: 7px 18px;
	font-family: Georgia, serif;
	font-size: 13px;
	font-weight: bold;
	cursor: pointer;
}

@media (pointer: coarse) and (orientation: portrait) and (max-width: 900px) {
	body:not(.pamana-rotate-dismissed) #pamana-rotate-overlay {
		display: flex;
	}
}

#pamana-goodbye-overlay {
	position: fixed;
	inset: 0;
	z-index: 10000;
	display: none;
	flex-direction: column;
	align-items: center;
	justify-content: center;
	padding: 24px;
	text-align: center;
	background: radial-gradient(circle at center, rgba(24, 48, 30, 0.98), rgba(10, 20, 12, 0.99));
	color: #f8f0da;
	font-family: Georgia, 'Times New Roman', serif;
}

#pamana-goodbye-card {
	max-width: 380px;
	padding: 26px 24px;
	border-radius: 12px;
	background: rgba(54, 31, 18, 0.95);
	border: 2px solid #d4a13e;
	box-shadow: 0 14px 36px rgba(0, 0, 0, 0.6);
}

#pamana-goodbye-title {
	font-size: 20px;
	font-weight: bold;
	color: #ffe27a;
	margin: 0 0 10px 0;
}

#pamana-goodbye-desc {
	font-size: 14px;
	line-height: 1.5;
	color: #f3e6c8;
	margin: 0 0 18px 0;
}

#pamana-goodbye-return {
	background: #1f542c;
	color: #fff6db;
	border: 1.5px solid #e0ad42;
	border-radius: 6px;
	padding: 10px 20px;
	font-family: Georgia, serif;
	font-size: 14px;
	font-weight: bold;
	cursor: pointer;
}
`;

const MOBILE_DOM_AND_LOADER = `
		<div id="pamana-rotate-overlay" role="dialog" aria-label="Rotate device to landscape">
			<div id="pamana-rotate-card">
				<div id="pamana-rotate-icon" aria-hidden="true">&#128241;</div>
				<h2 id="pamana-rotate-title">Rotate to Landscape</h2>
				<p id="pamana-rotate-desc">PAMANA: Fields of Promise plays best in landscape orientation for full map visibility and comfortable thumb controls.</p>
				<button id="pamana-rotate-dismiss" type="button">Play Anyway</button>
			</div>
		</div>
		<div id="pamana-goodbye-overlay" role="dialog" aria-label="Game exited">
			<div id="pamana-goodbye-card">
				<h2 id="pamana-goodbye-title">Thank You for Playing PAMANA</h2>
				<p id="pamana-goodbye-desc">Your saved journeys remain safe in this browser. You may now close this tab, or return to Barangay Masigla anytime.</p>
				<button id="pamana-goodbye-return" type="button">Play Again</button>
			</div>
		</div>
		<div id="pamana-download-overlay" role="dialog" aria-label="Download PAMANA for any device">
			<div id="pamana-download-card">
				<h2>Download PAMANA: Fields of Promise</h2>
				<p>Download offline installers from GitHub Releases or scan a QR code with your phone camera.</p>
				<div class="pamana-dl-grid">
					<a class="pamana-dl-link" href="https://github.com/Laravel09/Pamana-Field-of-Promises/releases/latest/download/PAMANA-Fields-of-Promise-Android.apk" target="_blank" rel="noopener">Android APK</a>
					<a class="pamana-dl-link secondary" href="https://github.com/Laravel09/Pamana-Field-of-Promises/releases/latest/download/PAMANA-Fields-of-Promise-Windows.zip" target="_blank" rel="noopener">Windows PC (.zip)</a>
					<a class="pamana-dl-link secondary" href="https://github.com/Laravel09/Pamana-Field-of-Promises/releases/latest/download/PAMANA-Fields-of-Promise-macOS.zip" target="_blank" rel="noopener">macOS (.zip)</a>
					<a class="pamana-dl-link secondary" href="https://github.com/Laravel09/Pamana-Field-of-Promises/releases/latest/download/PAMANA-Fields-of-Promise-Linux.zip" target="_blank" rel="noopener">Linux (.zip)</a>
				</div>
				<div class="pamana-qr-row">
					<div class="pamana-qr-box">
						<img src="qr_download_android_apk.png" alt="QR Code for Android APK Download">
						Scan: Android APK
					</div>
					<div class="pamana-qr-box">
						<img src="qr_download_releases.png" alt="QR Code for All Device Downloads">
						Scan: All Devices
					</div>
				</div>
				<p style="font-size:11.5px;margin-bottom:10px;"><strong>iPhone / iPad (iOS):</strong> Open this page in Safari &rarr; tap <strong>Share</strong> &rarr; <strong>Add to Home Screen</strong>.<br><a href="https://github.com/Laravel09/Pamana-Field-of-Promises/releases/latest" target="_blank" rel="noopener" style="color:#ffe27a;">Open GitHub Releases Page</a></p>
				<button id="pamana-dl-close" type="button">Back to Game</button>
			</div>
		</div>
		<div id="pamana-top-bar">
			<button id="pamana-fs-btn" type="button" aria-label="Toggle Fullscreen">&#x26F6; Fullscreen</button>
			<button id="pamana-dl-btn" type="button" aria-label="Download App or Scan QR">&#x2B07; Get App / QR</button>
		</div>

		<script>
// Responsive Web Display Settings controller (supports Auto full-window, 1x/1.5x/2x crisp 16:9 canvas scale, and Fullscreen).
(function () {
	const PRESETS = {
		1: [640, 360],
		2: [960, 540],
		3: [1280, 720],
	};
	window.__pamanaWebScale = 0;

	function getWebViewportSize(scaleId) {
		const vw = Math.max(320, Math.floor(window.innerWidth || 640));
		const vh = Math.max(180, Math.floor(window.innerHeight || 360));
		const inFs = !!(document.fullscreenElement || document.webkitFullscreenElement);
		if (inFs || !PRESETS[scaleId]) {
			return [vw, vh, false];
		}
		const [tw, th] = PRESETS[scaleId];
		const availW = Math.max(320, vw - 16);
		const availH = Math.max(180, vh - 16);
		if (tw <= availW && th <= availH) {
			return [tw, th, true];
		}
		const k = Math.max(20, Math.min(Math.floor(availW / 16), Math.floor(availH / 9)));
		return [k * 16, k * 9, true];
	}

	window.__pamanaIsWebScaleAvailable = function (scaleId) {
		if (!PRESETS[scaleId] || scaleId <= 1) return true;
		const [tw, th] = PRESETS[scaleId];
		const availW = Math.floor((window.innerWidth || 640) - 16);
		const availH = Math.floor((window.innerHeight || 360) - 16);
		return tw <= availW && th <= availH;
	};

	window.__pamanaGetWebScaleSize = function (scaleId) {
		const [w, h] = getWebViewportSize(scaleId);
		return w + 'x' + h;
	};

	window.__pamanaApplyWebViewport = function (optScale) {
		if (typeof optScale === 'number') {
			window.__pamanaWebScale = optScale;
		}
		const canvas = document.getElementById('canvas');
		if (!canvas) return;
		const [w, h, framed] = getWebViewportSize(window.__pamanaWebScale);
		const dpr = window.devicePixelRatio || 1;
		canvas.style.position = 'relative';
		canvas.style.width = w + 'px';
		canvas.style.height = h + 'px';
		canvas.width = Math.max(1, Math.floor(w * dpr));
		canvas.height = Math.max(1, Math.floor(h * dpr));
		if (framed) {
			canvas.classList.add('pamana-windowed-frame');
		} else {
			canvas.classList.remove('pamana-windowed-frame');
		}
	};

	window.__pamanaSetWebScale = function (scaleId) {
		window.__pamanaApplyWebViewport(scaleId);
		window.dispatchEvent(new Event('resize'));
	};

	window.__pamanaSetWebFullscreen = function (enable) {
		const rootEl = document.documentElement;
		const inFs = !!(document.fullscreenElement || document.webkitFullscreenElement);
		if (enable && !inFs) {
			const req = rootEl && (rootEl.requestFullscreen || rootEl.webkitRequestFullscreen);
			if (req) {
				Promise.resolve(req.call(rootEl)).then(function () {
					window.__pamanaApplyWebViewport();
				}).catch(function () {});
			}
		} else if (!enable && inFs) {
			const ex = document.exitFullscreen || document.webkitExitFullscreen;
			if (ex) {
				Promise.resolve(ex.call(document)).then(function () {
					window.__pamanaApplyWebViewport();
				}).catch(function () {});
			}
		} else {
			window.__pamanaApplyWebViewport();
		}
	};

	window.addEventListener('resize', function () { window.__pamanaApplyWebViewport(); });
	document.addEventListener('fullscreenchange', function () {
		window.__pamanaApplyWebViewport();
		window.dispatchEvent(new Event('resize'));
	});
	document.addEventListener('webkitfullscreenchange', function () {
		window.__pamanaApplyWebViewport();
		window.dispatchEvent(new Event('resize'));
	});
	window.__pamanaApplyWebViewport(0);
}());

// Clean Web Quit handler: attempts to close the browser tab, and falls back to a Heritage Goodbye screen (never freezes).
window.__pamanaQuitWebGame = function () {
	try {
		if (document.fullscreenElement && document.exitFullscreen) {
			document.exitFullscreen().catch(function () {});
		}
	} catch (_) {}
	try { window.open('', '_self'); } catch (_) {}
	try { window.close(); } catch (_) {}
	const overlay = document.getElementById('pamana-goodbye-overlay');
	if (overlay) {
		overlay.style.display = 'flex';
	}
};

// Mobile UX helpers: rotate dismiss, goodbye play-again, touch-only fullscreen toggle, and first-tap WebAudio unlock.
(function () {
	const returnBtn = document.getElementById('pamana-goodbye-return');
	if (returnBtn) {
		returnBtn.addEventListener('click', function () {
			const overlay = document.getElementById('pamana-goodbye-overlay');
			if (overlay) overlay.style.display = 'none';
			window.location.reload();
		});
	}
	const dismissBtn = document.getElementById('pamana-rotate-dismiss');
	if (dismissBtn) {
		dismissBtn.addEventListener('click', function () {
			document.body.classList.add('pamana-rotate-dismissed');
		});
	}
	const dlBtn = document.getElementById('pamana-dl-btn');
	const dlOverlay = document.getElementById('pamana-download-overlay');
	const dlClose = document.getElementById('pamana-dl-close');
	if (dlBtn && dlOverlay) {
		dlBtn.addEventListener('click', function (e) {
			e.stopPropagation();
			dlOverlay.style.display = 'flex';
		});
		dlOverlay.addEventListener('click', function (e) {
			if (e.target === dlOverlay) dlOverlay.style.display = 'none';
		});
	}
	if (dlClose && dlOverlay) {
		dlClose.addEventListener('click', function (e) {
			e.stopPropagation();
			dlOverlay.style.display = 'none';
		});
	}
	function syncFsBodyClass() {
		const inFs = !!(document.fullscreenElement || document.webkitFullscreenElement);
		document.body.classList.toggle('pamana-in-fs', inFs);
	}
	document.addEventListener('fullscreenchange', syncFsBodyClass);
	document.addEventListener('webkitfullscreenchange', syncFsBodyClass);
	syncFsBodyClass();
	const isTouchDevice = (window.matchMedia && window.matchMedia('(pointer: coarse)').matches)
		|| (navigator.maxTouchPoints > 0)
		|| ('ontouchstart' in window);
	const fsBtn = document.getElementById('pamana-fs-btn');
	const rootEl = document.documentElement;
	if (fsBtn && isTouchDevice && rootEl && (rootEl.requestFullscreen || rootEl.webkitRequestFullscreen)) {
		fsBtn.style.display = 'inline-flex';
		function syncFsLabel() {
			const inFs = !!(document.fullscreenElement || document.webkitFullscreenElement);
			fsBtn.innerHTML = inFs ? '&#x2715; Exit Full' : '&#x26F6; Fullscreen';
		}
		fsBtn.addEventListener('click', function (e) {
			e.stopPropagation();
			const inFs = !!(document.fullscreenElement || document.webkitFullscreenElement);
			if (!inFs) {
				const fn = rootEl.requestFullscreen || rootEl.webkitRequestFullscreen;
				if (fn) {
					Promise.resolve(fn.call(rootEl)).then(function () {
						if (screen.orientation && screen.orientation.lock) {
							screen.orientation.lock('landscape').catch(function () {});
						}
					}).catch(function () {});
				}
			} else {
				const ex = document.exitFullscreen || document.webkitExitFullscreen;
				if (ex) Promise.resolve(ex.call(document)).catch(function () {});
			}
		});
		document.addEventListener('fullscreenchange', syncFsLabel);
		document.addEventListener('webkitfullscreenchange', syncFsLabel);
		syncFsLabel();
	}
	// Resume suspended AudioContexts on first mobile gesture (iOS Safari / Android Chrome policy)
	let audioUnlocked = false;
	function unlockMobileAudio() {
		if (audioUnlocked) return;
		audioUnlocked = true;
		try {
			const Ctx = window.AudioContext || window.webkitAudioContext;
			if (Ctx) {
				const tmp = new Ctx();
				if (tmp.state === 'suspended') tmp.resume().catch(function () {});
				setTimeout(function () { tmp.close().catch(function () {}); }, 250);
			}
		} catch (_) {}
	}
	window.addEventListener('touchstart', unlockMobileAudio, { passive: true, once: true });
	window.addEventListener('pointerdown', unlockMobileAudio, { passive: true, once: true });
}());

// Streaming chunked PCK loader so PAMANA's full resource pack loads cleanly within GitHub & Vercel 100 MB per-file limits.
(function () {
	const origFetch = window.fetch.bind(window);
	window.fetch = function (input, init) {
		const rawUrl = typeof input === 'string' ? input : (input && input.url ? input.url : '');
		let pathname = '';
		try {
			pathname = new URL(rawUrl, window.location.href).pathname;
		} catch (_) {
			pathname = rawUrl;
		}
		if (!pathname.endsWith('/index.pck') && pathname !== 'index.pck') {
			return origFetch(input, init);
		}
		const baseUrl = new URL('./', new URL(rawUrl, window.location.href)).href;
		return origFetch(new URL('pck_parts.json', baseUrl).href, { credentials: 'same-origin' })
			.then((res) => {
				if (!res.ok) throw new Error('Failed to load pck_parts.json: ' + res.status);
				return res.json();
			})
			.then((manifest) => {
				const parts = manifest.parts || [];
				const totalSize = manifest.totalSize || 0;
				const stream = new ReadableStream({
					async start(controller) {
						try {
							for (const partName of parts) {
								const partUrl = new URL(partName, baseUrl).href;
								let partRes = null;
								let lastErr = null;
								for (let attempt = 0; attempt < 3; attempt++) {
									try {
										partRes = await origFetch(partUrl, { credentials: 'same-origin' });
										if (partRes.ok) break;
										lastErr = new Error('HTTP ' + partRes.status + ' for ' + partName);
									} catch (e) {
										lastErr = e;
									}
									await new Promise((r) => setTimeout(r, 500 * (attempt + 1)));
								}
								if (!partRes || !partRes.ok) {
									throw lastErr || new Error('Failed to fetch ' + partName);
								}
								const reader = partRes.body.getReader();
								while (true) {
									const { done, value } = await reader.read();
									if (done) break;
									controller.enqueue(value);
								}
							}
							controller.close();
						} catch (err) {
							controller.error(err);
						}
					},
				});
				return new Response(stream, {
					status: 200,
					headers: {
						'Content-Type': 'application/octet-stream',
						'Content-Length': String(totalSize),
					},
				});
			});
	};
}());
		</script>
		<script src="index.js"></script>`;

function patchHtml() {
	if (!fs.existsSync(HTML_PATH)) {
		throw new Error('Missing web_build/index.html');
	}
	let html = fs.readFileSync(HTML_PATH, 'utf8');

	if (!html.includes('apple-mobile-web-app-capable')) {
		html = html.replace(
			/\s*<meta name="viewport"[^>]*>/,
			'\n' + MOBILE_META_BLOCK
		);
	}
	// Strip any prior PAMANA CSS/DOM injections so patch_web_build.mjs is 100% idempotent
	html = html.replace(/\nhtml, body \{\s*width: 100%;[\s\S]*?(?=\n\t\t<\/style>)/, '');
	html = html.replace(/\n\t\t<div id="pamana-rotate-overlay"[\s\S]*?<script src="index\.js"><\/script>/, '<script src="index.js"></script>');

	html = html.replace('</style>', MOBILE_CSS_BLOCK + '\n\t\t</style>');
	html = html.replace('<script src="index.js"></script>', MOBILE_DOM_AND_LOADER);

	fs.writeFileSync(HTML_PATH, html, 'utf8');
	console.log('[patch_web_build] Patched web_build/index.html with mobile UX, Download/QR modal & streaming chunked PCK loader.');
}

splitPck();
patchHtml();
