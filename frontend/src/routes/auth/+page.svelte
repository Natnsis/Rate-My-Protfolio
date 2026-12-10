<script lang="ts">
	import { onMount } from 'svelte';
	import { auth } from '$lib/auth.svelte';
	import { goto } from '$app/navigation';
	import ThemeToggle from '$lib/components/ThemeToggle.svelte';

	let authMode = $state<'signup' | 'signin'>('signup');
	let remember = $state(true);
	let username = $state('');
	let name = $state('');
	let email = $state('');
	let password = $state('');
	let submitting = $state(false);
	let usernameFocused = $state(false);
	let nameFocused = $state(false);
	let emailFocused = $state(false);
	let passwordFocused = $state(false);
	let passwordVisible = $state(false);
	let mockBroken = $state(false);

	let stars: HTMLDivElement;

	const isSignup = $derived(authMode === 'signup');
	const line = 'var(--df-line)';
	const primary = 'var(--df-primary)';

	$effect(() => {
		if (!auth.loading && auth.isAuthenticated) goto('/feed');
	});

	// Same starfield as the landing: one 1px element whose box-shadow list is the whole sky.
	onMount(() => {
		const out: string[] = [];
		for (let i = 0; i < 120; i++) {
			const a = (0.05 + Math.random() * 0.3).toFixed(2);
			out.push(
				`${(Math.random() * 100).toFixed(2)}vw ${(Math.random() * 100).toFixed(2)}vh 0 0 rgba(255,255,255,${a})`
			);
		}
		stars.style.boxShadow = out.join(',');
	});

	async function submit() {
		if (submitting) return;
		submitting = true;
		const ok = isSignup
			? await auth.register(username.trim(), email.trim(), password, name.trim())
			: await auth.login(email.trim(), password);
		submitting = false;
		if (ok) goto('/feed');
	}
</script>

<svelte:head><title>DevFolio — Sign Up / Login</title></svelte:head>

