// Light / dark theme. The choice lives on <html data-theme> (set before first paint by the
// inline script in app.html) and in localStorage; dark is the default.
import { browser } from '$app/environment';

export type Theme = 'light' | 'dark';
const KEY = 'devfolio-theme';

function initial(): Theme {
	if (!browser) return 'dark';
	return document.documentElement.dataset.theme === 'light' ? 'light' : 'dark';
}

class ThemeState {
	current = $state<Theme>(initial());

	set(theme: Theme) {
		this.current = theme;
		document.documentElement.dataset.theme = theme;
		try {
			localStorage.setItem(KEY, theme);
		} catch {
			// private mode / blocked storage: the theme still applies for this visit
		}
	}

	toggle() {
		this.set(this.current === 'light' ? 'dark' : 'light');
	}
}

export const theme = new ThemeState();
