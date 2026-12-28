// Opens pages that "neuc -web" made in a browser without a window, and looks at
// what they do. It needs Node 22 or later, and Chrome or Edge.
//
//   node check.mjs site shots [seconds]
//
// Each folder in site is a page. One with a window has to draw pictures, and
// none may show an error; but the page "error" has to show one, and the page
// "language" has to end with "passed". The screenshots go to shots. Then the
// page gets the size of a phone, and a finger drags over it: still no error, and
// the page "touch" has to see the movements of the finger and no others.
// The page "saved" opens again and again, also in two tabs, and has to find what it saved.
// BROWSER names the browser's program.
//
// On Windows it uses Playwright's chrome-headless-shell when that is installed
// (npx playwright install chromium-headless-shell). Edge does the same work, but
// its hidden windows stay in the Alt+Tab list until Explorer starts again.
import {spawn} from 'node:child_process';
import fs from 'node:fs';
import http from 'node:http';
import os from 'node:os';
import path from 'node:path';

const [site, shots, seconds = '4'] = process.argv.slice(2);
const wait = ms => new Promise(done => setTimeout(done, ms));

function headless_shell() {
	const folder = path.join(process.env.LOCALAPPDATA ?? '', 'ms-playwright');
	let found = [];
	try { found = fs.readdirSync(folder).filter(name => /^chromium_headless_shell-\d+$/.test(name)); } catch {}
	found.sort((a, b) => b.split('-')[1] - a.split('-')[1]); // the newest first
	for (const name of found)
		for (const program of ['chrome-headless-shell-win64/chrome-headless-shell.exe', 'chrome-win/headless_shell.exe'])
			if (fs.existsSync(path.join(folder, name, program))) return path.join(folder, name, program);
	console.log('no chrome-headless-shell, so this uses Edge, which leaves a window in the Alt+Tab list');
}

const browser = process.env.BROWSER ?? (process.platform === 'win32' ? headless_shell() : undefined) ?? {
	win32: 'C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe',
	darwin: '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome'
}[process.platform] ?? 'google-chrome';

const kinds = {'.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm'};
const server = http.createServer((request, reply) => {
	const file = path.join(site, path.normalize(decodeURI(request.url)));
	fs.readFile(file, (error, data) => {
		reply.writeHead(error ? 404 : 200, {'content-type': kinds[path.extname(file)] ?? 'application/octet-stream'});
		reply.end(data);
	});
});
await new Promise(done => server.listen(0, '127.0.0.1', done));
const address = `http://127.0.0.1:${server.address().port}`;

const profile = fs.mkdtempSync(path.join(os.tmpdir(), 'web-check-'));
const child = spawn(browser, ['--headless=new', '--no-first-run', '--no-sandbox', '--mute-audio', '--enable-unsafe-swiftshader',
	'--autoplay-policy=no-user-gesture-required', '--remote-debugging-port=0', `--user-data-dir=${profile}`,
	'--window-size=1300,900', 'about:blank'], {stdio: 'ignore'});
let port;
for (let i = 0; i < 150 && !port; i++) {
	await wait(200);
	try { port = fs.readFileSync(path.join(profile, 'DevToolsActivePort'), 'utf8').split('\n')[0]; } catch {}
}
if (!port) { console.log('the browser did not start'); child.kill(); process.exit(1); }

// Presses, drags and lifts; then two fingers, of which the first leaves.
// Returns what is wrong, or ''.
async function use_finger(page, send, log) {
	const value = async expression => (await send('Runtime.evaluate', {expression})).result?.value;
	const touch = async (type, ...points) => {
		await send('Input.dispatchTouchEvent', {type, touchPoints: points.map(([id, x, y]) => ({id, x, y}))});
		await wait(60);
	};
	// at this size the picture shrinks, so positions have fractions
	await send('Emulation.setDeviceMetricsOverride', {width: 852, height: 393, deviceScaleFactor: 1, mobile: true});
	await wait(300);
	const before = log.length;
	await touch('touchStart', [0, 500, 250]);
	for (let i = 1; i <= 8; i++) await touch('touchMove', [0, 500 - 5 * i, 250]);
	await touch('touchEnd');
	await wait(200);
	const dragged = log.length;
	await touch('touchStart', [0, 300, 100]);
	await touch('touchStart', [0, 300, 100], [1, 550, 300]);
	await touch('touchMove', [1, 550, 300]);
	await touch('touchMove', [1, 553, 300]);
	await touch('touchEnd');
	await wait(200);
	const message = await value('document.getElementById("message").textContent');
	if (message !== '') return `a finger makes an error: ${message ?? 'the page does not answer'}`;
	if (page !== 'touch') return '';

	const scale = 1280 / await value('document.getElementById("canvas").getBoundingClientRect().width');
	const moves = lines => lines.filter(line => line.startsWith('moved ')).map(line => line.split(' ').slice(1).map(Number));
	const drag = moves(log.slice(before, dragged)), all = moves(log.slice(before));
	const x = drag.reduce((sum, move) => sum + move[0], 0), y = drag.reduce((sum, move) => sum + move[1], 0);
	if (Math.abs(x + 40 * scale) > 4 || Math.abs(y) > 4) return `a drag of ${-40 * scale}, 0 came as ${x}, ${y}`;
	// (the fingers are 250 apart)
	if (all.some(move => Math.hypot(...move) > 100 * scale)) return 'a finger that lands or leaves counts as a movement';
	return log.slice(before).filter(line => line === 'pressed').length === 2 ? '' : 'not two presses';
}

