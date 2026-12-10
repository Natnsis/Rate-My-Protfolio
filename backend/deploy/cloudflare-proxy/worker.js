// Fronts the DevFolio API at devfolio-api.nasi.work. The wrangler login can
// attach Workers to nasi.work hostnames but can't create DNS records, so this
// Worker owns the hostname and forwards every request, over HTTPS, to the VPS
// (ORIGIN has a Let's Encrypt cert there). If a plain DNS-only A record for
// devfolio-api is ever added instead, delete this Worker's custom domain first.
export default {
	async fetch(request, env) {
		const url = new URL(request.url);
		const target = new URL(url.pathname + url.search, env.ORIGIN);

		const headers = new Headers(request.headers);
		headers.set('X-Forwarded-For', request.headers.get('CF-Connecting-IP') ?? '');
		headers.set('X-Forwarded-Host', url.host);
		headers.set('X-Forwarded-Proto', 'https');

		return fetch(target, {
			method: request.method,
			headers,
			body: ['GET', 'HEAD'].includes(request.method) ? undefined : request.body,
			redirect: 'manual'
		});
	}
};
