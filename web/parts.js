// How the game reaches the browser (tools/pack_vercel.py puts this in the page).
const PLAN = $PLAN;

function unpacked(stream) {
	if (!('DecompressionStream' in window)) {
		throw new Error('This browser is too old for the game. Please update it, or your phone, and try again.');
	}
	return stream.pipeThrough(new DecompressionStream('gzip'));
}

// 1. The engine and the title: handed to the loader when it asks for them.
const gameLoad = { got: 0, total: 0 };
window.gameLoad = gameLoad;
{
	const plainFetch = window.fetch.bind(window);
	Object.values(PLAN.first).forEach(function (f) { gameLoad.total += f.size; });
	window.fetch = async function (url, options) {
		const name = typeof url === 'string' ? url.split('/').pop() : '';
		if (!(name in PLAN.first)) {
			return plainFetch(url, options);
		}
		const answer = await plainFetch(PLAN.first[name].file, options);
		if (!answer.ok) {
			return answer;
		}
		const counted = answer.body.pipeThrough(new TransformStream({
			transform: function (chunk, out) {
				gameLoad.got += chunk.byteLength;
				out.enqueue(chunk);
			},
		}));
		const type = name.endsWith('.wasm') ? 'application/wasm' : 'application/octet-stream';
		return new Response(unpacked(counted), { status: 200, headers: { 'Content-Type': type } });
	};
}

// 2. The world, once the title is up, and after it the clothes of grown heroes;
//    scripts/ui/game_parts.gd is the other side.
const lot = (plan, home, then) => ({
	got: 0,
	total: plan.parts.reduce(function (sum, p) { return sum + p.size; }, 0),
	ready: false,
	failed: false,
	outdated: false, // the game was updated since this page was opened: its files are gone
	busy: false,
	whole: null,
	start: async function () {
		if (this.busy || this.ready || this.outdated) {
			return;
		}
		this.busy = true;
		this.failed = false;
		this.whole = this.whole || new Uint8Array(plan.size);
		const todo = plan.parts.filter(function (p) { return !p.done; });
		const lane = async () => {
			while (todo.length && !this.failed && !this.outdated) {
				await this.fetchPart(todo.shift());
			}
		};
		try {
			await Promise.all([lane(), lane(), lane()]);
			engine.copyToFS(home, this.whole.buffer);
			this.whole = null;
			this.ready = true;
		} catch (err) {
			console.warn(home + ' did not come through:', err);
			this.failed = true;
		}
		this.busy = false;
		if (this.ready && then) {
			then();
		}
	},
	fetchPart: async function (part) {
		for (let turn = 0; ; turn++) {
			let mine = 0;
			try {
				const answer = await fetch(part.file);
				if (!answer.ok) {
					this.outdated = this.outdated || answer.status === 404;
					throw new Error(part.file + ': ' + answer.status);
				}
				const reader = answer.body.getReader();
				const chunks = [];
				for (;;) {
					const next = await reader.read();
					if (next.done) {
						break;
					}
					chunks.push(next.value);
					mine += next.value.byteLength;
					this.got += next.value.byteLength;
				}
				const bytes = await new Response(unpacked(new Blob(chunks).stream())).arrayBuffer();
				this.whole.set(new Uint8Array(bytes), part.at);
				part.done = true;
				return;
			} catch (err) {
				this.got -= mine;
				if (turn >= 4 || this.failed || this.outdated) {
					throw err;
				}
				await new Promise(function (go) { setTimeout(go, 1000 * Math.pow(2, turn)); });
			}
		}
	},
});
window.kingdomFoes = lot(PLAN.foes, '/foes.pck');
window.kingdomGuild = lot(PLAN.guild, '/guild.pck'); // begun by game_parts.gd when somebody of them is to be seen
window.kingdom = lot(PLAN.kingdom, '/kingdom.pck', function () { window.kingdomFoes.start(); }); // when the hero nears the border: game_parts.gd
window.grownLooks = lot(PLAN.grown, '/grown.pck');
window.restOfGame = lot(PLAN.world, '/world.pck', function () { window.grownLooks.start(); });