async function look(page) {
	const tab = await (await fetch(`http://127.0.0.1:${port}/json/new?about:blank`, {method: 'PUT'})).json();
	const socket = new WebSocket(tab.webSocketDebuggerUrl);
	await new Promise(done => socket.onopen = done);
	const waiting = {}, log = [];
	let id = 0;
	socket.onmessage = message => {
		const data = JSON.parse(message.data);
		if (data.id) waiting[data.id](data.result ?? {});
		else if (data.method === 'Runtime.consoleAPICalled') log.push(data.params.args.map(a => a.value ?? a.description).join(' '));
		else if (data.method === 'Runtime.exceptionThrown') log.push(data.params.exceptionDetails.exception?.description ?? 'an exception');
	};
	const send = (method, params = {}) => Promise.race([
		new Promise(done => { waiting[++id] = done; socket.send(JSON.stringify({id, method, params})); }),
		wait(20000).then(() => ({}))]);
	await send('Runtime.enable');
	await send('Page.enable');
	await send('Page.addScriptToEvaluateOnNewDocument', {source:
		'{ const next = requestAnimationFrame; window.pictures = 0; window.requestAnimationFrame = f => next(t => { pictures++; f(t); }); }'});
	await send('Page.navigate', {url: `${address}/${page}/index.html`});
	let state;
	// a slow computer gets more time for the first pictures
	for (let i = 0; i < 10; i++) {
		await wait(seconds * 1000);
		const got = await send('Runtime.evaluate', {expression: `JSON.stringify({pictures, text: Module.showsText,
			message: document.getElementById("message").textContent, output: document.getElementById("output").textContent})`});
		state = got.result?.value ? JSON.parse(got.result.value) : undefined;
		if (state && (state.message || (state.text ? /^(passed|\d+ wrong)$/m.test(state.output) : state.pictures >= 60))) break;
	}
	let problem = '';
	if (!state) problem = 'the page does not answer';
	else if (page === 'error') problem = /^Run-time error: .*out of bounds/.test(state.message) ? '' : 'the page shows no error';
	else if (state.message) problem = 'the page shows an error';
	else if (state.text) problem = /^passed$/m.test(state.output) ? '' : 'the text has no "passed"';
	else if (state.pictures < 60) problem = 'too few pictures';
	const shot = await send('Page.captureScreenshot', {format: 'png'});
	if (shot.data) fs.writeFileSync(path.join(shots, page + '.png'), Buffer.from(shot.data, 'base64'));
	if (!problem && !state.text && page !== 'error') problem = await use_finger(page, send, log);
	const bad = log.filter(line => /^(ERROR|WARNING: SHADER)/m.test(line));
	if (!problem && bad.length) problem = 'raylib reports an error';
	console.log(`${problem ? 'FAILED ' : 'ok     '} ${page}${state && !state.text ? `, ${state.pictures} pictures` : ''}${problem && ': ' + problem}`);
	if (problem) console.log([state?.message, state?.output, ...log.slice(-15)].filter(Boolean).join('\n'));
	await fetch(`http://127.0.0.1:${port}/json/close/${tab.id}`);
	return !problem;
}

// The page "saved" does what its argument says, and tells what it found.
async function check_saved() {
	const visit = async (what, leave = true) => {
		const tab = await (await fetch(`http://127.0.0.1:${port}/json/new?about:blank`, {method: 'PUT'})).json();
		const socket = new WebSocket(tab.webSocketDebuggerUrl);
		await new Promise(done => socket.onopen = done);
		let answer;
		const answered = new Promise(done => answer = done);
		// (each waits for its answer: else the page can open before it gets its argument)
		const waiting = {};
		let id = 0;
		const send = (method, params = {}) => new Promise(done => {
			waiting[++id] = done;
			socket.send(JSON.stringify({id, method, params}));
		});
		const close = () => fetch(`http://127.0.0.1:${port}/json/close/${tab.id}`);
		socket.onmessage = message => {
			const data = JSON.parse(message.data);
			if (data.id) waiting[data.id]();
			if (data.method !== 'Runtime.consoleAPICalled') return;
			const text = data.params.args.map(a => a.value).join(' ');
			if (text.startsWith('found ')) answer(text.slice(6));
		};
		await send('Runtime.enable');
		await send('Page.enable');
		await send('Page.addScriptToEvaluateOnNewDocument', {source: `{ let kept; Object.defineProperty(window, 'Module', {
			get: () => kept, set: value => { kept = value; kept.arguments = [${JSON.stringify(what)}]; }}); }`});
		await send('Page.navigate', {url: `${address}/saved/index.html`});
		const text = await Promise.race([answered, wait(20000).then(() => 'no answer')]);
		if (leave) { await close(); return text; }
		return {text, close};
	};
	const steps = [];
	const step = async (what, wanted) => { const found = await visit(what); if (found !== wanted) steps.push(`${what}: ${found}, not ${wanted}`); };
	await step('one', 'one 0 two 0 file no');
	await step('one', 'one 5 two 0 file no');  // each page closes right after it saved
	const other = await visit('', false);      // a tab that knows nothing of what comes
	await step('two', 'one 10 two 0 file no');
	await step('file', 'one 10 two 7 file no');
	await other.close();
	await step('move', 'one 10 two 7 file yes');
	await step('delete', 'one 10 two 7 file moved');
	await step('', 'one 10 two 7 file no');
	console.log(steps.length ? `FAILED  saved again: ${steps.join('; ')}` : 'ok      saved again');
	return !steps.length;
}

fs.mkdirSync(shots, {recursive: true});
let failed = 0;
for (const page of fs.readdirSync(site).sort())
	if (fs.existsSync(path.join(site, page, 'index.html')) && !await look(page)) failed++;
if (fs.existsSync(path.join(site, 'saved', 'index.html')) && !await check_saved()) failed++;
server.close();
child.kill();
await wait(500);
try { fs.rmSync(profile, {recursive: true, force: true}); } catch {}
process.exit(failed ? 1 : 0);
