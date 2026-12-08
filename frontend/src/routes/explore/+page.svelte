<script lang="ts">
	import AppChrome from '$lib/components/AppChrome.svelte';
	import Avatar from '$lib/components/Avatar.svelte';
	import {
		MagnifyingGlassIcon,
		ArrowClockwiseIcon,
		CaretDownIcon,
		StackIcon,
		HeartIcon,
		ChatCircleIcon,
		ArrowRightIcon,
		ArrowCounterClockwiseIcon,
		ArrowSquareOutIcon,
		XIcon
	} from 'phosphor-svelte';
	import { auth } from '$lib/auth.svelte';
	import { apiFetch, ApiError } from '$lib/api';
	import type { PortfolioSummary } from '$lib/types';

	const ink = 'var(--df-ink)';
	const line = 'var(--df-line)';
	const muted = 'var(--df-muted)';

	let filter = $state('All');
	let sortIndex = $state(0);
	let search = $state('');
	let shown = $state(6);
	let loading = $state(true);
	let errorMsg = $state('');
	let portfolios = $state<PortfolioSummary[]>([]);
	let previewUrl = $state<string | null>(null);
	let previewTitle = $state('');
	const resultCache = new Map<string, PortfolioSummary[]>();
	let activeRequest = 0;

	const tags = ['All', 'Web', 'Mobile', 'Design Systems', 'UI/UX', '3D', 'AI Tools', 'Backend'];
	const sorts = ['Latest', 'Most liked', 'Most versions'];
	const sortParams = ['latest', 'mostliked', 'mostversions'];

	const sortLabel = $derived(sorts[sortIndex]);
	const allShown = $derived(filter === 'All' || shown >= portfolios.length);
	const visible = $derived(filter === 'All' ? portfolios : portfolios.slice(0, shown));

	const placeholderHues = [252, 210, 172, 28, 322, 96];
	function placeholderHue(id: string | number) {
		const key = String(id);
		let hash = 0;
		for (let i = 0; i < key.length; i++) hash = (hash * 31 + key.charCodeAt(i)) | 0;
		return placeholderHues[Math.abs(hash) % placeholderHues.length];
	}

	$effect(() => {
		auth.requireAuth();
	});

	let searchTimeout: ReturnType<typeof setTimeout>;
	function onSearchInput(value: string) {
		search = value;
		clearTimeout(searchTimeout);
		searchTimeout = setTimeout(load, 300);
	}

	function openPreview(url: string, title: string) {
		previewUrl = url;
		previewTitle = title;
	}

	async function load() {
		errorMsg = '';
		shown = 6;
		const params = new URLSearchParams({ sort: sortParams[sortIndex], tag: filter, limit: '60' });
		if (search.trim()) params.set('search', search.trim());
		const requestKey = params.toString();
		const requestId = ++activeRequest;
		const cached = resultCache.get(requestKey);
		if (cached) {
			portfolios = cached;
			loading = false;
			return;
		}

		loading = true;
		try {
			const nextPortfolios = await apiFetch<PortfolioSummary[]>(`/portfolios?${params}`);
			if (requestId !== activeRequest) return;
			resultCache.set(requestKey, nextPortfolios);
			portfolios = nextPortfolios;
		} catch (err) {
			if (requestId === activeRequest) {
				errorMsg = err instanceof ApiError ? err.message : 'Could not load portfolios.';
			}
		} finally {
			if (requestId === activeRequest) loading = false;
		}
	}

	$effect(() => {
		filter;
		sortIndex;
		load();
	});
</script>

<svelte:head><title>Explore — DevFolio</title></svelte:head>

<svelte:window
	onkeydown={(event) => {
		if (event.key === 'Escape') previewUrl = null;
	}}
/>

<div
	style="width:100%; min-height:100vh; background:var(--df-bg); color:var(--df-ink); padding-left:76px;"