// The level new heroes start at, 0 for the story's own beginning. Only the test link
// (tools/test_link.py) has another; scripts/world/test_hero.gd is the other side.
window.testHero = { level: 0 };

// 3. The music; autoload/AudioManager.gd says what to play and how loud.
window.gameMusic = {
	sound: null,
	loud: null,
	songs: {},
	want: '',
	on: null,
	load: function () {
		const Sound = window.AudioContext || window.webkitAudioContext;
		if (!Sound || this.sound) {
			return;
		}
		this.sound = new Sound();
		this.loud = this.sound.createGain();
		this.loud.gain.value = this.level;
		this.loud.connect(this.sound.destination);
		// a browser lets nothing be heard before the first touch or key
		const wake = () => {
			if (!document.hidden && this.sound.state !== 'running') {
				this.sound.resume().catch(function () { /* the next touch will do */ });
			}
		};
		['touchend', 'mousedown', 'keydown'].forEach(function (what) { window.addEventListener(what, wake, true); });
		document.addEventListener('visibilitychange', () => {
			if (document.hidden) {
				this.sound.suspend();
			} else {
				wake();
			}
		});
		wake();
		if (this.want) {
			this.play(this.want, 1.5);
		}
	},
	level: 0,
	volume: function (level) {
		this.level = level;
		if (this.loud) {
			this.loud.gain.setTargetAtTime(level, this.sound.currentTime, 0.02);
		}
	},
	play: async function (name, fade) {
		this.want = name;
		if (!this.sound || (this.on && this.on.name === name)) {
			return;
		}
		if (!this.songs[name]) {
			this.songs[name] = fetch(PLAN.music[name].file).then(function (r) {
				if (!r.ok) {
					throw new Error('music: ' + r.status);
				}
				return r.arrayBuffer();
			}).then((bytes) => this.sound.decodeAudioData(bytes));
		}
		let song;
		try {
			song = await this.songs[name];
		} catch (err) {
			delete this.songs[name];
			console.warn(err);
			return;
		}
		if (this.want !== name || (this.on && this.on.name === name)) {
			return; // another was chosen while this one came in
		}
		this.end(fade);
		const now = this.sound.currentTime;
		const source = this.sound.createBufferSource();
		const gain = this.sound.createGain();
		source.buffer = song;
		source.loop = true; // inside the song: see song() in pack_vercel.py
		source.loopStart = 0.25;
		source.loopEnd = 0.25 + PLAN.music[name].length;
		gain.gain.setValueAtTime(0.0001, now);
		gain.gain.linearRampToValueAtTime(1, now + fade);
		source.connect(gain).connect(this.loud);
		source.start(0, 0.5);
		this.on = { name: name, source: source, gain: gain, began: now, length: PLAN.music[name].length };
		Object.keys(this.songs).forEach((other) => { // one song unpacked is 60 MB
			if (other !== name) {
				delete this.songs[other];
			}
		});
	},
	at: function () { // where the song is, as the ear hears it
		if (!this.on || this.want !== this.on.name) {
			return -1;
		}
		const late = this.sound.outputLatency || this.sound.baseLatency || 0;
		return (0.25 + this.sound.currentTime - this.on.began - late) % this.on.length;
	},
	end: function (fade) {
		if (this.on) {
			const now = this.sound.currentTime;
			this.on.gain.gain.cancelScheduledValues(now);
			this.on.gain.gain.setValueAtTime(this.on.gain.gain.value, now);
			this.on.gain.gain.linearRampToValueAtTime(0, now + fade);
			this.on.source.stop(now + fade);
			this.on = null;
		}
	},
	stop: function (fade) {
		this.want = '';
		this.end(fade);
	},
};
