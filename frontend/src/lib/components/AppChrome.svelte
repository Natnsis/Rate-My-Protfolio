<script lang="ts">
	import {
		HouseIcon,
		CompassIcon,
		TrophyIcon,
		LightningIcon,
		ChatCircleIcon,
		UserIcon,
		BellIcon,
		SignOutIcon
	} from 'phosphor-svelte';
	import { auth } from '$lib/auth.svelte';

	import { apiFetch, getToken } from '$lib/api';
	import ThemeToggle from '$lib/components/ThemeToggle.svelte';
	import type { Notification } from '$lib/types';
	import { resolve } from '$app/paths';

	let {
		active = 'feed',
		initials = '··'
	}: {
		active?:
			| 'feed'
			| 'explore'
			| 'leaderboard'
			| 'aistudio'
			| 'roasts'
			| 'profile'
			| 'upload'
			| 'notifications';
		initials?: string;
	} = $props();

	let unread = $state(0);

	// Avatar menu (profile + log out): closes on outside click and Escape.
	let menuOpen = $state(false);
	let menuEl = $state<HTMLDivElement>();
	$effect(() => {
		if (!menuOpen) return;
		const onDown = (e: PointerEvent) => {
			if (menuEl && !menuEl.contains(e.target as Node)) menuOpen = false;
		};
		const onKey = (e: KeyboardEvent) => {
			if (e.key === 'Escape') menuOpen = false;
		};
		document.addEventListener('pointerdown', onDown);
		document.addEventListener('keydown', onKey);
		return () => {
			document.removeEventListener('pointerdown', onDown);
			document.removeEventListener('keydown', onKey);
		};
	});

	$effect(() => {
		if (!getToken()) return;
		let cancelled = false;
		apiFetch<Notification[]>('/notifications')
			.then((items) => {
				if (!cancelled) unread = items.filter((n) => !n.read).length;
			})
			.catch(() => {});
		return () => {
			cancelled = true;
		};
	});

	const railColor = 'var(--df-muted)';
	const railActiveBg = 'var(--df-accent-soft)';
	const railActiveColor = 'var(--df-accent-deep)';

	const items = [
		{ key: 'feed', href: '/feed', label: 'Feed', Icon: HouseIcon },
		{ key: 'explore', href: '/explore', label: 'Explore', Icon: CompassIcon },
		{ key: 'leaderboard', href: '/leaderboard', label: 'Leaderboard', Icon: TrophyIcon },
		{ key: 'aistudio', href: '/ai-studio', label: 'AI Studio', Icon: LightningIcon },
		{ key: 'roasts', href: '/roasts', label: 'Community Roasts', Icon: ChatCircleIcon }
	] as const;
</script>

<a
	href={resolve('/feed')}
	class="chrome-logo"
	style="position:fixed; top:24px; left:28px; z-index:20; display:flex; align-items:center; gap:9px;"
>
	<svg
		viewBox="0 0 48 48"
		fill="none"
		width="28"
		height="28"
		aria-hidden="true"
		style="filter:drop-shadow(0 0 6px rgba(60,224,255,.75));"
	>
		<defs>
			<linearGradient id="chrome-sw" x1="8" y1="8" x2="40" y2="40" gradientUnits="userSpaceOnUse">
				<stop stop-color="#8ef4ff" />
				<stop offset=".5" stop-color="#35d8ff" />
				<stop offset="1" stop-color="#0a86d8" />
			</linearGradient>
			<linearGradient
				id="chrome-sw2"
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
				stroke="url(#chrome-sw2)"
				stroke-width="3.1"
				stroke-linecap="round"
				stroke-dasharray="58 30"
				stroke-dashoffset="14"
			/>
			<circle cx="41.4" cy="20.6" r="3.1" fill="#bff6ff" />
		</g>
		<circle cx="24" cy="24" r="6.6" fill="url(#chrome-sw)" />
		<circle cx="24" cy="24" r="2.6" fill="#fff" />
	</svg>
	<span class="chrome-logo-text" style="display:flex; flex-direction:column; line-height:1;">
		<span
			style="font-size:5px; font-weight:600; letter-spacing:0.12em; opacity:0.92; margin:0 0 3px 2px;"
			>RATE MY PORTFOLIO</span
		>
		<span style="font-weight:900; font-size:18px; letter-spacing:-0.01em;">DEVFOLIO</span>
	</span>
</a>

<div
	class="chrome-pill"
	style="position:fixed; top:24px; right:28px; z-index:20; display:flex; align-items:center; gap:10px; background:var(--df-glass); border:1px solid var(--df-glass-line); -webkit-backdrop-filter:blur(16px) saturate(140%); backdrop-filter:blur(16px) saturate(140%); box-shadow:var(--df-glass-shadow); border-radius:999px; padding:6px 6px 6px 14px;"