<div class="auth-stage">
	<div class="auth-stars" bind:this={stars}></div>

	<div class="auth-card">
		<ThemeToggle class="auth-theme" />
		<form
			onsubmit={(e) => {
				e.preventDefault();
				submit();
			}}
			class="auth-form"
		>
			<a href="/" class="auth-logo" aria-label="DevFolio home">
				<svg viewBox="0 0 48 48" fill="none" width="30" height="30" aria-hidden="true">
					<defs>
						<linearGradient
							id="auth-sw"
							x1="8"
							y1="8"
							x2="40"
							y2="40"
							gradientUnits="userSpaceOnUse"
						>
							<stop stop-color="#8ef4ff" />
							<stop offset=".5" stop-color="#35d8ff" />
							<stop offset="1" stop-color="#0a86d8" />
						</linearGradient>
						<linearGradient
							id="auth-sw2"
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
							stroke="url(#auth-sw2)"
							stroke-width="3.1"
							stroke-linecap="round"
							stroke-dasharray="58 30"
							stroke-dashoffset="14"
						/>
						<circle cx="41.4" cy="20.6" r="3.1" fill="#bff6ff" />
					</g>
					<circle cx="24" cy="24" r="6.6" fill="url(#auth-sw)" />
					<circle cx="24" cy="24" r="2.6" fill="#fff" />
				</svg>
				<span class="auth-wm">
					<span class="kick">RATE MY PORTFOLIO</span>
					<span class="name">DEVFOLIO</span>
				</span>
			</a>
			<div class="auth-tagline">
				{isSignup
					? 'Post your portfolio. Get honest feedback.'
					: 'Welcome back. Sign in to continue.'}
			</div>

			<div class="auth-toggle">
				<button
					type="button"
					onclick={() => (authMode = 'signup')}
					style="background:{isSignup ? primary : 'transparent'}; color:{isSignup
						? '#fff'
						: 'var(--df-muted)'};">Sign Up</button
				>
				<button
					type="button"
					onclick={() => (authMode = 'signin')}
					style="background:{isSignup ? 'transparent' : primary}; color:{isSignup
						? 'var(--df-muted)'
						: '#fff'};">Login</button
				>
			</div>

			<div class="auth-fields">
				{#if isSignup}
					<div class="auth-row">
						<div class:active={usernameFocused || username.length > 0} class="auth-field">
							<label for="username">Username</label>
							<input
								id="username"
								bind:value={username}
								onfocus={() => (usernameFocused = true)}
								onblur={() => (usernameFocused = false)}
								required
								minlength="3"
								placeholder={usernameFocused ? 'yourhandle' : 'Username'}
							/>
						</div>
						<div class:active={nameFocused || name.length > 0} class="auth-field">
							<label for="name">Name</label>
							<input
								id="name"
								bind:value={name}
								onfocus={() => (nameFocused = true)}
								onblur={() => (nameFocused = false)}
								placeholder={nameFocused ? 'Your name' : 'Name'}
							/>
						</div>
					</div>
				{/if}
				<div class:active={emailFocused || email.length > 0} class="auth-field">
					<label for="email">Email</label>
					<input
						id="email"
						type="email"
						bind:value={email}
						onfocus={() => (emailFocused = true)}
						onblur={() => (emailFocused = false)}
						required
						placeholder={emailFocused ? 'you@email.com' : 'Email'}
					/>
				</div>
				<div class:active={passwordFocused || password.length > 0} class="auth-field">
					<label for="password">Password</label>
					<input
						id="password"
						type={passwordVisible ? 'text' : 'password'}
						bind:value={password}
						onfocus={() => (passwordFocused = true)}
						onblur={() => (passwordFocused = false)}
						required
						minlength="8"
						placeholder={passwordFocused ? '••••••••••••' : 'Password'}
						style="padding-right:46px;"
					/>
					<button
						type="button"
						class="password-toggle"
						onclick={() => (passwordVisible = !passwordVisible)}
						aria-label={passwordVisible ? 'Hide password' : 'Show password'}
						aria-pressed={passwordVisible}
					>
						{#if passwordVisible}
							<svg viewBox="0 0 24 24" aria-hidden="true"
								><path
									d="M3 3l18 18M10.6 10.7a2 2 0 0 0 2.7 2.7M9.9 4.2A10.8 10.8 0 0 1 12 4c5.5 0 9.5 5.1 9.5 8s-1.3 3.5-3.1 5M6.2 6.2C3.9 7.9 2.5 10.3 2.5 12c0 2.9 4 8 9.5 8 1.5 0 2.8-.4 4-1"
								/></svg
							>
						{:else}
							<svg viewBox="0 0 24 24" aria-hidden="true"
								><path
									d="M2.5 12S6.5 4 12 4s9.5 8 9.5 8-4 8-9.5 8-9.5-8-9.5-8Z M12 15a3 3 0 1 0 0-6 3 3 0 0 0 0 6Z"
								/></svg
							>
						{/if}
					</button>
				</div>
			</div>

			{#if auth.error}
				<div class="auth-error" role="alert">
					{auth.error}
				</div>
			{/if}

			<button type="button" onclick={() => (remember = !remember)} class="auth-remember">
				<div
					style="width:18px; height:18px; border-radius:5px; flex-shrink:0; display:flex; align-items:center; justify-content:center; background:{remember
						? primary
						: 'var(--df-surface)'}; border:1.5px solid {remember ? 'transparent' : line};"
				>
					<svg
						width="11"
						height="11"
						viewBox="0 0 24 24"
						fill="none"
						stroke="white"
						stroke-width="3.4"
						style="opacity:{remember ? 1 : 0};"><path d="M20 6L9 17l-5-5"></path></svg
					>
				</div>
				<span style="font-size:13.5px;">Remember me</span>
			</button>

			<button type="submit" class="auth-submit" disabled={submitting} style="background:{primary};"
				>{submitting ? 'Please wait…' : isSignup ? 'Create Account' : 'Login'}</button
			>

			<div class="auth-terms">By continuing you agree to the Terms &amp; Community Guidelines.</div>
		</form>

		<div class="auth-visual">
			<div class="auth-badge">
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
				<b>Built by devs, for devs</b>
			</div>
			<div class="auth-headline">Honest feedback, tracked across every version you ship</div>
			<p class="auth-sub">
				Post every version you ship, and real developers score your UI, UX and code.
			</p>

			<div class="auth-browser">
				<div class="bar">
					<div class="dots">
						<i style="background:#ee5c62"></i><i style="background:#f6b719"></i><i
							style="background:#12c02f"
						></i>
					</div>
					<div class="omni">DevFolio - Community feedback</div>
				</div>
				<div class="page">
					{#if !mockBroken}
						<img
							src="/screenshots/shot-08.png"
							alt="DevFolio community feed with roasts, feedback and comments on portfolios"
							onerror={() => (mockBroken = true)}
						/>
					{/if}
				</div>
			</div>
		</div>
	</div>
</div>

<style>
	/* The whole page is one screen: the card is centred and capped at the viewport height, and
	   every vertical gap scales with the viewport (--gap) so short screens tighten instead of
	   scrolling. Only on a very short screen does the form panel itself scroll. */
	.auth-stage {
		--gap: clamp(8px, 1.9vh, 18px);
		--pad: clamp(16px, 3vh, 32px);
		position: relative;
		width: 100%;
		height: 100vh;
		height: 100svh;
		display: flex;
		align-items: center;
		justify-content: center;
		padding: var(--pad) 24px;
		box-sizing: border-box;
		overflow: hidden;
		color: var(--df-ink);
		font-family: var(--font-sans);
	}
	.auth-stars {
		position: absolute;
		left: 0;
		top: 0;
		width: 1px;
		height: 1px;
		border-radius: 50%;
	}

	.auth-card {
		position: relative;
		width: 100%;
		max-width: 960px;
		/* one fixed height for both modes so toggling Sign Up / Login doesn't make the card jump */
		height: min(100%, 540px);
		display: grid;
		grid-template-columns: minmax(0, 1fr) minmax(0, 1fr);
		border-radius: 28px;
		overflow: hidden;
		border: 1px solid rgba(255, 255, 255, 0.105);
		background: var(--df-surface);
		box-shadow:
			0 30px 80px rgba(0, 0, 0, 0.55),
			inset 0 1px 0 rgba(255, 255, 255, 0.04);
	}
	.auth-form {
		padding: calc(var(--pad) + 4px) clamp(24px, 4.5vw, 52px);
		display: flex;
		flex-direction: column;
		justify-content: center;
		gap: var(--gap);
		min-height: 0;
		overflow-y: auto;
		scrollbar-width: none;
	}

	.auth-logo,
	.auth-logo:hover {
		display: flex;
		align-items: center;
		justify-content: center;
		gap: 10px;
		color: var(--df-ink);
	}
	.auth-logo svg {
		filter: drop-shadow(0 0 6px rgba(60, 224, 255, 0.75));
	}
	.auth-wm {
		display: flex;
		flex-direction: column;
		line-height: 1;
	}
	.auth-wm .kick {
		font-size: 5.5px;
		font-weight: 600;
		letter-spacing: 0.12em;
		opacity: 0.92;
		margin: 0 0 3px 2px;
	}
	.auth-wm .name {
		font-size: 22px;
		font-weight: 900;
		letter-spacing: -0.01em;
	}
	.auth-tagline {
		text-align: center;
		font-size: 14px;
		color: var(--df-muted);
		margin-top: calc(var(--gap) * -0.5);
	}

	.auth-toggle {
		display: flex;
		gap: 4px;
		padding: 4px;
		border-radius: 16px;
		border: 1px solid rgba(255, 255, 255, 0.105);
		background: rgba(255, 255, 255, 0.015);
	}
	.auth-toggle button {
		flex: 1;
		padding: clamp(8px, 1.3vh, 11px) 0;
		border: 0;
		border-radius: 12px;
		font-family: inherit;
		font-size: 14px;
		font-weight: 500;
		cursor: pointer;
	}

	.auth-fields {
		display: flex;
		flex-direction: column;
		gap: clamp(12px, 1.9vh, 16px);
	}
	.auth-row {
		display: grid;
		grid-template-columns: 1fr 1fr;
		gap: 12px;
	}
	.auth-field {
		position: relative;
	}
	.auth-field input {
		width: 100%;
		box-sizing: border-box;
		height: clamp(44px, 6vh, 50px);
		padding: 0 14px;
		border-radius: 12px;
		border: 1px solid var(--df-line);
		font-size: 14px;
		outline: none;
		background: var(--df-surface);
		transition: border-color 150ms ease;
	}
	.auth-field input:focus {
		border-color: rgba(62, 200, 228, 0.6);
		box-shadow: 0 0 0 3px rgba(62, 200, 228, 0.12);
	}
	.auth-field label {
		position: absolute;
		z-index: 1;
		top: 50%;
		transform: translateY(-50%);
		left: 14px;
		padding: 0 4px;
		background: var(--df-surface);
		font-size: 14px;
		color: var(--df-muted);
		pointer-events: none;
		transition:
			top 150ms ease,
			font-size 150ms ease,
			color 150ms ease;
	}
	.auth-field.active label {
		top: 0;
		left: 12px;
		font-size: 11.5px;
	}
	.auth-field input::placeholder {
		color: transparent;
	}
	.auth-field.active input::placeholder {
		color: var(--df-muted);
	}

	.password-toggle {
		position: absolute;
		top: 50%;
		right: 12px;
		z-index: 2;
		display: grid;
		width: 28px;
		height: 28px;
		padding: 0;
		place-items: center;
		transform: translateY(-50%);
		border: 0;
		border-radius: 6px;
		background: transparent;
		color: var(--df-muted);
		cursor: pointer;
	}
	.password-toggle:hover,
	.password-toggle:focus-visible {
		color: var(--df-ink);
		background: var(--df-ink-soft);
		outline: none;
	}
	.password-toggle svg {
		width: 18px;
		height: 18px;
		fill: none;
		stroke: currentColor;
		stroke-linecap: round;
		stroke-linejoin: round;
		stroke-width: 1.8;
	}

	.auth-error {
		background: color-mix(in oklch, var(--df-red) 12%, transparent);
		border: 1px solid var(--df-red);
		color: var(--df-red);
		border-radius: 10px;
		padding: 9px 14px;
		font-size: 13px;
	}
	.auth-remember {
		font-family: inherit;
		display: flex;
		align-items: center;
		gap: 10px;
		align-self: flex-start;
		cursor: pointer;
		background: transparent;
		border: none;
		padding: 0;
		color: var(--df-ink);
	}
	.auth-terms {
		text-align: center;
		font-size: 12px;
		color: var(--df-muted);
		line-height: 1.5;
		margin-top: calc(var(--gap) * -0.4);
	}
	.auth-submit {
		display: block;
		flex-shrink: 0;
		height: clamp(44px, 6vh, 50px);
		border: none;
		border-radius: 14px;
		color: #fff;
		font-family: inherit;
		font-size: 15px;
		font-weight: 500;
		text-shadow: 0 1px 2px rgba(0, 20, 30, 0.5);
		cursor: pointer;
		transition:
			transform 0.25s,
			filter 0.25s;
	}
	.auth-submit:hover:not(:disabled) {
		transform: translateY(-1px);
		filter: brightness(1.12);
	}

	/* ---- right panel: the landing's badge, type and browser mock ---- */
	.auth-visual {
		position: relative;
		min-height: 0;
		padding: calc(var(--pad) + 8px) 40px 0;
		overflow: hidden;
		border-left: 1px solid rgba(255, 255, 255, 0.06);
		background:
			linear-gradient(
				180deg,
				rgba(25, 127, 255, 0) 30%,
				rgba(25, 127, 255, 0.06) 60%,
				rgba(25, 127, 255, 0.04) 100%
			),
			#05080f;
	}
	.auth-badge {
		position: relative;
		width: 220px;
		height: 39px;
		border-radius: 12px;
		border: 1px solid rgba(255, 255, 255, 0.115);
		background: linear-gradient(
			to top,
			rgba(190, 225, 255, 0.175) 0px,
			rgba(190, 225, 255, 0.075) 4px,
			rgba(255, 255, 255, 0.012) 9px
		);
	}
	.auth-badge i {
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
			#0b859d 4px,
			#004e66 8px,
			#012c3d 12px,
			#061125 16px,
			#060d16 29px
		);
		box-shadow:
			inset 1px 0 0 rgba(150, 220, 250, 0.4),
			inset -1px 0 0 rgba(150, 220, 250, 0.52),
			0 0 6px rgba(60, 190, 230, 0.2);
	}
	.auth-badge i svg {
		width: 14px;
		height: 16px;
		position: relative;
		top: -1px;
	}
	.auth-badge b {
		position: absolute;
		left: 45px;
		top: 0;
		height: 39px;
		display: flex;
		align-items: center;
		font-size: 13px;
		font-weight: 400;
		color: rgba(255, 255, 255, 0.94);
		white-space: nowrap;
	}
	.auth-headline {
		margin-top: clamp(14px, 2.6vh, 26px);
		font-size: clamp(22px, 3.4vh, 30px);
		font-weight: 900;
		line-height: 1.04;
		letter-spacing: -0.01em;
		text-transform: uppercase;
		text-shadow: 0 0 34px rgba(130, 180, 255, 0.22);
	}
	.auth-sub {
		margin: 14px 0 0;
		max-width: 340px;
		font-size: 13.5px;
		line-height: 1.6;
		color: #a9aeb5;
	}
	.auth-browser {
		position: absolute;
		left: 44px;
		right: -60px;
		bottom: 0;
		height: 46%;
		border-radius: 20px 20px 0 0;
		overflow: hidden;
		box-shadow: 0 -14px 44px rgba(0, 0, 0, 0.55);
		background: rgba(20, 20, 26, 0.82);
	}
	.auth-browser .bar {
		position: relative;
		height: 34px;
		background: linear-gradient(180deg, rgba(20, 24, 48, 0.48), rgba(15, 19, 38, 0.58));
	}
	.auth-browser .dots {
		position: absolute;
		left: 18px;
		top: 13px;
		display: flex;
		gap: 3px;
	}
	.auth-browser .dots i {
		width: 7.6px;
		height: 7.6px;
		border-radius: 50%;
	}
	.auth-browser .omni {
		position: absolute;
		left: 70px;
		top: 6px;
		width: 240px;
		height: 22px;
		border-radius: 5px;
		display: grid;
		place-items: center;
		background: rgba(9, 13, 26, 0.93);
		box-shadow: inset 0 0 0 1px rgba(255, 255, 255, 0.045);
		font-size: 9.5px;
		color: rgba(255, 255, 255, 0.72);
	}
	.auth-browser .page {
		position: absolute;
		left: 6px;
		right: 6px;
		top: 34px;
		bottom: 0;
		overflow: hidden;
		border-radius: 10px 10px 0 0;
		background: #f4f5f8;
	}
	.auth-browser .page img {
		display: block;
		width: 100%;
		height: auto;
	}

	@media (max-width: 820px) {
		.auth-card {
			grid-template-columns: minmax(0, 1fr);
			max-width: 440px;
		}
		.auth-visual {
			display: none;
		}
	}
	@media (max-width: 480px) {
		.auth-stage {
			padding: var(--pad) 14px;
		}
		.auth-card {
			border-radius: 22px;
		}
		.auth-form {
			padding: calc(var(--pad) + 2px) 20px;
		}
	}

	.auth-card :global(.auth-theme) {
		position: absolute;
		top: 16px;
		right: 16px;
		z-index: 3;
	}

	/* ---------- light theme ---------- */
	:global(:root[data-theme='light']) .auth-stars {
		display: none;
	}
	:global(:root[data-theme='light']) .auth-card {
		border-color: rgba(15, 23, 34, 0.08);
		box-shadow: 0 30px 70px -24px rgba(15, 23, 34, 0.3);
	}
	:global(:root[data-theme='light']) .auth-logo svg {
		filter: drop-shadow(0 0 4px rgba(10, 141, 176, 0.35));
	}
	:global(:root[data-theme='light']) .auth-toggle {
		border-color: var(--df-line);
		background: var(--df-ink-soft);
	}
	:global(:root[data-theme='light']) .auth-visual {
		border-left-color: rgba(15, 23, 34, 0.07);
		background:
			linear-gradient(
				180deg,
				rgba(25, 127, 255, 0) 30%,
				rgba(25, 127, 255, 0.08) 60%,
				rgba(25, 127, 255, 0.05) 100%
			),
			#eef3f9;
	}
	:global(:root[data-theme='light']) .auth-badge {
		border-color: rgba(15, 23, 34, 0.1);
		background: linear-gradient(
			to top,
			rgba(10, 141, 176, 0.14) 0px,
			rgba(255, 255, 255, 0.75) 9px
		);
	}
	:global(:root[data-theme='light']) .auth-badge b {
		color: #0f1722;
	}
	:global(:root[data-theme='light']) .auth-headline {
		text-shadow: none;
	}
	:global(:root[data-theme='light']) .auth-sub {
		color: #536070;
	}
	:global(:root[data-theme='light']) .auth-browser {
		box-shadow: 0 -14px 40px rgba(15, 23, 34, 0.16);
		background: rgba(255, 255, 255, 0.9);
	}
	:global(:root[data-theme='light']) .auth-browser .bar {
		background: linear-gradient(180deg, #eef2f7, #e6ebf2);
	}
	:global(:root[data-theme='light']) .auth-browser .omni {
		background: #fff;
		box-shadow: inset 0 0 0 1px rgba(15, 23, 34, 0.08);
		color: #536070;
	}
</style>
