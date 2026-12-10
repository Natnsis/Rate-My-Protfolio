// Thin fetch wrapper for the FolioHub API: attaches the JWT, serializes
// JSON bodies, and normalizes error responses into ApiError.
import { browser } from '$app/environment';

// Production builds (including Cloudflare's Git builds, which have no .env) talk to the live API.
const API_BASE =
	(import.meta.env.VITE_API_BASE_URL as string | undefined) ??
	(import.meta.env.PROD ? 'https://devfolio-api.nasi.work/api' : 'http://localhost:8080/api');
const TOKEN_KEY = 'devfolio_token';

export function getToken(): string | null {
	if (!browser) return null;
	return localStorage.getItem(TOKEN_KEY);
}

export function setToken(token: string) {
	if (browser) localStorage.setItem(TOKEN_KEY, token);
}

export function clearToken() {
	if (browser) localStorage.removeItem(TOKEN_KEY);
}

export class ApiError extends Error {
	status: number;
	constructor(status: number, message: string) {
		super(message);
		this.status = status;
	}
}

type ApiOptions = {
	method?: 'GET' | 'POST' | 'PATCH' | 'DELETE';
	body?: unknown;
	/** Attach the stored JWT if present. Defaults to true. */
	auth?: boolean;
};

export async function apiFetch<T = unknown>(path: string, opts: ApiOptions = {}): Promise<T> {
	const { method = 'GET', body, auth: useAuth = true } = opts;
	const headers: Record<string, string> = {};
	if (body !== undefined) headers['Content-Type'] = 'application/json';
	if (useAuth) {
		const token = getToken();
		if (token) headers['Authorization'] = `Bearer ${token}`;
	}

	let res: Response;
	try {
		res = await fetch(`${API_BASE}${path}`, {
			method,
			headers,
			body: body !== undefined ? JSON.stringify(body) : undefined
		});
	} catch {
		throw new ApiError(0, friendlyMessage(0));
	}

	if (res.status === 204) return null as T;

	let data: unknown = null;
	try {
		data = await res.json();
	} catch {
		// no JSON body
	}

	if (!res.ok) {
		const raw =
			data && typeof data === 'object' && 'error' in data
				? String((data as { error: unknown }).error)
				: '';
		throw new ApiError(res.status, friendlyMessage(res.status, raw));
	}

	return data as T;
}

// Everything below turns whatever the server sent into a sentence a person can act on.
// The backend forwards raw Go errors on some paths (binding validation, DB and AI-provider
// failures), so server text is only shown when it is a 4xx and reads like plain language.

const STATUS_MESSAGES: Record<number, string> = {
	0: "We couldn't connect to DevFolio. Check your internet connection and try again.",
	400: "Some of those details don't look right. Please check them and try again.",
	401: 'Your session has expired. Please sign in again.',
	403: "You don't have permission to do that.",
	404: "We couldn't reach DevFolio right now. Please try again in a moment.",
	409: 'That already exists. Try something different.',
	413: 'That file is too large. Please choose a smaller one.',
	422: "Some of those details don't look right. Please check them and try again.",
	429: "You're going a little fast. Please wait a moment and try again.",
	502: 'DevFolio is temporarily unavailable. Please try again in a few minutes.',
	503: 'DevFolio is temporarily unavailable. Please try again in a few minutes.',
	504: 'DevFolio is taking too long to respond. Please try again in a moment.'
};
const SERVER_ERROR = 'Something went wrong on our side. Please try again in a moment.';

const TECHNICAL =
	/Key: '|Error:Field|json:|cannot unmarshal|invalid character|\bsql\b|SQLSTATE|gorm|record not found|duplicate key|pq:|dial tcp|connection refused|EOF|strconv|context deadline|nil pointer|panic|token|signing|API[_ ]KEY|status code|\bat \w+\.go/i;

const FIELD_LABELS: Record<string, string> = {
	Email: 'email address',
	Password: 'password',
	Username: 'username',
	Name: 'name',
	Text: 'comment',
	Title: 'title',
	Body: 'roast',
	Mode: 'mode',
	PortfolioID: 'portfolio',
	Stars: 'rating'
};

const sentence = (msg: string) => {
	const s = msg.trim().replace(/^\w/, (c) => c.toUpperCase());
	return /[.!?]$/.test(s) ? s : s + '.';
};

/** Gin binding errors look like: Key: 'registerReq.Email' Error:Field validation for 'Email' failed on the 'email' tag */
function validationMessage(raw: string): string | null {
	const m = raw.match(/Field validation for '(\w+)' failed on the '(\w+)' tag/);
	if (!m) return null;
	const [, field, tag] = m;
	const label = FIELD_LABELS[field] ?? field.replace(/([a-z])([A-Z])/g, '$1 $2').toLowerCase();
	switch (tag) {
		case 'required':
			return `Please enter your ${label}.`;
		case 'email':
			return 'Please enter a valid email address.';
		case 'min':
			return field === 'Password'
				? 'Password must be at least 8 characters.'
				: sentence(`${label} is too short`);
		case 'max':
			return sentence(`${label} is too long`);
		case 'url':
			return 'Please enter a valid link, starting with https://.';
		default:
			return sentence(`please check your ${label}`);
	}
}

export function friendlyMessage(status: number, raw = ''): string {
	if (status >= 500) return STATUS_MESSAGES[status] ?? SERVER_ERROR;
	const fromValidation = validationMessage(raw);
	if (fromValidation) return fromValidation;
	if (raw && !TECHNICAL.test(raw)) return sentence(raw);
	return STATUS_MESSAGES[status] ?? "Something didn't work. Please try again.";
}