>
	<ThemeToggle />
	<a
		href={resolve('/notifications')}
		style="position:relative; width:34px; height:34px; border-radius:50%; display:flex; align-items:center; justify-content:center;"
	>
		<BellIcon size={16} color="var(--df-muted)" weight="regular" />
		{#if unread > 0}
			<span
				style="position:absolute; top:1px; right:2px; background:var(--df-red); color:white; font-size:9px; font-weight:700; min-width:13px; height:13px; border-radius:50%; display:flex; align-items:center; justify-content:center; border:2px solid var(--df-surface); padding:0 2px;"
				>{unread > 99 ? '99+' : unread}</span
			>
		{/if}
	</a>
	<a
		href={resolve('/upload')}
		class="chrome-new-post"
		style="display:inline-flex; align-items:center; gap:5px; background:var(--df-primary); color:white; padding:9px 18px; border-radius:12px; font-weight:500; font-size:13px; white-space:nowrap;"
	>
		+<span class="chrome-new-post-label">New Post</span>
	</a>
	<div class="chrome-menu-wrap" bind:this={menuEl}>
		<button
			type="button"
			class="chrome-avatar"
			aria-label="Account menu"
			aria-haspopup="menu"
			aria-expanded={menuOpen}
			onclick={() => (menuOpen = !menuOpen)}
			style="width:34px; height:34px; border-radius:50%; background:var(--df-primary); color:white; display:flex; align-items:center; justify-content:center; font-family:inherit; font-size:12.5px; font-weight:600; letter-spacing:0.01em; border:none; padding:0; cursor:pointer;"
		>
			{initials}
		</button>
		{#if menuOpen}
			<div class="chrome-menu" role="menu">
				{#if auth.user}
					<div class="chrome-menu-who">
						<b>{auth.user.name || auth.user.username}</b>
						<span>@{auth.user.username}</span>
					</div>
				{/if}
				<a href={resolve('/profile')} role="menuitem" onclick={() => (menuOpen = false)}>
					<UserIcon size={16} weight="regular" /> Profile
				</a>
				<button
					type="button"
					role="menuitem"
					class="chrome-logout"
					onclick={() => {
						menuOpen = false;
						auth.logout();
					}}
				>
					<SignOutIcon size={16} weight="regular" /> Log out
				</button>
			</div>
		{/if}
	</div>
</div>

<div
	class="chrome-rail"
	style="position:fixed; left:28px; top:50%; transform:translateY(-50%); z-index:20; display:flex; flex-direction:column; align-items:center; gap:6px; background:var(--df-glass); border:1px solid var(--df-glass-line); -webkit-backdrop-filter:blur(16px) saturate(140%); backdrop-filter:blur(16px) saturate(140%); box-shadow:var(--df-glass-shadow); border-radius:16px; padding:10px 8px;"
>
	{#each items as { key, href, label, Icon } (key)}
		<a
			href={resolve(href)}
			title={label}
			style="width:40px; height:40px; border-radius:8px; display:flex; align-items:center; justify-content:center; background:{key ===
			active
				? railActiveBg
				: 'transparent'}; color:{key === active ? railActiveColor : railColor};"
		>
			<Icon size={18} weight="regular" />
		</a>
	{/each}
	<div style="width:26px; height:1px; background:var(--df-line); margin:4px 0;"></div>
	<a
		href={resolve('/profile')}
		title="Profile"
		style="width:40px; height:40px; border-radius:8px; display:flex; align-items:center; justify-content:center; background:{active ===
		'profile'
			? railActiveBg
			: 'transparent'}; color:{active === 'profile' ? railActiveColor : railColor};"
	>
		<UserIcon size={18} weight="regular" />
	</a>
</div>

<style>
	.chrome-menu-wrap {
		position: relative;
	}
	.chrome-menu {
		position: absolute;
		top: calc(100% + 12px);
		right: 0;
		z-index: 30;
		min-width: 200px;
		padding: 6px;
		border-radius: 14px;
		background: var(--df-surface);
		border: 1px solid var(--df-line);
		box-shadow: 0 18px 40px -12px rgb(0 0 0 / 45%);
	}
	:global(:root[data-theme='light']) .chrome-menu {
		box-shadow: 0 18px 40px -14px rgb(15 23 34 / 28%);
	}
	.chrome-menu-who {
		display: flex;
		flex-direction: column;
		gap: 2px;
		padding: 8px 10px 10px;
		margin-bottom: 4px;
		border-bottom: 1px solid var(--df-line);
		font-size: 13px;
	}
	.chrome-menu-who span {
		color: var(--df-muted);
		font-size: 12px;
	}
	.chrome-menu a,
	.chrome-menu button {
		display: flex;
		align-items: center;
		gap: 10px;
		width: 100%;
		padding: 9px 10px;
		border: none;
		border-radius: 9px;
		background: transparent;
		color: var(--df-ink);
		font-family: inherit;
		font-size: 13.5px;
		text-align: left;
		cursor: pointer;
	}
	.chrome-menu a:hover,
	.chrome-menu button:hover {
		background: var(--df-ink-soft);
		color: var(--df-ink);
	}
	.chrome-menu .chrome-logout,
	.chrome-menu .chrome-logout:hover {
		color: var(--df-red);
	}
	@media (max-width: 640px) {
		/* Phone: logo + actions become a top bar, navigation sits alone at the bottom. */
		.chrome-logo {
			top: 16px !important;
			left: 16px !important;
		}
		.chrome-pill {
			top: 10px !important;
			right: 12px !important;
			padding: 4px 4px 4px 6px !important;
			gap: 6px !important;
		}
		.chrome-new-post {
			padding: 7px 13px !important;
			font-size: 16px !important;
			line-height: 1;
		}
		.chrome-new-post-label {
			display: none;
		}
		.chrome-rail {
			left: 50% !important;
			top: auto !important;
			bottom: 14px !important;
			right: auto !important;
			transform: translateX(-50%) !important;
			flex-direction: row !important;
			border-radius: 999px !important;
			padding: 6px 8px !important;
			gap: 4px !important;
		}
		.chrome-rail > :global(a),
		.chrome-rail > :global(div) {
			width: auto !important;
			height: auto !important;
		}
		.chrome-rail > :global(a) {
			width: 38px !important;
			height: 38px !important;
		}
		.chrome-rail > :global(div) {
			width: 1px !important;
			height: 20px !important;
			margin: 0 2px !important;
		}
		/* keep the last bit of every page clear of the fixed bottom rail */
		:global(body:has(.chrome-rail)) {
			padding-bottom: 84px;
		}
	}
</style>
