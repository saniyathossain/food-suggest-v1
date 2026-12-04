import { readFileSync } from 'node:fs';
import path from 'node:path';
import { defineConfig, type Plugin } from 'vite';
import react from '@vitejs/plugin-react';
import tailwindcss from '@tailwindcss/vite';

// Fonts are NOT preloaded from the page head: every glyph on screen is drawn by React after the first bundle runs, so a preload only competes
// with that bundle for bandwidth (measured 2026-12-03: LCP of /recipes on mobile went 1.2 s -> 6.6 s under Lighthouse's throttling).
const API = process.env.API_PROXY ?? 'http://localhost:8100';

// Dev only: the icon pack is one barrel of ~4,000 icons, and Vite's dev server pre-bundles all of it into a 7.6 MB module (20 MB with its map)
// that every page load downloads and runs, though the app draws about 250 of them (measured 2026-12-04: the page showed only the logo for
// 2-3 s after a refresh). This rewrites each `import { A, B as C } from '@hugeicons/core-free-icons'` in src/ into one small import per icon
// file, so the browser fetches only what a page needs. A name the barrel does not list is left on the barrel. Production builds are untouched
// (Rollup tree-shakes the barrel).
function iconsOnDemand(): Plugin {
  const pack = path.resolve(import.meta.dirname, 'node_modules/@hugeicons/core-free-icons/dist/esm');
  let files: Map<string, string> | null = null;
  const load = (): Map<string, string> => {
    if (files) return files;
    files = new Map();
    for (const [, names, file] of readFileSync(path.join(pack, 'index.js'), 'utf8').matchAll(/export \{([^}]+)\} from '\.\/([^']+)\.js';/g)) {
      for (const part of (names ?? '').split(',')) {
        const name = part.trim().split(/\s+as\s+/).pop();
        if (name && file) files.set(name, file);
      }
    }
    return files;
  };
  return {
    name: 'icons-on-demand',
    apply: 'serve',
    enforce: 'pre',
    transform(code, id) {
      if (!id.includes('/src/') || !code.includes('@hugeicons/core-free-icons')) return null;
      const known = load();
      return code.replace(/import\s*\{([^}]*)\}\s*from\s*['"]@hugeicons\/core-free-icons['"];?/g, (whole, list: string) => {
        const lines: string[] = [];
        const rest: string[] = [];
        for (const part of list.split(',')) {
          const item = part.trim();
          if (!item) continue;
          const [name, local] = item.split(/\s+as\s+/);
          const file = name ? known.get(name) : undefined;
          if (name && file) lines.push(`import ${local ?? name} from '/node_modules/@hugeicons/core-free-icons/dist/esm/${file}.js';`);
          else rest.push(item);
        }
        if (rest.length > 0) {
          // never silent: one import from the barrel makes the browser fetch all ~4,000 icon files (the 10 s page load of 2026-12-04)
          this.warn(`icons-on-demand: ${id} imports ${rest.join(', ')} from the barrel; the dev server will serve the whole icon pack`);
          lines.push(`import { ${rest.join(', ')} } from '@hugeicons/core-free-icons';`);
        }
        return lines.length > 0 ? lines.join('\n') : whole;
      });
    },
  };
}

// Dev: /api, /media and /readyz are proxied to the Rust API (API_PROXY). Prod: the API serves dist/ itself.
export default defineConfig({
  plugins: [iconsOnDemand(), react(), tailwindcss()],
  resolve: {
    alias: { '@': path.resolve(import.meta.dirname, 'src') },
    dedupe: ['react', 'react-dom'],
  },
  server: {
    port: 5180,
    proxy: Object.fromEntries(['/api', '/media', '/readyz'].map((prefix) => [prefix, { target: API, changeOrigin: true }])),
  },
  // Pre-bundle every runtime dependency at start-up: discovering one mid-session makes Vite re-optimise and briefly
  // serve two copies of React (invalid hook call → blank page). Keep this list in sync with package.json.
  optimizeDeps: {
    // the icon pack is imported per icon in dev (iconsOnDemand above): pre-bundling it would bring the 20 MB barrel back
    exclude: ['@hugeicons/core-free-icons'],
    include: [
      'react',
      'react-dom',
      'react-dom/client',
      'react/jsx-runtime',
      'clsx',
      'tailwind-merge',
      'class-variance-authority',
      'motion',
      'motion/react',
      'lenis',
      'recharts',
      'get-nonce',
      '@hugeicons/react',
      '@radix-ui/react-checkbox',
      '@radix-ui/react-dialog',
      '@radix-ui/react-dropdown-menu',
      '@radix-ui/react-label',
      '@radix-ui/react-popover',
      '@radix-ui/react-slot',
      '@radix-ui/react-switch',
      '@radix-ui/react-tooltip',
    ],
  },
  build: {
    // fonts stay files: the server CSP allows fonts from self only (no data: URIs)
    assetsInlineLimit: (file) => (file.endsWith(".woff2") ? false : undefined),
    target: 'es2022',
    cssMinify: true,
    // The page's own <script> and its static imports are preloaded from index.html as usual. A lazy chunk's dependency list is not
    // written into the first bundle (Vite's __vitePreload map grows with every icon and page: ~2 KB gzip here); App.tsx fetches every
    // lazy chunk once the browser is idle instead, so navigation never waits on a waterfall.
    modulePreload: { polyfill: false, resolveDependencies: (_file, dependencies, context) => (context.hostType === 'html' ? dependencies : []) },
  },
});