>
	<AppChrome active="explore" initials={auth.user?.initials} />

	<div class="page-container">
		<div class="explore-header">
			<div>
				<div
					style="font-family:var(--font-mono); font-size:12px; font-weight:500; letter-spacing:0.08em; color:var(--df-muted); margin-bottom:14px;"
				>
					CREATIVE MINDS, REAL WORK
				</div>
				<div
					style="font-size:clamp(26px, 3.4vw, 36px); font-weight:700; line-height:1.04; letter-spacing:-0.038em; text-wrap:pretty;"
				>
					Explore portfolios,<br /><span style="color:var(--df-muted);">not just projects.</span>
				</div>
				<div style="font-size:14.5px; color:var(--df-muted); margin-top:16px;">
					Discover talented developers and every version they ship.
				</div>
			</div>

			<div class="explore-controls">
				<div style="display:flex; gap:12px; margin-bottom:20px;">
					<div
						style="flex:1; min-width:0; display:flex; align-items:center; gap:10px; background:var(--df-surface); border:1px solid var(--df-line); border-radius:999px; padding:14px 20px;"
					>
						<MagnifyingGlassIcon size={17} color="var(--df-muted)" style="flex-shrink:0;" />
						<input
							value={search}
							oninput={(e) => onSearchInput(e.currentTarget.value)}
							placeholder="Search by name, skills, or stack..."
							style="flex:1; min-width:0; border:none; outline:none; font-size:14px; background:transparent; color:inherit;"
						/>
					</div>
					<button
						type="button"
						onclick={() => (sortIndex = (sortIndex + 1) % sorts.length)}
						style="font-family:inherit; display:flex; align-items:center; gap:12px; background:var(--df-surface); border:1px solid var(--df-line); border-radius:999px; padding:14px 20px; cursor:pointer; white-space:nowrap; color:var(--df-ink);"
					>
						<ArrowClockwiseIcon size={16} color="var(--df-muted)" />
						<span style="font-size:14px; font-weight:500;">{sortLabel}</span>
						<CaretDownIcon size={14} color="var(--df-muted)" />
					</button>
				</div>

				<div style="display:flex; gap:8px; flex-wrap:wrap;">
					{#each tags as label}
						<button
							type="button"
							onclick={() => (filter = label)}
							style="font-family:inherit; background:{filter === label
								? 'var(--df-primary)'
								: 'var(--df-surface)'}; color:{filter === label
								? 'white'
								: ink}; border:1px solid {filter === label
								? ink
								: line}; font-size:13px; font-weight:500; padding:9px 18px; border-radius:999px; cursor:pointer; white-space:nowrap;"
							>{label}</button
						>
					{/each}
				</div>
			</div>
		</div>

		{#if loading && portfolios.length === 0}
			<div class="explore-grid" aria-label="Loading portfolios" aria-busy="true">
				{#each Array(6) as _}
					<div class="explore-skeleton">
						<div class="explore-skeleton-media"></div>
						<div class="explore-skeleton-body">
							<div class="explore-skeleton-line title"></div>
							<div class="explore-skeleton-author">
								<div class="explore-skeleton-avatar"></div>
								<div>
									<div class="explore-skeleton-line short"></div>
									<div class="explore-skeleton-line tiny"></div>
								</div>
							</div>
							<div class="explore-skeleton-line stats"></div>
						</div>
					</div>
				{/each}
			</div>
		{:else if errorMsg}
			<div
				style="background:var(--df-surface); border-radius:8px; padding:40px; text-align:center; color:var(--df-red);"
			>
				{errorMsg}
			</div>
		{:else if portfolios.length === 0}
			<div
				style="background:var(--df-surface); border-radius:8px; padding:60px 24px; text-align:center; color:var(--df-muted);"
			>
				Nothing matches yet. Try a different tag or search.
			</div>
		{:else}
			<div class="explore-grid">
				{#each visible as ep}
					<a
						href={`/post/${ep.id}`}
						class="explore-card"
						style="display:flex; flex-direction:column; align-self:start; text-decoration:none; color:inherit;"
					>
						<div class="explore-card-media">
							{#if ep.latestVersion.projectUrl}
								<iframe
									src={ep.latestVersion.projectUrl}
									class="explore-card-live-preview"
									loading="lazy"
									tabindex="-1"
									title={`${ep.title} mini preview`}
								></iframe>
							{:else}
								<div class="explore-card-placeholder" style="--ph-hue:{placeholderHue(ep.id)};">
									<div class="explore-card-placeholder-initials">{ep.user.initials}</div>
								</div>
							{/if}
							{#if ep.likeCount > 200}
								<div class="explore-card-featured-badge">Featured</div>
							{/if}
						</div>

						<div class="explore-card-body">
							<div class="explore-card-title">{ep.title}</div>
							<div class="explore-card-author">
								<Avatar name={ep.user.name} size={42} />
								<div class="explore-card-person">
									<div style="font-size:14.5px; font-weight:600; letter-spacing:-0.015em;">
										{ep.user.name}
									</div>
									<div style="font-size:12.5px; color:var(--df-muted);">{ep.user.role}</div>
								</div>
								{#if ep.latestVersion.projectUrl}
									<button
										type="button"
										class="explore-card-action"
										onclick={(e) => {
											e.preventDefault();
											openPreview(ep.latestVersion.projectUrl!, ep.title);
										}}
										aria-label={`Preview ${ep.title}`}
									>
										Preview
										<ArrowSquareOutIcon size={13} color="currentColor" weight="regular" />
									</button>
								{/if}
							</div>

							{#if ep.tags.length > 0}
								<div class="explore-card-tags">
									{#each ep.tags.slice(0, 3) as tag}
										<span class="explore-tag">{tag}</span>
									{/each}
								</div>
							{/if}

							<div class="explore-card-stats">
								<div class="explore-card-stat">
									<StackIcon size={14} color="currentColor" weight="regular" />
									<span style="font-size:12.5px;"
										>{ep.versionCount} version{ep.versionCount !== 1 ? 's' : ''}</span
									>
								</div>
								<div class="explore-card-stat">
									<HeartIcon size={14} color="currentColor" weight="regular" />
									<span style="font-size:12.5px;">{ep.likeCount}</span>
								</div>
								<div class="explore-card-stat">
									<ChatCircleIcon size={14} color="currentColor" weight="regular" />
									<span style="font-size:12.5px;">{ep.commentCount}</span>
								</div>
							</div>
						</div>
					</a>
				{/each}
			</div>

			<div style="display:flex; justify-content:center; margin-top:40px;">
				<button
					type="button"
					onclick={() => {
						if (!allShown) shown = portfolios.length;
					}}
					style="font-family:inherit; display:flex; align-items:center; gap:10px; background:var(--df-surface); border:1px solid var(--df-line); border-radius:999px; padding:13px 26px; font-size:13.5px; font-weight:500; cursor:pointer; color:var(--df-ink);"
				>
					<ArrowCounterClockwiseIcon size={15} color="currentColor" />
					{allShown ? 'All caught up' : 'Load more'}
				</button>
			</div>
		{/if}
	</div>
</div>

{#if previewUrl}
	<div class="preview-backdrop">
		<dialog open class="preview-dialog" aria-labelledby="preview-title">
			<div class="preview-toolbar">
				<div id="preview-title" class="preview-title">{previewTitle}</div>
				<a class="preview-external" href={previewUrl} target="_blank" rel="noreferrer">
					Open in new tab <ArrowSquareOutIcon size={15} weight="regular" />
				</a>
			</div>
			<button
				type="button"
				class="preview-close"
				onclick={() => (previewUrl = null)}
				aria-label="Close portfolio preview"
			>
				<XIcon size={20} weight="bold" />
			</button>
			<iframe src={previewUrl} title={`${previewTitle} live preview`}></iframe>
		</dialog>
	</div>
{/if}

<style>
	.page-container {
		max-width: 1320px;
		margin: 0 auto;
		padding: 56px 48px 64px 48px;
		--hd-offset: 76px;
	}
	.explore-header {
		display: grid;
		grid-template-columns: minmax(0, 0.78fr) minmax(0, 1.22fr);
		gap: 48px;
		align-items: start;
		margin-bottom: 38px;
		position: sticky;
		top: 0;
		z-index: 6;
		background: var(--df-bg);
		padding: var(--hd-offset) 0 22px;
		margin-top: calc(-1 * (var(--hd-offset) - 20px));
		box-shadow: 0 1px 0 0 var(--df-line);
	}
	.explore-grid {
		display: grid;
		grid-template-columns: repeat(3, minmax(0, 1fr));
		gap: 24px;
		align-items: start;
	}
	.explore-card {
		background: var(--df-surface);
		border-radius: 14px !important;
		overflow: hidden;
		border: 1px solid var(--df-line);
		box-shadow:
			0 1px 2px rgb(0 0 0 / 30%),
			0 8px 24px rgb(0 0 0 / 35%) !important;
		transition:
			transform 180ms ease,
			box-shadow 180ms ease,
			border-color 180ms ease;
	}
	.explore-skeleton {
		overflow: hidden;
		border: 1px solid var(--df-line);
		border-radius: 14px;
		background: var(--df-surface);
	}
	.explore-skeleton-media,
	.explore-skeleton-line,
	.explore-skeleton-avatar {
		background: linear-gradient(90deg, var(--df-ink-soft) 25%, #1c2532 45%, var(--df-ink-soft) 65%);
		background-size: 280% 100%;
		animation: explore-shimmer 1.15s ease-in-out infinite;
	}
	.explore-skeleton-media {
		height: 188px;
	}
	.explore-skeleton-body {
		padding: 18px 20px 16px;
	}
	.explore-skeleton-line {
		height: 11px;
		border-radius: 999px;
	}
	.explore-skeleton-line.title {
		width: 58%;
		height: 16px;
		margin-bottom: 18px;
	}
	.explore-skeleton-author {
		display: flex;
		align-items: center;
		gap: 12px;
	}
	.explore-skeleton-avatar {
		width: 42px;
		height: 42px;
		flex: 0 0 auto;
		border-radius: 50%;
	}
	.explore-skeleton-line.short {
		width: 104px;
		margin-bottom: 7px;
	}
	.explore-skeleton-line.tiny {
		width: 76px;
	}
	.explore-skeleton-line.stats {
		width: 42%;
		margin-top: 24px;
	}
	@keyframes explore-shimmer {
		to {
			background-position: -280% 0;
		}
	}
	.explore-card:hover {
		transform: translateY(-3px);
		border-color: color-mix(in oklch, var(--df-accent) 30%, var(--df-line));
		box-shadow:
			0 14px 34px rgb(0 0 0 / 45%),
			0 0 0 1px rgb(62 200 228 / 18%) !important;
	}
	.explore-card-media {
		position: relative;
		overflow: hidden;
		background: var(--df-ink-soft);
	}
	.explore-card-media::after {
		content: '';
		position: absolute;
		inset: auto 0 0;
		height: 34%;
		pointer-events: none;
		background: linear-gradient(transparent, rgb(0 0 0 / 35%));
	}
	.explore-card-live-preview {
		display: block;
		width: 100%;
		height: 188px !important;
		border: 0;
		background: var(--df-surface);
		transition: transform 320ms ease;
		pointer-events: none;
	}
	.explore-card:hover .explore-card-live-preview {
		transform: scale(1.025);
	}
	.explore-card-body {
		display: flex;
		flex-direction: column;
		padding: 18px 20px 16px;
	}
	.explore-card-title {
		margin-bottom: 16px;
		font-size: 15px;
		font-weight: 700;
		letter-spacing: -0.022em;
		line-height: 1.2;
	}
	.explore-card-author {
		display: flex;
		align-items: center;
		gap: 12px;
	}
	.explore-card-person {
		flex: 1;
		min-width: 0;
	}
	.explore-card-action {
		font-family: inherit;
		display: flex;
		align-items: center;
		gap: 7px;
		border: 1px solid var(--df-line);
		border-radius: 999px;
		padding: 8px 13px;
		font-size: 12px;
		font-weight: 600;
		white-space: nowrap;
		color: var(--df-ink);
		background: var(--df-surface);
		cursor: pointer;
	}
	.explore-card-action:hover {
		background: var(--df-primary);
		border-color: var(--df-ink);
		color: white;
	}
	.explore-card-stats {
		display: flex;
		align-items: center;
		gap: 18px;
		margin-top: 17px;
		padding-top: 14px;
		border-top: 1px solid var(--df-ink-soft);
		color: var(--df-muted);
	}
	.explore-card-stat {
		display: flex;
		align-items: center;
		gap: 6px;
	}

	.explore-card-featured-badge {
		position: absolute;
		top: 14px;
		right: 14px;
		background: rgba(8, 12, 20, 0.82);
		color: var(--df-ink);
		font-size: 11.5px;
		font-weight: 600;
		padding: 6px 13px;
		border-radius: 999px;
	}
	.explore-card-placeholder {
		--ph-hue: 252;
		display: flex;
		align-items: center;
		justify-content: center;
		height: 188px;
		background: linear-gradient(
			135deg,
			oklch(0.26 0.05 var(--ph-hue)) 0%,
			oklch(0.17 0.03 var(--ph-hue)) 100%
		);
	}
	.explore-card-placeholder-initials {
		width: 56px;
		height: 56px;
		border-radius: 50%;
		background: oklch(0.5 0.09 var(--ph-hue));
		color: white;
		font-size: 19px;
		font-weight: 700;
		display: grid;
		place-items: center;
		letter-spacing: -0.02em;
	}
	.explore-card-tags {
		display: flex;
		gap: 6px;
		flex-wrap: wrap;
		margin-top: 14px;
	}
	.explore-tag {
		font-size: 11px;
		font-weight: 600;
		letter-spacing: 0.02em;
		padding: 4px 10px;
		border-radius: 999px;
		background: color-mix(in oklch, var(--df-accent) 14%, transparent);
		color: var(--df-accent);
		border: 1px solid color-mix(in oklch, var(--df-accent) 20%, transparent);
	}
	.preview-backdrop {
		position: fixed;
		z-index: 20;
		inset: 0;
		display: grid;
		place-items: center;
		padding: 28px;
		background: rgb(12 17 25 / 72%);
	}
	.preview-dialog {
		position: relative;
		display: flex;
		width: min(1180px, 100%);
		height: min(780px, calc(100vh - 56px));
		flex-direction: column;
		margin: 0;
		padding: 0;
		border: 0;
		overflow: hidden;
		border-radius: 14px;
		background: var(--df-surface);
		box-shadow: 0 24px 80px rgb(0 0 0 / 30%);
	}
	.preview-toolbar {
		display: flex;
		min-height: 58px;
		align-items: center;
		gap: 18px;
		padding: 0 70px 0 22px;
		border-bottom: 1px solid var(--df-line);
	}
	.preview-title {
		flex: 1;
		overflow: hidden;
		font-size: 14px;
		font-weight: 650;
		text-overflow: ellipsis;
		white-space: nowrap;
	}
	.preview-external {
		display: flex;
		align-items: center;
		gap: 7px;
		font-size: 12.5px;
		font-weight: 600;
		white-space: nowrap;
		color: var(--df-accent);
	}
	.preview-close {
		position: absolute;
		top: 12px;
		right: 14px;
		display: grid;
		width: 34px;
		height: 34px;
		padding: 0;
		place-items: center;
		border: 0;
		border-radius: 999px;
		background: var(--df-primary);
		color: white;
		cursor: pointer;
		transition:
			transform 160ms ease,
			background 160ms ease;
	}
	.preview-close:hover,
	.preview-close:focus-visible {
		transform: scale(1.08);
		background: var(--df-accent-deep);
		outline: none;
	}
	.preview-dialog iframe {
		width: 100%;
		height: 100%;
		flex: 1;
		border: 0;
		background: var(--df-surface);
	}
	.explore-controls {
		padding-top: 38px;
	}
	@media (max-width: 900px) {
		.page-container {
			padding: 32px 24px 48px 24px;
			--hd-offset: 60px;
		}
		.explore-header {
			grid-template-columns: minmax(0, 1fr);
			gap: 24px;
		}
		.explore-controls {
			padding-top: 0;
		}
		.explore-grid {
			grid-template-columns: repeat(2, minmax(0, 1fr));
		}
	}
	@media (max-width: 640px) {
		.page-container {
			padding: 24px 16px 40px 16px;
			--hd-offset: 56px;
		}
		/* A sticky header this tall would pin over half a phone screen; let it scroll away. */
		.explore-header {
			position: static;
			margin-top: 0;
			padding-top: 40px;
			margin-bottom: 24px;
		}
		.explore-grid {
			grid-template-columns: minmax(0, 1fr);
			gap: 16px !important;
		}
		.explore-card-live-preview {
			height: 178px !important;
		}
		.explore-card-body {
			padding: 16px;
		}
		.explore-card-title {
			margin-bottom: 14px;
		}
		.explore-card-action {
			padding: 8px 12px;
		}
		.preview-backdrop {
			padding: 12px;
		}
		.preview-dialog {
			height: calc(100vh - 24px);
		}
		.preview-toolbar {
			padding-left: 16px;
		}
		.preview-external {
			font-size: 0;
		}
		.preview-external :global(svg) {
			width: 18px;
			height: 18px;
		}
	}
</style>
