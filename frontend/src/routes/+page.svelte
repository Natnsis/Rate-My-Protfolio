<script lang="ts">
	import { onMount } from 'svelte';
	import ThemeToggle from '$lib/components/ThemeToggle.svelte';

	const features = [
		{
			title: 'Version History',
			text: 'Every redesign becomes a new version on the same portfolio, not a separate post lost in the feed.'
		},
		{
			title: 'Structured Ratings',
			text: 'Separate scores for UI, UX and code, so feedback tells you exactly what to fix next.'
		},
		{
			title: 'AI Studio',
			text: 'Roast, feedback or suggestions on demand. Save the good ones or share them publicly.'
		},
		{
			title: 'Leaderboard',
			text: 'Every like counts toward your rank. Weekly and all-time boards keep the best work visible.'
		}
	];

	const steps = [
		{
			num: '01',
			title: 'Drop your portfolio URL',
			text: 'We grab the screenshot automatically, or you upload your own.'
		},
		{
			num: '02',
			title: 'Devs rate it',
			text: 'UI, UX and code scored separately by real developers.'
		},
		{
			num: '03',
			title: 'Ship a new version',
			text: 'v1, v2, v3; the timeline stays on one portfolio.'
		},
		{
			num: '04',
			title: 'Climb the leaderboard',
			text: 'Every like counts. Weekly and all-time boards keep the best portfolios visible.'
		}
	];

	const modes = [
		{
			name: 'Roast',
			sample:
				'Six competing accent colors and a CTA that whispers. Pick one brand color and mean it.'
		},
		{
			name: 'Feedback',
			sample:
				'Strong hierarchy and consistent spacing. Secondary text contrast is a touch low in dark mode.'
		},
		{
			name: 'Suggestions',
			sample: "Cut your shadow scale to two levels. Add empty and loading states, they're missing."
		}
	];

	// Ring creatives: real portfolio screenshots plus three typographic cards built from the copy above.
	type Shot = { v: 'plain' | 'ratings' | 'roast' | 'versions'; url?: string; t?: string };
	const SHOTS: Shot[] = [
		{ v: 'ratings' },
		{ v: 'plain', url: '/screenshots/shot-01.png', t: 'VERSION HISTORY' },
		{ v: 'plain', url: '/screenshots/shot-05.png', t: 'RATED BY DEVS' },
		{ v: 'roast' },
		{ v: 'plain', url: '/screenshots/shot-02.png', t: 'UI · UX · CODE' },
		{ v: 'plain', url: '/screenshots/shot-06.png', t: 'LEADERBOARD' },
		{ v: 'versions' },
		{ v: 'plain', url: '/screenshots/shot-03.png', t: 'AI STUDIO' },
		{ v: 'plain', url: '/screenshots/shot-07.png', t: 'FEEDBACK' },
		{ v: 'plain', url: '/screenshots/shot-09.png', t: 'SUGGESTIONS' }
	];

	// Ring geometry: the camera sits at the ring centre (perspective === R), so every card is
	// tangent to the cylinder and faces the camera; 37 cards, culled beyond ±42° (the back half).
	const R = 891;
	const N = 37;
	const STEP = 360 / N;
	const CULL = 42;
	const SPEED = 1.9;
	const cards = Array.from({ length: N }, (_, i) => SHOTS[i % SHOTS.length]);

	const CW = 1172;
	const TAB_MAX = 1080;
	const TAB_MIN = 701;
	const DW_MIN = 920;
	const BIAS = 1.1;

	let intro = $state(true);
	let menuOpen = $state(false);
	let broken = $state<boolean[]>(Array(N).fill(false));
	let mockBroken = $state(false);

	let stage: HTMLDivElement;
	let canvasEl: HTMLDivElement;
	let navEl: HTMLDivElement;
	let burgerEl: HTMLButtonElement;
	let linksEl: HTMLDivElement;
	let stA: HTMLDivElement;
	let stB: HTMLDivElement;
	let cardEls: HTMLDivElement[] = [];

	let k = 1;
	let mobile = false;
	let tablet = false;
	let tboost = 1;
	let phase = -2;

	const measureCtx =
		typeof document !== 'undefined' ? document.createElement('canvas').getContext('2d') : null;

	const byId = (id: string) => document.getElementById(id) as HTMLElement;

	function fontOf(el: HTMLElement) {
		const cs = getComputedStyle(el);
		return {
			css: `${cs.fontWeight} ${cs.fontSize} ${cs.fontFamily}`,
			size: parseFloat(cs.fontSize)
		};
	}

	// Layout width in design px; offsetWidth ignores transforms, so the scale k and any
	// in-flight entrance translate/scale never leak into the measurement.
	const inkWidth = (el: HTMLElement) => el.offsetWidth;

	function capRatio(el: HTMLElement) {
		if (!measureCtx) return 0.7;
		const cs = getComputedStyle(el);
		measureCtx.font = `${cs.fontWeight} 100px ${cs.fontFamily}`;
		return (measureCtx.measureText('H').actualBoundingBoxAscent || 70) / 100;
	}

	// Exact cap height, then either an exact ink width (tw) or a given horizontal squeeze (sx).
	// Returns the squeeze used so a sibling line can share it.
	function fitBox(el: HTMLElement, tw: number | null, tc: number, pre = '', sx = 1) {
		el.style.transform = pre;
		el.style.fontSize = tc / capRatio(el) + 'px';
		const s = tw ? tw / inkWidth(el) : sx;
		el.style.transform = `${pre} scaleX(${s})`.trim();
		return s;
	}

	function baseline(el: HTMLElement, y: number) {
		const f = fontOf(el);
		let A = f.size * 0.8;
		let D = f.size * 0.2;
		if (measureCtx) {
			measureCtx.font = f.css;
			const m = measureCtx.measureText('H');
			A = m.fontBoundingBoxAscent || A;
			D = m.fontBoundingBoxDescent || D;
		}
		el.style.top = y - ((f.size - (A + D)) / 2 + A) + 'px';
	}

	function centreLabel(btn: HTMLElement, el: HTMLElement, capPx: number) {
		el.style.top = '0px';
		const probe = document.createElement('i');
		probe.style.cssText = 'display:inline-block;width:0;height:0;vertical-align:baseline';
		el.appendChild(probe);
		const base = (probe.getBoundingClientRect().top - btn.getBoundingClientRect().top) / k;
		probe.remove();
		el.style.top = btn.offsetHeight / 2 - (base - capPx / 2) + BIAS + 'px';
	}

	const FITTED = ['h1a', 'h1b', 'sub1', 'sub2', 'badgeTxt', 'wmName', 'ctaLabel', 'vpLabel'];

	function layout() {
		if (!canvasEl) return;
		const links = Array.from(linksEl.children) as HTMLElement[];
		const cta2 = byId('cta2');

		if (mobile) {
			for (const id of FITTED) {
				const el = byId(id);
				el.style.fontSize = '';
				el.style.top = '';
				el.style.transform = '';
			}
			linksEl.style.fontSize = '';
			linksEl.style.transform = '';
			linksEl.style.gap = '';
			for (const a of links) a.style.fontSize = '';
			cta2.style.width = '';
			cta2.style.left = '';
			placeCards();
			return;
		}

		const T = tablet ? tboost : 1;
		// Our headline breaks as two near-equal lines; the longer one sets the squeeze for both.
		const sx = fitBox(byId('h1b'), 563.5 * T, 37.2 * T, 'translateX(-50%)');
		fitBox(byId('h1a'), null, 37.2 * T, 'translateX(-50%)', sx);
		baseline(byId('h1a'), 204.5);
		baseline(byId('h1b'), 258.5);
		fitBox(byId('sub1'), null, 8.4 * T, 'translateX(-50%)');
		fitBox(byId('sub2'), null, 8.4 * T, 'translateX(-50%)');
		baseline(byId('sub1'), 300.5);
		baseline(byId('sub2'), 316.5);

		const badgeTxt = byId('badgeTxt');
		fitBox(badgeTxt, null, 9.4 * T, 'translate(2px,-1px)');
		const room = (tablet ? 277 : 250) - 45 - 12;
		if (inkWidth(badgeTxt) > room) fitBox(badgeTxt, room, 9.4 * T, 'translate(2px,-1px)');

		const wm = byId('wmName');
		fitBox(wm, null, 11.4 * T, '', 0.92);
		baseline(wm, 38.5);

		const ctaLabel = byId('ctaLabel');
		fitBox(ctaLabel, null, 8.9 * T);
		const vpLabel = byId('vpLabel');
		fitBox(vpLabel, null, 9.5 * T);
		// The hero CTA carries a longer label than the reference, so it is sized around it
		// and kept centred on x=586.
		const w = Math.max(121, inkWidth(vpLabel) + 48);
		cta2.style.width = w + 'px';
		cta2.style.left = 586 - w / 2 + 'px';

		linksEl.style.transform = '';
		if (tablet) {
			linksEl.style.gap = '';
			for (const a of links) a.style.fontSize = '';
		} else {
			const fs = 7.9 / capRatio(links[0]);
			for (const a of links) a.style.fontSize = fs + 'px';
			// Four links instead of five: spread the row to the reference 317px span with the
			// gaps rather than stretching the glyphs.
			const inner = links.reduce((sum, a) => sum + a.offsetWidth, 0);
			const gap = Math.max(18, (317 - inner) / (links.length - 1));
			linksEl.style.gap = gap + 'px';
			const row = inner + gap * (links.length - 1);
			if (row > 317) linksEl.style.transform = `scaleX(${317 / row})`;
		}

		centreLabel(byId('ctaBtn'), ctaLabel, 8.9 * T);
		centreLabel(cta2, vpLabel, 9.5 * T);
		placeCards();
	}

	function resize() {
		if (!stage) return;
		const vw = stage.clientWidth;
		const vh = stage.clientHeight;
		mobile = vw <= 700;
		tablet = !mobile && vw <= TAB_MAX;
		if (vw > TAB_MAX) setMenu(false);
		const s = canvasEl.style;

		if (mobile) {
			k = 1;
			for (const p of ['--k', '--fill', '--stshift', '--sshift', '--rs']) s.removeProperty(p);
			layout();
			return;
		}

		let W = CW;
		let ramp = 0;
		if (tablet) {
			// Narrow the design window so type stops shrinking with the viewport; at 1080 this
			// returns exactly CW, so k is continuous across the breakpoint.
			W = DW_MIN + ((vw - TAB_MIN) * (CW - DW_MIN)) / (TAB_MAX - TAB_MIN);
			if (vh > vw * 1.15) W = Math.min(W, 900);
			ramp = Math.min(1, (TAB_MAX - vw) / 120);
		}
		tboost = 1 + 0.14 * ramp;
		// 560 rather than 657: fill the width and let the mock bleed off the bottom instead of
		// letterboxing the canvas.
		k = Math.min(vw / W, vh / 560);

		let fill = Math.max(0, vh / k - 657);
		let ss = 0;
		let rs = 1;
		let st = 0;
		if (tablet && fill > 0) {
			// Surplus height is shared three ways: the wheel and mock travel toward the foot,
			// the wheel grows (a closer camera), and the hero drops to sit optically centred.
			ss = Math.min(fill * 0.55, 420) * ramp;
			rs = 1 + Math.min(fill / 1100, 0.75) * ramp;
			const slack = 219.5 - 125 * rs + ss;
			st = Math.max(0, slack / 2 - 28) * ramp;
			fill -= ss;
		}
		s.setProperty('--k', String(k));
		s.setProperty('--fill', fill + 'px');
		s.setProperty('--stshift', st + 'px');
		s.setProperty('--sshift', ss + 'px');
		s.setProperty('--rs', String(rs));
		layout();
	}

	function placeCards() {
		for (let i = 0; i < N; i++) {
			const el = cardEls[i];
			if (!el) continue;
			const a = ((((i * STEP + phase) % 360) + 540) % 360) - 180;
			if (Math.abs(a) > CULL) {
				el.style.visibility = 'hidden';
				continue;
			}
			el.style.visibility = 'visible';
			const r = (a * Math.PI) / 180;
			const c = Math.cos(r);
			el.style.transform = `translate3d(${R * Math.sin(r)}px,0,${R * (1 - c)}px) rotateY(${-a}deg)`;
			el.style.filter = `brightness(${0.84 + 0.5 * (1 / c - 1)})`;
		}
	}

	function setMenu(open: boolean) {
		menuOpen = open;
	}

	function makeStars(el: HTMLDivElement, n: number, blur: number, lo: number, hi: number) {
		const out: string[] = [];
		for (let i = 0; i < n; i++) {
			const a = (lo + Math.random() * (hi - lo)).toFixed(2);
			out.push(
				`${(Math.random() * 100).toFixed(2)}vw ${(Math.random() * 100).toFixed(2)}vh ${blur}px 0 rgba(255,255,255,${a})`
			);
		}
		el.style.boxShadow = out.join(',');
	}

	// Entrance timeline. It animates the individual translate / scale / clip-path properties,
	// never `transform`, because transform already belongs to the type fitter and the ring loop:
	// the two compose instead of overwriting each other.
	function runIntro(reduced: boolean) {
		const settle = () => {
			for (const a of document.getAnimations())
				if (typeof a.id === 'string' && a.id.startsWith('intro:')) a.cancel();
			intro = false;
		};
		if (!intro || reduced || typeof Element.prototype.animate !== 'function') return settle();

		const D = innerWidth <= 700 ? 0.66 : 1;
		const EXPO = 'cubic-bezier(.16,1,.3,1)';
		const SOFT = 'cubic-bezier(.22,.61,.36,1)';
		const Y = (px: number) => `0 ${px * D}px`;
		let n = 0;
		let last: Animation | null = null;
		let lastEnd = 0;
		const play = (
			el: Element | null,
			from: Record<string, string | number>,
			dur: number,
			delay: number,
			ease: string
		) => {
			if (!el) return;
			const to: Record<string, string | number> = { opacity: 1 };
			if ('translate' in from) to.translate = '0 0';
			if ('scale' in from) to.scale = '1';
			if ('clipPath' in from) to.clipPath = 'inset(-30% 0 -30% 0)';
			const a = el.animate([from, to], { duration: dur, delay, easing: ease, fill: 'both' });
			a.id = 'intro:' + n++;
			if (dur + delay >= lastEnd) {
				lastEnd = dur + delay;
				last = a;
			}
		};
		const q = (s: string) => stage.querySelector(s);
		const wipe = 'inset(100% 0 -30% 0)';

		play(q('.nav'), { opacity: 0, translate: Y(-9) }, 620, 60, EXPO);
		play(q('.mark'), { opacity: 0, translate: Y(6) }, 520, 150, SOFT);
		play(q('.wm'), { opacity: 0, translate: Y(6) }, 520, 185, SOFT);
		stage
			.querySelectorAll('.links a')
			.forEach((a, i) => play(a, { opacity: 0, translate: Y(6) }, 460, 215 + i * 45, SOFT));
		play(q('.burger'), { opacity: 0, translate: Y(6) }, 460, 300, SOFT);
		play(q('.nav .btn'), { opacity: 0, translate: Y(6) }, 500, 400, SOFT);
		play(q('.badge'), { opacity: 0, translate: Y(11), scale: 0.985 }, 560, 270, EXPO);
		play(q('#h1a'), { opacity: 0, translate: Y(15), clipPath: wipe }, 900, 380, EXPO);
		play(q('#h1b'), { opacity: 0, translate: Y(15), clipPath: wipe }, 900, 470, EXPO);
		play(q('#sub1'), { opacity: 0, translate: Y(10) }, 620, 690, EXPO);
		play(q('#sub2'), { opacity: 0, translate: Y(10) }, 620, 745, EXPO);
		play(q('.cta2'), { opacity: 0, translate: Y(13), scale: 0.985 }, 620, 830, EXPO);
		// The wheel rises into depth, then the mock lands in front of it, echoing the real z-order.
		play(q('.wheel'), { opacity: 0, translate: Y(18), scale: 0.99 }, 950, 700, EXPO);
		play(q('.browser'), { opacity: 0, translate: Y(26) }, 900, 900, EXPO);

		const done = last as Animation | null;
		if (done) done.finished.then(settle).catch(settle);
		else settle();
	}

	onMount(() => {
		const failsafe = setTimeout(() => (intro = false), 4000);
		const reduced = matchMedia('(prefers-reduced-motion: reduce)');

		makeStars(stA, 150, 0, 0.05, 0.3);
		makeStars(stB, 18, 1.2, 0.35, 0.7);

		resize();
		runIntro(reduced.matches);

		let last = performance.now();
		let raf = 0;
		const tick = (t: number) => {
			const dt = Math.min((t - last) / 1000, 0.1);
			last = t;
			if (!reduced.matches) phase -= SPEED * dt;
			placeCards();
			raf = requestAnimationFrame(tick);
		};
		raf = requestAnimationFrame(tick);
		// A backgrounded tab must not jump the wheel when it comes back.
		const onVis = () => (last = performance.now());
		document.addEventListener('visibilitychange', onVis);

		addEventListener('resize', resize);
		visualViewport?.addEventListener('resize', resize);
		document.fonts?.ready.then(layout);
		const t1 = setTimeout(layout, 400);
		const t2 = setTimeout(layout, 1400);

		const onDocClick = (e: MouseEvent) => {
			if (menuOpen && !navEl.contains(e.target as Node)) setMenu(false);
		};
		const onKey = (e: KeyboardEvent) => {
			if (e.key === 'Escape' && menuOpen) {
				setMenu(false);
				burgerEl.focus();
			}
		};
		document.addEventListener('click', onDocClick);
		document.addEventListener('keydown', onKey);

		return () => {
			clearTimeout(failsafe);
			clearTimeout(t1);
			clearTimeout(t2);
			cancelAnimationFrame(raf);
			document.removeEventListener('visibilitychange', onVis);
			removeEventListener('resize', resize);
			visualViewport?.removeEventListener('resize', resize);
			document.removeEventListener('click', onDocClick);
			document.removeEventListener('keydown', onKey);
		};
	});
