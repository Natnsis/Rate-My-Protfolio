<script lang="ts">
	import { SunIcon, MoonIcon } from 'phosphor-svelte';
	import { theme } from '$lib/theme.svelte';

	let { class: klass = '' }: { class?: string } = $props();
	const light = $derived(theme.current === 'light');
</script>

<!-- The knob is drawn from <html data-theme> (set before first paint), not from component
     state, so server-rendered markup is already right before the page hydrates. -->
<button
	type="button"
	role="switch"
	aria-checked={light}
	aria-label="Light mode"
	title={light ? 'Switch to dark mode' : 'Switch to light mode'}
	class="theme-toggle {klass}"
	onclick={() => theme.toggle()}
>
	<span class="knob">
		<span class="sun"><SunIcon size={13} weight="bold" color="currentColor" /></span>
		<span class="moon"><MoonIcon size={13} weight="fill" color="currentColor" /></span>
	</span>
</button>

<style>
	.theme-toggle {
		position: relative;
		flex-shrink: 0;
		width: 50px;
		height: 28px;
		padding: 0;
		border-radius: 999px;
		border: 1px solid var(--df-line);
		background: var(--df-ink-soft);
		cursor: pointer;
	}
	.knob {
		position: absolute;
		top: 3px;
		left: 3px;
		width: 20px;
		height: 20px;
		border-radius: 50%;
		display: grid;
		place-items: center;
		color: #8fe6f6;
		background: #0a111d;
		box-shadow:
			inset 0 -2px 0 #0596b3,
			0 1px 3px rgb(0 0 0 / 35%);
		transition:
			transform 220ms cubic-bezier(0.3, 0.7, 0.2, 1),
			background-color 220ms ease;
	}
	.knob > span {
		display: grid;
		grid-area: 1 / 1;
	}
	.sun {
		visibility: hidden;
	}
	:global(:root[data-theme='light']) .knob {
		transform: translateX(22px);
		color: #f2a516;
		background: #fff;
		box-shadow:
			inset 0 -2px 0 #ffd27a,
			0 1px 3px rgb(15 23 34 / 25%);
	}
	:global(:root[data-theme='light']) .sun {
		visibility: visible;
	}
	:global(:root[data-theme='light']) .moon {
		visibility: hidden;
	}
</style>
