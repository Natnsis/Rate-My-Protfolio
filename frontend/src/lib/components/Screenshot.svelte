<script lang="ts">
	interface Props {
		src?: string | null;
		alt?: string;
		placeholder?: string;
		shape?: 'rect' | 'rounded' | 'circle' | 'pill';
		radius?: number;
		style?: string;
		class?: string;
	}

	let {
		src = null,
		alt = '',
		placeholder = 'Drop an image',
		shape = 'rounded',
		radius = 12,
		style = '',
		class: klass = ''
	}: Props = $props();

	const corner =
		shape === 'circle'
			? '50%'
			: shape === 'pill'
				? '999px'
				: shape === 'rounded'
					? `${radius}px`
					: '0';

	// A dead or slow-to-generate cover (e.g. the auto-capture service) falls back to the placeholder
	// instead of leaving an empty hole in the layout.
	let failed = $state(false);
	$effect(() => {
		void src;
		failed = false;
	});
</script>

{#if src && !failed}
	<img
		src={src}
		alt={alt}
		class={klass}
		style="border-radius:{corner}; object-fit:cover; display:block; {style}"
		draggable="false"
		loading="lazy"
		onerror={() => (failed = true)}
	/>
{:else}
	<div
		class={klass}
		style="border-radius:{corner}; display:flex; align-items:center; justify-content:center; background:
          radial-gradient(60% 50% at 50% 100%, rgb(25 127 255 / 10%), transparent 70%),
          linear-gradient(155deg, #121b29, #0a0f17 60%, #0d1220);
        box-shadow: inset 0 0 0 1px rgb(255 255 255 / 6%); color: var(--df-muted); font-size: 13px; font-weight: 500; text-align:center; overflow:hidden; {style}"
	>
		<span style="padding:0 12px; text-align:center;">{failed ? 'Preview unavailable' : placeholder}</span>
	</div>
{/if}