</script>

<svelte:head>
	<title>DevFolio — Let's Get Your Portfolio Rated</title>
	<noscript>
		<style>
			.lp.intro * {
				opacity: 1 !important;
				translate: none !important;
				scale: none !important;
				clip-path: none !important;
			}
		</style>
	</noscript>
</svelte:head>

<div class="lp" class:intro>
	<div class="stage" bind:this={stage}>
		<div class="bg"></div>
		<div class="stars" bind:this={stA}></div>
		<div class="stars" bind:this={stB}></div>

		<div class="canvas" bind:this={canvasEl}>
			<div class="nav" class:open={menuOpen} bind:this={navEl}>
				<a href="/" class="mark" aria-label="DevFolio home">
					<svg viewBox="0 0 48 48" fill="none" width="24" height="24">
						<defs>
							<linearGradient id="sw" x1="8" y1="8" x2="40" y2="40" gradientUnits="userSpaceOnUse">
								<stop stop-color="#8ef4ff" />
								<stop offset=".5" stop-color="#35d8ff" />
								<stop offset="1" stop-color="#0a86d8" />
							</linearGradient>
							<linearGradient
								id="sw2"
								x1="40"
								y1="10"
								x2="10"
								y2="40"
								gradientUnits="userSpaceOnUse"
							>
								<stop stop-color="#a6f7ff" />
								<stop offset="1" stop-color="#0f9ae0" stop-opacity=".25" />
							</linearGradient>
						</defs>
						<g transform="rotate(-32 24 24)">
							<ellipse
								cx="24"
								cy="24"
								rx="18.5"
								ry="9.6"
								stroke="url(#sw2)"
								stroke-width="3.1"
								stroke-linecap="round"
								stroke-dasharray="58 30"
								stroke-dashoffset="14"
							/>
							<circle cx="41.4" cy="20.6" r="3.1" fill="#bff6ff" />
						</g>
						<circle cx="24" cy="24" r="6.6" fill="url(#sw)" />
						<circle cx="24" cy="24" r="2.6" fill="#fff" />
					</svg>
				</a>
				<a href="/" class="wm" tabindex="-1">
					<span class="kick">RATE MY PORTFOLIO</span>
					<span class="name" id="wmName">DEVFOLIO</span>
				</a>

				<div class="navmenu" id="navmenu">
					<div class="links" id="links" bind:this={linksEl}>
						<a href="#why" onclick={() => setMenu(false)}>Why us</a>
						<a href="#how" onclick={() => setMenu(false)}>How it works</a>
						<a href="#ai" onclick={() => setMenu(false)}>AI Studio</a>
						<a href="/auth" onclick={() => setMenu(false)}>Sign In</a>
					</div>
					<a href="/auth" class="btn" id="ctaBtn" onclick={() => setMenu(false)}
						><span id="ctaLabel">Get started</span></a
					>
				</div>

				<button
					type="button"
					class="burger"
					aria-label="Opens menu"
					aria-controls="navmenu"
					aria-expanded={menuOpen}
					bind:this={burgerEl}
					onclick={() => setMenu(!menuOpen)}
				>
					<span></span><span></span><span></span>
				</button>
				<ThemeToggle class="lp-theme" />
			</div>

			<div class="stack">
				<div class="badge">
					<i>
						<svg viewBox="5 1 14 22" preserveAspectRatio="none" aria-hidden="true">
							<path
								d="M13.9 1.6 5.5 13.6a.7.7 0 0 0 .6 1.1h4.2l-1 7.7a.7.7 0 0 0 1.25.55l8.3-12.1a.7.7 0 0 0-.6-1.1h-4.2l1-7.7a.7.7 0 0 0-1.25-.55Z"
								fill="rgba(16,112,152,.72)"
								stroke="rgba(190,236,255,.6)"
								stroke-width="1.6"
								stroke-linejoin="round"
							/>
						</svg>
					</i>
					<b id="badgeTxt">Built by devs, for devs</b>
				</div>

				<h1 class="sr-only">Let's Get Your Portfolio Rated</h1>
				<div class="h1 l1" id="h1a" aria-hidden="true">Let's get your</div>
				<div class="h1" id="h1b" aria-hidden="true">Portfolio rated</div>

				<p class="sub s1" id="sub1">
					<b>Post every version you ship</b>, and real developers score
				</p>
				<p class="sub" id="sub2">your UI, UX and code. The result is feedback you can act on.</p>

				<a href="/auth" class="btn cta2" id="cta2"
					><span id="vpLabel">Post your first version</span></a
				>
			</div>

			<div class="showcase">
				<div class="wheel">
					{#each cards as d, i (i)}
						<div class="card" class:broken={broken[i]} bind:this={cardEls[i]}>
							{#if d.v === 'ratings'}
								<div class="fill" style="background:#efedea"></div>
								<div
									class="cv"
									style="top:20px;text-align:right;font-size:3.4px;letter-spacing:.15em;color:#8d9298"
								>
									STRUCTURED RATINGS
								</div>
								<div class="cv t-big" style="top:32px;font-size:14px;color:#16171b">Rated by</div>
								<div class="cv t-big" style="top:47px;font-size:14px;color:#e5202f">real devs</div>
								<div
									class="cv"
									style="top:76px;font-size:5.2px;font-weight:700;color:#16171b;line-height:1.7"
								>
									<div><b class="dot"></b>SCORED ON <b>UI</b></div>
									<div><b class="dot"></b>SCORED ON <b>UX</b></div>
									<div><b class="dot"></b>SCORED ON <b>CODE</b></div>
									<div style="margin-top:8px;font-weight:400;color:#5d6168;line-height:1.6">
										<b class="dot sq"></b>Feedback tells you exactly<br /><span
											style="margin-left:11px">what to fix next.</span
										>
									</div>
								</div>
								<svg
									class="ph"
									style="top:150px;bottom:0;background:none"
									viewBox="0 0 130 150"
									preserveAspectRatio="none"
								>
									<g
										stroke="#e5202f"
										stroke-width="8"
										fill="none"
										opacity=".92"
										stroke-linecap="square"
									>
										<path d="M14 20v70q0 22 22 22t22-22V20" />
										<path d="M84 20v92M104 20v92" />
									</g>
								</svg>
							{:else if d.v === 'roast'}
								<div
									class="fill"
									style="background:linear-gradient(158deg,#4a0c80 0%,#7a16a6 40%,#a81fc6 66%,#5c0e90 100%)"
								></div>
								<div
									class="fill"
									style="background:radial-gradient(44% 16% at 50% 62%, rgba(255,255,255,.92), rgba(255,255,255,0) 72%)"
								></div>
								<div
									style="position:absolute;left:-6px;right:-6px;top:44px;height:13px;background:#ff2d8a;transform:rotate(-2.6deg);box-shadow:0 4px 12px rgba(255,45,138,.5)"
								></div>
								<div
									style="position:absolute;left:0;right:0;top:45.5px;transform:rotate(-2.6deg);text-align:center;font-size:5.6px;font-weight:700;letter-spacing:.05em;color:#fff"
								>
									AI STUDIO · ON DEMAND
								</div>
								<div
									class="cv t-big"
									style="top:64px;font-size:24px;color:#fff;text-shadow:0 3px 0 rgba(84,9,124,.6)"
								>
									Get
								</div>
								<div
									class="cv t-big"
									style="top:87px;font-size:24px;color:#fff;text-shadow:0 3px 0 rgba(84,9,124,.6)"
								>
									Roasted
								</div>
								<div
									class="cv"
									style="top:216px;font-size:4.6px;line-height:1.7;color:rgba(255,255,255,.88)"
								>
									"Six competing accent colors and a CTA that whispers. Pick one brand color and
									mean it."
								</div>
							{:else if d.v === 'versions'}
								<div
									class="fill"
									style="background:linear-gradient(180deg,#0a2a4a,#0d3a63 50%,#08192b)"
								></div>
								<div
									class="cv"
									style="top:16px;font-size:4.2px;line-height:1.7;color:rgba(255,255,255,.82);width:74px"
								>
									Every redesign becomes a new version on the same portfolio, not a separate post
									lost in the feed.
								</div>
								<div
									style="position:absolute;right:10px;top:16px;font-size:5.4px;font-weight:600;color:#fff;opacity:.92"
								>
									✳ DevFolio
								</div>
								<div class="cv t-serif" style="top:120px;font-size:17px;color:#fff">
									v1 · v2 · v3
								</div>
								<div
									class="cv"
									style="top:146px;font-size:5.4px;font-weight:600;letter-spacing:.2em;color:#9fd8ff"
								>
									VERSION HISTORY
								</div>
							{:else}
								<div class="ph phf">
									<img alt="" src={d.url} onerror={() => (broken[i] = true)} />
								</div>
								<div
									class="fill"
									style="background:linear-gradient(180deg,rgba(4,8,16,0) 38%,rgba(4,8,16,.85) 68%)"
								></div>
								<div
									class="cv"
									style="top:150px;font-size:5.4px;font-weight:600;letter-spacing:.2em;color:#fff"
								>
									{d.t}
								</div>
							{/if}
							<div class="edge"></div>
						</div>
					{/each}
				</div>

				<div class="browser">
					<div class="bar">
						<div class="dots">
							<i style="background:#ee5c62"></i><i style="background:#f6b719"></i><i
								style="background:#12c02f"
							></i>
						</div>
						<div class="omni">
							<svg
								viewBox="0 0 24 24"
								fill="none"
								stroke="#fff"
								stroke-width="2.4"
								aria-hidden="true"
							>
								<circle cx="11" cy="11" r="7" /><path d="M20 20l-3.8-3.8" />
							</svg>
							<span>DevFolio - Community feedback</span>
						</div>
						<div class="tools" aria-hidden="true">
							<svg viewBox="0 0 24 24" fill="none" stroke="#fff" stroke-width="2">
								<path d="M12 16V4m0 0L8 8m4-4 4 4" /><path d="M4 15v5h16v-5" />
							</svg>
							<svg viewBox="0 0 24 24" fill="none" stroke="#fff" stroke-width="2.2"
								><path d="M12 5v14M5 12h14" /></svg
							>
							<svg viewBox="0 0 24 24" fill="none" stroke="#fff" stroke-width="2">
								<path d="M12 3 3 8l9 5 9-5-9-5Z" fill="#fff" opacity=".95" />
								<path d="M3 13l9 5 9-5" opacity=".55" />
							</svg>
						</div>
					</div>
					<div class="page" class:broken={mockBroken}>
						<img
							src="/screenshots/shot-08.png"
							alt="DevFolio community feed with roasts, feedback and comments on portfolios"
							onerror={() => (mockBroken = true)}
						/>
					</div>
				</div>
			</div>
		</div>
	</div>

	<section id="why" class="sec">
		<div class="wrap">
			<div class="kicker">/WHY DEVS POST HERE</div>
			<div class="split">
				<h2>Honest feedback, tracked across every version you ship</h2>
				<p class="lede">
					Whether it's your first portfolio or your fifth redesign, DevFolio keeps the whole history
					visible, so progress is something you can see and others can rate.
				</p>
			</div>
			<div class="rows">
				{#each features as f (f.title)}
					<div class="row" style="--c1:260px">
						<div class="rt">{f.title}</div>
						<div class="rd">{f.text}</div>
					</div>
				{/each}
			</div>
		</div>
	</section>

	<section id="how" class="sec">
		<div class="wrap">
			<div class="head">
				<div>
					<div class="kicker">/HOW IT WORKS</div>
					<h2 style="max-width:620px">Four steps from shipped to rated</h2>
				</div>
				<a href="/auth" class="btn lg"><span>Start posting</span></a>
			</div>
			<div class="rows">
				{#each steps as s (s.num)}
					<div class="row" style="--c1:90px">
						<div class="num">{s.num}</div>
						<div>
							<div class="rt" style="margin-bottom:4px">{s.title}</div>
							<div class="rd">{s.text}</div>
						</div>
					</div>
				{/each}
			</div>
		</div>
	</section>

	<section id="ai" class="sec ai">
		<div class="wrap">
			<div class="kicker">/AI STUDIO</div>
			<div class="split">
				<h2>Get roasted before the internet does it for you</h2>
				<p class="lede">
					Pick a portfolio, choose a mode, and get an instant critique. Keep it private, save it to
					your profile, or share it to Community Roasts.
				</p>
			</div>
			<div class="rows">
				{#each modes as m (m.name)}
					<div class="row" style="--c1:120px">
						<div class="rt">{m.name}</div>
						<div class="rd quote">"{m.sample}"</div>
					</div>
				{/each}
			</div>
		</div>
	</section>

	<section class="sec">
		<div class="wrap">
			<div class="kicker">/BY THE NUMBERS</div>
			<p class="note">
				Live platform stats go here once there are real numbers to show: members, versions shipped,
				ratings given. Nothing will be invented.
			</p>
		</div>
	</section>

	<section class="sec">
		<div class="wrap">
			<div class="kicker">/WHAT DEVS SAY</div>
			<div class="placeholder">
				Quotes from real members go here. Replace with a genuine testimonial once the community is
				live.
			</div>
		</div>
	</section>

	<section class="sec final">
		<div class="wrap split end">
			<h2 class="final-h">Ready to see what devs really think?</h2>
			<div>
				<p class="lede" style="margin-bottom:24px">
					Free to join. Post your first version in under two minutes.
				</p>
				<a href="/auth" class="btn lg"><span>Create your account</span></a>
			</div>
		</div>
	</section>

	<footer class="foot">
		<div class="wrap foot-in">
			<span class="brand">/DEVFOLIO</span>
			<div class="foot-links">
				<a href="/terms">Terms</a>
				<a href="/privacy">Privacy</a>
			</div>
			<span>© 2026 DevFolio. Built by devs, for devs.</span>
		</div>
	</footer>
</div>

<style>
	.lp {
		background: #020204;
		color: #fff;
		font-family: Poppins, Inter, system-ui, sans-serif;
		-webkit-font-smoothing: antialiased;
		min-height: 100vh;
	}
	.lp :global(*) {
		box-sizing: border-box;
	}
	.lp a,
	.lp a:hover {
		text-decoration: none;
		color: inherit;
	}
	.sr-only {
		position: absolute !important;
		width: 1px;
		height: 1px;
		margin: -1px;
		overflow: hidden;
		clip: rect(0 0 0 0);
		white-space: nowrap;
	}

	/* ---------- stage + scaled 1172x657 design canvas ---------- */
	.stage {
		position: relative;
		height: 100vh;
		height: 100svh;
		overflow: hidden;
		background: #020204;
	}
	.canvas {
		position: absolute;
		left: 50%;
		top: 0;
		width: 1172px;
		height: 657px;
		/* k = min(vw / W, vh / 560), written by resize() */
		transform: translateX(-50%) scale(var(--k, 1));
		transform-origin: 50% 0;
	}
	.canvas > * {
		position: absolute;
	}
	.stack {
		position: absolute;
		inset: 0;
		z-index: 300;
		pointer-events: none;
	}
	.stack > * {
		position: absolute;
		margin: 0;
		pointer-events: auto;
	}
	.navmenu {
		display: contents;
	}
	.burger {
		display: none;
	}

	.bg {
		position: absolute;
		inset: 0;
		background:
			linear-gradient(
				180deg,
				rgba(25, 127, 255, 0) 38%,
				rgba(25, 127, 255, 0.042) 54%,
				rgba(25, 127, 255, 0.052) 68%,
				rgba(25, 127, 255, 0.03) 100%
			),
			#020204;
	}
	.stars {
		position: absolute;
		left: 0;
		top: 0;
		width: 1px;
		height: 1px;
		border-radius: 50%;
		background: #fff;
	}

	/* ---------- nav pill ---------- */
	.nav {
		left: 247px;
		top: 3px;
		width: 678px;
		height: 64px;
		border-radius: 32px;
		z-index: 400;
		background: rgba(255, 255, 255, 0.008);
		border: 1px solid rgba(255, 255, 255, 0.105);
		-webkit-backdrop-filter: blur(16px) saturate(140%);
		backdrop-filter: blur(16px) saturate(140%);
		box-shadow: inset 0 1px 0 rgba(255, 255, 255, 0.03);
	}
	.mark {
		position: absolute;
		left: 21px;
		top: 19px;
		width: 24px;
		height: 24px;
		filter: drop-shadow(0 0 6px rgba(60, 224, 255, 0.75));
	}
	.mark svg {
		display: block;
		width: 100%;
		height: 100%;
	}
	.wm {
		position: absolute;
		left: 50px;
		top: 0;
		white-space: nowrap;
	}
	.wm .kick {
		position: absolute;
		left: 3px;
		top: 20px;
		font-size: 4.4px;
		font-weight: 600;
		letter-spacing: 0.1em;
		color: #fff;
		opacity: 0.92;
		line-height: 1;
	}
	.wm .name {
		position: absolute;
		left: 0;
		top: 26px;
		transform-origin: 0 50%;
		font-family: Poppins, sans-serif;
		font-weight: 900;
		font-size: 22px;
		line-height: 1;
		letter-spacing: -0.01em;
		color: #fff;
	}
	.links {
		position: absolute;
		left: 156px;
		top: 0;
		height: 62px;
		transform-origin: 0 50%;
		display: flex;
		align-items: center;
		gap: 24px;
	}
	.links a {
		font-size: 12.5px;
		font-weight: 400;
		color: rgba(255, 255, 255, 0.92);
		white-space: nowrap;
		transition: opacity 0.25s;
	}
	.links a:hover {
		opacity: 0.65;
		color: rgba(255, 255, 255, 0.92);
	}

	/* ---------- badge (pixel contract A) ---------- */
	.badge {
		left: 462px;
		top: 95px;
		width: 250px;
		height: 39px;
		border-radius: 12px;
		z-index: 300;
		border: 1px solid rgba(255, 255, 255, 0.115);
		background: linear-gradient(
			to top,
			rgba(190, 225, 255, 0.175) 0px,
			rgba(190, 225, 255, 0.128) 2px,
			rgba(190, 225, 255, 0.075) 4px,
			rgba(190, 225, 255, 0.026) 6px,
			rgba(255, 255, 255, 0.012) 9px,
			rgba(255, 255, 255, 0.012) 100%
		);
		-webkit-backdrop-filter: blur(12px);
		backdrop-filter: blur(12px);
		box-shadow: inset 0 1px 0 rgba(255, 255, 255, 0.035);
	}
	.badge i {
		position: absolute;
		left: 4px;
		top: 4px;
		width: 29px;
		height: 29px;
		border-radius: 8px;
		display: grid;
		place-items: center;
		background: linear-gradient(
			to top,
			#46afc8 0px,
			#35abc7 2px,
			#0b859d 4px,
			#026c84 6px,
			#004e66 8px,
			#053f58 10px,
			#012c3d 12px,
			#031a2a 14px,
			#061125 16px,
			#090f25 19px,
			#090c1c 23px,
			#060d16 29px
		);
		box-shadow:
			inset 1px 0 0 rgba(150, 220, 250, 0.4),
			inset -1px 0 0 rgba(150, 220, 250, 0.52),
			0 0 6px rgba(60, 190, 230, 0.2),
			0 3px 8px -5px rgba(90, 220, 255, 0.6);
	}
	.badge i svg {
		width: 14px;
		height: 16px;
		position: relative;
		top: -1px;
		left: 0px;
	}
	.badge b {
		position: absolute;
		left: 45px;
		transform-origin: 0 50%;
		top: 0;
		height: 39px;
		display: flex;
		align-items: center;
		font-size: 13px;
		font-weight: 400;
		color: rgba(255, 255, 255, 0.94);
		white-space: nowrap;
		padding-top: 1.5px;
	}

	/* ---------- hero type ---------- */
	.h1 {
		left: 586px;
		transform: translateX(-50%);
		white-space: nowrap;
		line-height: 1;
		font-family: Poppins, sans-serif;
		font-weight: 900;
		font-size: 54px;
		letter-spacing: -0.004em;
		word-spacing: 0.175em;
		text-transform: uppercase;
		color: #fff;
		text-shadow: 0 0 34px rgba(130, 180, 255, 0.22);
		z-index: 300;
	}
	.sub {
		left: 586px;
		transform: translateX(-50%);
		white-space: nowrap;
		line-height: 1;
		font-size: 13.2px;
		color: #a9aeb5;
		z-index: 300;
	}
	.sub b {
		font-weight: 600;
		color: #fff;
	}

	/* ---------- glow button (pixel contract B) ---------- */
	.btn {
		display: grid;
		place-items: center;
		color: #fff;
		position: relative;
		overflow: hidden;
		background: linear-gradient(
			to top,
			#9ad9ec 1px,
			#89dff0 2px,
			#79e0f1 3px,
			#61daef 4px,
			#3ec8e4 5px,
			#14a8c6 6px,
			#0596b3 7px,
			#038aa8 8px,
			#047796 9px,
			#006180 10px,
			#025066 12px,
			#0a4f5e 13px,
			#04465a 14px,
			#073746 16px,
			#0a2a37 18px,
			#0d212e 20px,
			#0f1824 24px,
			#0a121e 30px,
			#0a111d 34px,
			#0a111d 100%
		);
		box-shadow:
			inset 0 3px 3px -2px rgba(180, 228, 255, 0.1),
			inset 1px 0 0 rgba(255, 255, 255, 0.09),
			inset -1px 0 0 rgba(255, 255, 255, 0.09),
			var(--hair, 0 1px 0 rgba(152, 218, 234, 0.38)),
			1px 0 0 rgba(152, 218, 234, 0.17),
			-1px 0 0 rgba(152, 218, 234, 0.17),
			0 0 8px rgba(60, 190, 235, 0.1),
			0 2px 5px -3px rgba(90, 220, 255, 0.45);
		transition:
			transform 0.25s,
			box-shadow 0.25s,
			filter 0.25s;
	}
	.btn::before {
		content: '';
		position: absolute;
		left: 22%;
		right: 38%;
		top: 0.8px;
		height: 1.9px;
		z-index: 1;
		filter: blur(0.55px);
		background: linear-gradient(
			90deg,
			rgba(120, 225, 255, 0) 0%,
			rgba(120, 225, 255, 0.58) 34%,
			rgba(160, 240, 255, 0.74) 50%,
			rgba(120, 225, 255, 0.58) 66%,
			rgba(120, 225, 255, 0) 100%
		);
	}
	.btn::after {
		content: '';
		position: absolute;
		inset: 0;
		border-radius: inherit;
		pointer-events: none;
		z-index: 1;
		background:
			linear-gradient(90deg, rgba(200, 245, 255, 0.7), rgba(200, 245, 255, 0) 13px),
			linear-gradient(270deg, rgba(200, 245, 255, 0.7), rgba(200, 245, 255, 0) 13px);
		-webkit-mask: linear-gradient(
			to top,
			#000 0,
			#000 6px,
			rgba(0, 0, 0, 0.4) 12px,
			rgba(0, 0, 0, 0.15) 18px,
			rgba(0, 0, 0, 0.09) 24px,
			rgba(0, 0, 0, 0.02) 30px,
			rgba(0, 0, 0, 0.02) 100%
		);
		mask: linear-gradient(
			to top,
			#000 0,
			#000 6px,
			rgba(0, 0, 0, 0.4) 12px,
			rgba(0, 0, 0, 0.15) 18px,
			rgba(0, 0, 0, 0.09) 24px,
			rgba(0, 0, 0, 0.02) 30px,
			rgba(0, 0, 0, 0.02) 100%
		);
	}
	.btn span {
		position: relative;
		z-index: 2;
		display: block;
		line-height: 1;
		text-shadow: 0 1px 2px rgba(0, 20, 30, 0.5);
	}
	.lp .btn:hover {
		color: #fff;
		transform: translateY(-1px);
		filter: brightness(1.12);
		box-shadow:
			inset 0 1px 0 rgba(200, 245, 255, 0.6),
			inset 1px 0 0 rgba(170, 225, 255, 0.35),
			inset -1px 0 0 rgba(170, 225, 255, 0.35),
			0 6px 22px rgba(20, 180, 225, 0.55);
	}
	.nav .btn {
		position: absolute;
		left: 530.7px;
		top: 10.5px;
		width: 125.5px;
		height: 39.5px;
		border-radius: 14px;
		font-size: 14px;
		font-weight: 500;
		letter-spacing: -0.005em;
	}
	.nav .btn span {
		margin-top: 0;
	}
	.cta2 {
		position: absolute;
		left: 474px;
		top: 349px;
		width: 224px;
		height: 54.5px;
		--hair: 0 0 0 transparent;
		border-radius: 13px;
		font-size: 17px;
		font-weight: 500;
		letter-spacing: -0.01em;
		z-index: 300;
		white-space: nowrap;
	}
	.cta2::before {
		display: none;
	}
	.cta2 span {
		margin-top: 0;
	}

	/* ---------- 3D ring (.wheel: Tailwind owns .ring) ---------- */
	.showcase {
		position: absolute;
		left: 0;
		top: 0;
		width: 1172px;
		height: 0;
	}
	.wheel {
		position: absolute;
		left: 0;
		top: 0;
		width: 1172px;
		height: 657px;
		z-index: 5;
		perspective: 891px;
		perspective-origin: 586px 918px;
		transform-style: preserve-3d;
		pointer-events: none;
	}
	.card {
		position: absolute;
		left: 586px;
		top: 616px;
		width: 130px;
		height: 300px;
		margin: -150px 0 0 -65px;
		border-radius: 12px;
		overflow: hidden;
		background: #0d1117;
		box-shadow:
			0 24px 46px rgba(0, 0, 0, 0.6),
			0 3px 8px rgba(0, 0, 0, 0.5);
		backface-visibility: hidden;
		will-change: transform;
		visibility: hidden;
	}
	.card img {
		position: absolute;
		inset: 0;
		width: 100%;
		height: 100%;
		object-fit: cover;
		object-position: 30% 0;
	}
	.card .edge {
		position: absolute;
		inset: 0;
		border-radius: 12px;
		box-shadow:
			inset 0 0 0 1px rgba(255, 255, 255, 0.15),
			inset 0 16px 30px rgba(255, 255, 255, 0.05);
	}
	.card.broken img {
		display: none;
	}
	.cv {
		position: absolute;
		left: 0;
		right: 0;
		padding: 0 10px;
	}
	.fill {
		position: absolute;
		inset: 0;
	}
	.ph {
		position: absolute;
		left: 0;
		right: 0;
		overflow: hidden;
		background: linear-gradient(155deg, #2b3b50, #131c28 60%, #1d1526);
	}
	.phf {
		top: 0;
		bottom: 0;
	}
	.dot {
		display: inline-block;
		width: 4.5px;
		height: 4.5px;
		background: #e5202f;
		margin-right: 4px;
		transform: rotate(45deg) translateY(-1px);
	}
	.dot.sq {
		transform: none;
		width: 6.5px;
		height: 4.5px;
		border-radius: 1px;
	}
	.t-big {
		font-family: Poppins, sans-serif;
		font-weight: 900;
		text-transform: uppercase;
		line-height: 0.96;
		letter-spacing: -0.015em;
		white-space: nowrap;
		transform: scaleX(0.875);
		transform-origin: left center;
	}
	.t-serif {
		font-family: 'Playfair Display', serif;
		font-weight: 600;
		line-height: 1.02;
		letter-spacing: 0.01em;
		white-space: nowrap;
	}

	/* ---------- browser mock (in front of the ring) ---------- */
	.browser {
		position: absolute;
		left: 165px;
		top: 558px;
		width: 842px;
		height: calc(99px + var(--fill, 0px));
		border-radius: 28px 28px 0 0;
		overflow: hidden;
		z-index: 100;
		box-shadow: 0 -14px 44px rgba(0, 0, 0, 0.55);
	}
	.browser::before {
		content: '';
		position: absolute;
		left: 0;
		right: 0;
		top: 42px;
		bottom: 0;
		background: rgba(20, 20, 26, 0.82);
		z-index: 0;
	}
	.bar {
		position: absolute;
		left: 0;
		top: 0;
		width: 100%;
		height: 42px;
		background: linear-gradient(180deg, rgba(20, 24, 48, 0.48), rgba(15, 19, 38, 0.58));
		-webkit-backdrop-filter: blur(6px) saturate(112%);
		backdrop-filter: blur(6px) saturate(112%);
	}
	.dots {
		position: absolute;
		left: 27px;
		top: 16px;
		display: flex;
		gap: 2.6px;
	}
	.dots i {
		width: 7.6px;
		height: 7.6px;
		border-radius: 50%;
	}
	.omni {
		position: absolute;
		left: 246px;
		top: 7px;
		width: 336px;
		height: 26px;
		border-radius: 5px;
		background: rgba(9, 13, 26, 0.93);
		box-shadow: inset 0 0 0 1px rgba(255, 255, 255, 0.045);
		display: flex;
		align-items: center;
		justify-content: center;
		gap: 6px;
	}
	.omni svg {
		width: 9px;
		height: 9px;
		opacity: 0.72;
	}
	.omni span {
		font-size: 9.5px;
		color: rgba(255, 255, 255, 0.72);
		letter-spacing: 0.005em;
	}
	.tools {
		position: absolute;
		right: 27px;
		top: 14px;
		display: flex;
		align-items: center;
		gap: 4px;
		opacity: 0.9;
	}
	.tools svg {
		width: 11px;
		height: 12px;
	}
	.page {
		position: absolute;
		left: 7px;
		right: 6px;
		top: 42px;
		bottom: 0;
		background: #f4f5f8;
		overflow: hidden;
		border-radius: 10px 10px 0 0;
	}
	.page img {
		display: block;
		width: 100%;
		height: auto;
	}
	.page.broken img {
		display: none;
	}

	/* ---------- sections below the hero ---------- */
	.sec {
		padding: 72px 0;
		border-top: 1px solid rgba(255, 255, 255, 0.06);
	}
	.wrap {
		max-width: 1080px;
		margin: 0 auto;
		padding: 0 36px;
	}
	.kicker {
		font-size: 12px;
		font-weight: 500;
		letter-spacing: 0.08em;
		color: #6fd3ec;
		margin-bottom: 26px;
	}
	.sec h2 {
		margin: 0;
		font-size: clamp(28px, 3.5vw, 44px);
		font-weight: 800;
		line-height: 1.1;
		letter-spacing: -0.03em;
		text-wrap: pretty;
	}
	.split {
		display: grid;
		grid-template-columns: minmax(0, 1.45fr) minmax(0, 0.55fr);
		gap: 60px;
		align-items: start;
		margin-bottom: 52px;
	}
	.split.end {
		align-items: end;
		margin-bottom: 0;
	}
	.lede {
		margin: 0;
		font-size: 15px;
		line-height: 1.65;
		color: #a9aeb5;
		padding-top: 8px;
	}
	.head {
		display: flex;
		align-items: end;
		justify-content: space-between;
		gap: 40px;
		margin-bottom: 32px;
	}
	.rows {
		border-top: 1px solid rgba(255, 255, 255, 0.1);
	}
	.row {
		display: grid;
		grid-template-columns: var(--c1) minmax(0, 1fr);
		gap: 24px;
		align-items: start;
		padding: 20px 0;
		border-bottom: 1px solid rgba(255, 255, 255, 0.1);
	}
	.rt {
		font-size: 15px;
		font-weight: 600;
		letter-spacing: -0.01em;
	}
	.rd {
		font-size: 13.5px;
		line-height: 1.6;
		color: #a9aeb5;
		max-width: 560px;
	}
	.rd.quote {
		max-width: 640px;
	}
	.num {
		font-size: 12px;
		color: #6fd3ec;
		padding-top: 2px;
	}
	.ai {
		background: linear-gradient(180deg, rgba(25, 127, 255, 0.05), rgba(25, 127, 255, 0) 70%);
	}
	.note {
		margin: 0;
		border-top: 1px solid rgba(255, 255, 255, 0.1);
		padding-top: 20px;
		color: #a9aeb5;
		font-size: 14px;
		line-height: 1.6;
		max-width: 560px;
	}
	.placeholder {
		border: 1px dashed rgba(255, 255, 255, 0.16);
		border-radius: 12px;
		padding: 32px;
		color: #a9aeb5;
		font-size: 14px;
	}
	.final-h {
		font-size: clamp(26px, 3.4vw, 40px) !important;
	}
	.btn.lg {
		height: 50px;
		padding: 0 26px;
		border-radius: 14px;
		font-size: 15px;
		font-weight: 500;
		white-space: nowrap;
		width: max-content;
	}
	.foot {
		border-top: 1px solid rgba(255, 255, 255, 0.08);
		padding: 28px 0;
		font-size: 13px;
		color: #8a8f97;
	}
	.foot-in {
		display: flex;
		align-items: center;
		justify-content: space-between;
		gap: 16px;
		flex-wrap: wrap;
	}
	.brand {
		font-weight: 600;
		color: #fff;
		letter-spacing: 0.02em;
	}
	.foot-links {
		display: flex;
		gap: 20px;
	}
	.lp .foot-links a:hover {
		color: #fff;
	}

	/* ---------- entrance resting states ----------
	   Individual translate/scale/clip-path, never `transform`: transform is owned by the
	   type fitter and the ring loop, and these compose with it instead of colliding.
	   The trailing animation is a CSS failsafe should the script never run. */
	.lp.intro .nav {
		opacity: 0;
		translate: 0 -9px;
	}
	.lp.intro .mark,
	.lp.intro .wm,
	.lp.intro .links a,
	.lp.intro .nav .btn,
	.lp.intro .burger {
		opacity: 0;
		translate: 0 6px;
	}
	.lp.intro .badge {
		opacity: 0;
		translate: 0 11px;
		scale: 0.985;
	}
	.lp.intro .h1 {
		opacity: 0;
		translate: 0 15px;
		clip-path: inset(100% 0 -30% 0);
	}
	.lp.intro .sub {
		opacity: 0;
		translate: 0 10px;
	}
	.lp.intro .cta2 {
		opacity: 0;
		translate: 0 13px;
		scale: 0.985;
	}
	.lp.intro .wheel {
		opacity: 0;
		translate: 0 18px;
		scale: 0.99;
	}
	.lp.intro .browser {
		opacity: 0;
		translate: 0 26px;
	}
	.lp.intro
		:is(
			.nav,
			.mark,
			.wm,
			.links a,
			.nav .btn,
			.burger,
			.badge,
			.h1,
			.sub,
			.cta2,
			.wheel,
			.browser
		) {
		animation: lp-failsafe 0s 4s forwards;
	}
	@keyframes lp-failsafe {
		to {
			opacity: 1;
			translate: none;
			scale: none;
			clip-path: none;
		}
	}
	@media (prefers-reduced-motion: reduce) {
		.lp.intro
			:is(
				.nav,
				.mark,
				.wm,
				.links a,
				.nav .btn,
				.burger,
				.badge,
				.h1,
				.sub,
				.cta2,
				.wheel,
				.browser
			) {
			opacity: 1;
			translate: none;
			scale: none;
			clip-path: none;
		}
	}

	/* ---------- shared narrow-viewport nav (tablet + phone) ---------- */
	@media (max-width: 1080px) {
		.burger {
			display: grid;
			place-content: center;
			gap: 4px;
			position: absolute;
			right: 12px;
			top: 11px;
			width: 42px;
			height: 42px;
			padding: 0;
			border: 0;
			border-radius: 14px;
			background: transparent;
			cursor: pointer;
			-webkit-tap-highlight-color: transparent;
		}
		.burger span {
			display: block;
			width: 19px;
			height: 1.6px;
			border-radius: 2px;
			background: rgba(255, 255, 255, 0.92);
			transition:
				transform 0.28s cubic-bezier(0.4, 0, 0.2, 1),
				opacity 0.18s;
		}
		.burger:focus-visible {
			outline: 2px solid rgba(120, 225, 255, 0.7);
			outline-offset: 2px;
		}
		.nav.open .burger span:nth-child(1) {
			transform: translateY(5.6px) rotate(45deg);
		}
		.nav.open .burger span:nth-child(2) {
			opacity: 0;
		}
		.nav.open .burger span:nth-child(3) {
			transform: translateY(-5.6px) rotate(-45deg);
		}
		.navmenu {
			display: block;
			position: absolute;
			left: 0;
			right: 0;
			top: 74px;
			padding: 12px;
			border-radius: 22px;
			border: 1px solid rgba(255, 255, 255, 0.1);
			background: linear-gradient(180deg, rgba(11, 15, 22, 0.985), rgba(7, 10, 16, 0.99));
			-webkit-backdrop-filter: blur(18px) saturate(140%);
			backdrop-filter: blur(18px) saturate(140%);
			box-shadow:
				0 26px 60px rgba(0, 0, 0, 0.6),
				inset 0 1px 0 rgba(255, 255, 255, 0.05);
			opacity: 0;
			visibility: hidden;
			transform: translateY(-8px);
			transition:
				opacity 0.24s ease,
				transform 0.28s cubic-bezier(0.4, 0, 0.2, 1),
				visibility 0.28s;
		}
		.nav.open .navmenu {
			opacity: 1;
			visibility: visible;
			transform: none;
		}
		.links {
			position: static;
			display: flex;
			flex-direction: column;
			align-items: stretch;
			height: auto;
			gap: 2px !important;
			transform: none !important;
		}
		.links a {
			font-size: 15px;
			padding: 11px 14px;
			border-radius: 12px;
			color: rgba(255, 255, 255, 0.9);
			transition:
				background 0.2s,
				color 0.2s;
		}
		.nav .btn {
			position: static;
			width: 100%;
			height: 46px;
			margin-top: 10px;
			font-size: 15px;
		}
		.nav .btn span {
			margin-top: 3px;
		}
	}
	@media (hover: hover) and (max-width: 1080px) {
		.burger:hover span {
			background: #fff;
		}
		.links a:hover {
			background: rgba(255, 255, 255, 0.055);
			color: #fff;
			opacity: 1;
		}
	}
	@media (prefers-reduced-motion: reduce) {
		.navmenu,
		.burger span {
			transition: none;
		}
	}

	/* ---------- tablet 701–1080 ---------- */
	@media (min-width: 701px) and (max-width: 1080px) {
		.nav {
			left: 286px;
			width: 620px;
		}
		.badge {
			left: 448px;
			width: 277px;
		}
		.stack {
			transform: translateY(var(--stshift, 0px));
		}
		.showcase {
			transform: translateY(var(--sshift, 0px));
		}
		.wheel {
			transform: scale(var(--rs, 1));
			transform-origin: 586px 595px;
		}
	}

	/* ---------- phone ≤700: a genuine flow column ---------- */
	@media (max-width: 700px) {
		.stage {
			min-height: 640px;
		}
		.canvas {
			position: relative;
			left: auto;
			top: auto;
			width: 100%;
			height: 100%;
			transform: none;
			display: flex;
			flex-direction: column;
			align-items: center;
			padding: 0 20px;
		}
		.canvas > * {
			position: static;
		}
		.stack {
			display: contents;
		}
		.stack > * {
			position: static;
		}
		.nav {
			position: relative;
			left: auto;
			top: auto;
			width: 100%;
			max-width: 500px;
			height: 58px;
			margin-top: clamp(10px, 1.5vh, 15px);
			flex: 0 0 auto;
		}
		.mark {
			left: 16px;
			top: calc(50% - 13px);
			width: 26px;
			height: 26px;
		}
		.wm {
			left: 49px;
			top: 0;
			height: 100%;
		}
		.wm .kick {
			top: calc(50% - 15px);
			font-size: 5px;
			letter-spacing: 0.2em;
		}
		.wm .name {
			top: calc(50% - 9px);
			font-size: 18px;
			transform: scaleX(0.88);
			transform-origin: left center;
		}
		.burger {
			right: 8px;
			top: 7px;
			width: 44px;
			height: 44px;
		}
		.navmenu {
			top: 68px;
			padding: 12px;
		}
		.links a {
			font-size: 16px;
			padding: 12px 15px;
			border-radius: 12px;
		}
		.nav .btn {
			height: 48px;
			margin-top: 10px;
			font-size: 16px;
		}
		.badge {
			position: relative;
			left: auto;
			top: auto;
			margin-top: clamp(16px, 2.6vh, 26px);
			width: auto;
			max-width: 100%;
			height: 36px;
			flex: 0 0 auto;
			border-radius: 18px;
		}
		.badge b {
			position: relative;
			left: auto;
			top: auto;
			height: 36px;
			padding: 0 15px 0 42px;
			font-size: 12.5px;
		}
		.badge i {
			top: 4px;
			left: 4px;
			width: 28px;
			height: 28px;
		}
		.badge i svg {
			width: 13px;
			height: 19px;
		}
		.h1 {
			position: relative;
			left: auto;
			top: auto;
			transform: none;
			white-space: normal;
			text-align: center;
			font-size: clamp(29px, 8.4vw, 36px);
			line-height: 1.06;
			letter-spacing: -0.01em;
			text-wrap: balance;
		}
		.h1.l1 {
			margin-top: clamp(12px, 2.2vh, 20px);
		}
		.sub {
			position: relative;
			left: auto;
			top: auto;
			transform: none;
			white-space: normal;
			text-align: center;
			font-size: clamp(14px, 3.9vw, 15.5px);
			line-height: 1.5;
			max-width: 340px;
		}
		.sub.s1 {
			margin-top: clamp(10px, 1.8vh, 16px);
		}
		.cta2 {
			position: relative;
			left: auto;
			top: auto;
			margin-top: clamp(16px, 2.6vh, 26px);
			flex: 0 0 auto;
			width: auto;
			min-width: 158px;
			height: 52px;
			padding: 0 26px;
			font-size: 16px;
		}
		.showcase {
			position: relative;
			left: auto;
			top: auto;
			flex: 1 1 auto;
			width: 100%;
			height: auto;
			min-height: 224px;
		}
		/* the ring keeps its full 1172x657 3D geometry, just repositioned and clipped */
		.wheel {
			position: absolute;
			left: 50%;
			margin-left: -586px;
			top: -446px;
			bottom: auto;
			width: 1172px;
			height: 657px;
			transform-origin: 586px 466px;
			transform: scale(1.02);
		}
		.browser {
			position: absolute;
			left: 50%;
			transform: translateX(-50%);
			top: 212px;
			bottom: 0;
			width: calc(100% + 40px);
			height: auto;
			border-radius: 22px 22px 0 0;
		}
		.browser::before {
			top: 36px;
		}
		.bar {
			height: 36px;
		}
		.omni {
			left: 50%;
			transform: translateX(-50%);
			width: 58%;
			height: 24px;
			top: 6px;
		}
		.omni span {
			font-size: 9px;
		}
		.dots {
			top: 14px;
		}
		.tools {
			display: none;
		}
		.page {
			top: 36px;
		}

		.sec {
			padding: 56px 0;
		}
		.wrap {
			padding: 0 20px;
		}
		.split,
		.split.end {
			grid-template-columns: minmax(0, 1fr);
			gap: 20px;
		}
		.head {
			flex-direction: column;
			align-items: start;
			gap: 24px;
		}
		.row {
			grid-template-columns: minmax(0, 1fr);
			gap: 6px;
		}
	}

	/* ---------- theme switch: right of the nav bar; inside it, left of the burger, once the burger shows ---------- */
	.nav :global(.lp-theme) {
		position: absolute;
		left: 688px;
		top: 18px;
	}
	@media (max-width: 1080px) {
		.nav :global(.lp-theme) {
			left: auto;
			right: 64px;
		}
	}
	@media (max-width: 700px) {
		.nav :global(.lp-theme) {
			position: absolute;
			right: 60px;
			top: 15px;
		}
	}

	/* ---------- light theme: same composition on a pale sky; the glow buttons stay dark ---------- */
	:global(:root[data-theme='light']) .lp,
	:global(:root[data-theme='light']) .stage {
		background: #f4f7fb;
		color: #0f1722;
	}
	:global(:root[data-theme='light']) .bg {
		background:
			linear-gradient(
				180deg,
				rgba(25, 127, 255, 0) 30%,
				rgba(25, 127, 255, 0.07) 58%,
				rgba(25, 127, 255, 0.04) 100%
			),
			#f4f7fb;
	}
	:global(:root[data-theme='light']) .stars {
		display: none;
	}
	:global(:root[data-theme='light']) .nav {
		background: rgba(255, 255, 255, 0.72);
		border-color: rgba(15, 23, 34, 0.09);
		box-shadow: 0 10px 28px -14px rgba(15, 23, 34, 0.25);
	}
	:global(:root[data-theme='light']) .mark {
		filter: drop-shadow(0 0 4px rgba(10, 141, 176, 0.35));
	}
	:global(:root[data-theme='light']) .wm .kick,
	:global(:root[data-theme='light']) .wm .name,
	:global(:root[data-theme='light']) .brand {
		color: #0f1722;
	}
	:global(:root[data-theme='light']) .links a,
	:global(:root[data-theme='light']) .lp .links a:hover {
		color: #1d2735;
	}
	:global(:root[data-theme='light']) .badge {
		border-color: rgba(15, 23, 34, 0.1);
		background: linear-gradient(to top, rgba(10, 141, 176, 0.14) 0px, rgba(255, 255, 255, 0.7) 9px);
		box-shadow: 0 6px 18px -10px rgba(15, 23, 34, 0.25);
	}
	:global(:root[data-theme='light']) .badge b {
		color: #0f1722;
	}
	/* .lp a inherits the (now dark) page colour; the glow buttons keep their white label */
	:global(:root[data-theme='light']) .lp .btn,
	:global(:root[data-theme='light']) .lp .btn:hover,
	:global(:root[data-theme='light']) .lp .cta2 {
		color: #fff;
	}
	:global(:root[data-theme='light']) .h1 {
		color: #0b1220;
		text-shadow: 0 0 30px rgba(10, 141, 176, 0.12);
	}
	:global(:root[data-theme='light']) .sub,
	:global(:root[data-theme='light']) .lede,
	:global(:root[data-theme='light']) .rd,
	:global(:root[data-theme='light']) .note,
	:global(:root[data-theme='light']) .placeholder {
		color: #536070;
	}
	:global(:root[data-theme='light']) .sub b {
		color: #0f1722;
	}
	:global(:root[data-theme='light']) .card {
		background: #e9eef5;
		box-shadow:
			0 22px 40px -14px rgba(15, 23, 34, 0.35),
			0 3px 8px rgba(15, 23, 34, 0.12);
	}
	:global(:root[data-theme='light']) .card .edge {
		box-shadow: inset 0 0 0 1px rgba(15, 23, 34, 0.08);
	}
	:global(:root[data-theme='light']) .browser {
		box-shadow: 0 -14px 44px rgba(15, 23, 34, 0.18);
	}
	:global(:root[data-theme='light']) .browser::before {
		background: rgba(255, 255, 255, 0.9);
	}
	:global(:root[data-theme='light']) .bar {
		background: linear-gradient(180deg, #eef2f7, #e6ebf2);
	}
	:global(:root[data-theme='light']) .omni {
		background: #ffffff;
		box-shadow: inset 0 0 0 1px rgba(15, 23, 34, 0.08);
	}
	:global(:root[data-theme='light']) .omni span {
		color: #536070;
	}
	:global(:root[data-theme='light']) .omni svg,
	:global(:root[data-theme='light']) .tools svg {
		stroke: #536070;
	}
	:global(:root[data-theme='light']) .tools svg path[fill] {
		fill: #536070;
	}
	:global(:root[data-theme='light']) .sec,
	:global(:root[data-theme='light']) .foot {
		border-top-color: rgba(15, 23, 34, 0.08);
	}
	:global(:root[data-theme='light']) .rows,
	:global(:root[data-theme='light']) .row,
	:global(:root[data-theme='light']) .note {
		border-color: rgba(15, 23, 34, 0.1);
	}
	:global(:root[data-theme='light']) .placeholder {
		border-color: rgba(15, 23, 34, 0.18);
	}
	:global(:root[data-theme='light']) .kicker,
	:global(:root[data-theme='light']) .num {
		color: #0a8db0;
	}
	:global(:root[data-theme='light']) .ai {
		background: linear-gradient(180deg, rgba(25, 127, 255, 0.06), rgba(25, 127, 255, 0) 70%);
	}
	:global(:root[data-theme='light']) .foot {
		color: #5c6776;
	}
	:global(:root[data-theme='light']) .lp .foot-links a:hover {
		color: #0f1722;
	}
	@media (max-width: 1080px) {
		:global(:root[data-theme='light']) .burger span {
			background: #1d2735;
		}
		:global(:root[data-theme='light']) .navmenu {
			border-color: rgba(15, 23, 34, 0.1);
			background: rgba(255, 255, 255, 0.97);
			box-shadow: 0 26px 60px -20px rgba(15, 23, 34, 0.35);
		}
		:global(:root[data-theme='light']) .links a {
			color: #1d2735;
		}
	}
	@media (hover: hover) and (max-width: 1080px) {
		:global(:root[data-theme='light']) .burger:hover span {
			background: #0f1722;
		}
		:global(:root[data-theme='light']) .links a:hover {
			background: rgba(15, 23, 34, 0.05);
			color: #0f1722;
		}
	}
</style>
