# 13. Frontend and Mobile Architecture

**Goal of this chapter:** make sound decisions about web rendering models, frontend structure, state, performance, micro-frontends, mobile and offline support.

**Time:** 8 to 10 hours. (For framework detail see this repo's [React versus Angular](../Difference-Between-React-Angular.md).)

---

## 1. Why frontend architecture matters

The frontend is where users judge the whole system. Poor frontend architecture causes slow pages, inconsistent UX, security holes (tokens in JavaScript, XSS) and teams blocking each other in one huge codebase.

---

## 2. Rendering models

| Model | How it works | Strengths | Weaknesses | Good for |
| --- | --- | --- | --- | --- |
| **SPA / CSR** (client-side rendering) | Browser downloads JS, renders everything | Rich interactivity, simple hosting (static files + API) | Slow first load, SEO weaker | Internal apps, dashboards, back-office tools |
| **SSR** (server-side rendering) | Server renders HTML per request, then hydrates | Fast first paint, SEO | Server cost, complexity | Public sites with dynamic content |
| **SSG** (static site generation) | HTML built at deploy time | Fastest, cheapest, very secure | Rebuild for changes | Marketing sites, docs, blogs |
| **ISR** (incremental static regeneration) | Static pages regenerated on a schedule or on demand | Mix of SSG speed and freshness | Framework-specific | Catalogs, content sites |
| **Streaming SSR and React Server Components** | Server streams HTML and server-only components | Less JS sent to browser, fast | New mental model, framework lock-in | Modern public web apps |
| **Islands architecture** | Static HTML with small interactive "islands" | Minimal JS | Less suited to app-like UIs | Content-heavy sites (Astro) |
| **Edge rendering** | Render at CDN edge locations | Low latency globally | Runtime limits | Personalised global sites |

**Frameworks (2026):** React with Next.js, React Router (formerly Remix) or Vite; Angular (with SSR and signals); Vue with Nuxt; Svelte with SvelteKit; Astro; Blazor for .NET teams; Qwik and Solid for niche performance needs.

---

## 3. Structuring a large frontend

### 3.1 Feature-based structure

Organise by **feature or domain**, not by technical type:

```text
src/
  app/            # shell, routing, providers, layout
  features/
    orders/       # components, hooks, api, state, tests for orders
    customers/
    billing/
  shared/
    ui/           # design system components
    lib/          # utilities, formatting, i18n
    api/          # generated API client
```

### 3.2 Design systems

A shared library of accessible, themed components plus guidelines (Storybook for documentation). It gives consistency, speed and accessibility across teams. Build on a component library (MUI, Ant Design, Fluent UI, Angular Material, shadcn/ui, Radix) rather than from scratch.

### 3.3 State management

| Kind of state | Where it lives | Tools |
| --- | --- | --- |
| Server state (data from APIs) | Query cache | TanStack Query, RTK Query, Apollo Client, SWR |
| URL state (filters, page, selected tab) | The URL | Router search params |
| Form state | Form library | React Hook Form, Formik, Angular reactive forms |
| Local UI state | Component | useState, signals |
| Global client state (theme, user session info) | Small store | Zustand, Redux Toolkit, NgRx/signals store, Pinia |

Most "global state" problems disappear once server state is handled by a query cache.

### 3.4 API integration

- Generate typed clients from OpenAPI or GraphQL schemas so backend changes break the build, not production.
- A **Backend for Frontend (BFF)** shapes data for each client and keeps tokens server-side.

---

## 4. Micro-frontends

Split a large frontend into independently developed and deployed parts owned by different teams.

| Approach | Description | Trade-off |
| --- | --- | --- |
| Build-time integration (packages) | Teams publish packages composed at build | Simple, but deploys are coupled |
| Server-side composition | Server or edge stitches fragments | Good performance, more infrastructure |
| Runtime integration via Module Federation | Shell loads remote bundles at runtime (Webpack/Rspack/Vite plugins) | Independent deploys; version and shared-dependency management |
| Web Components | Framework-agnostic custom elements | Interoperable; styling and state sharing harder |
| iframes | Strong isolation | Poor UX integration, performance |

**Use micro-frontends only when** several teams work on one large UI and block each other. For one or two teams, a well-structured monorepo is simpler. Keep a shared design system and a thin shell; avoid sharing state between micro-frontends.

---

## 5. Frontend performance

### 5.1 Core Web Vitals

| Metric | Measures | Good |
| --- | --- | --- |
| LCP (Largest Contentful Paint) | Loading | ≤ 2.5 s |
| INP (Interaction to Next Paint) | Responsiveness | ≤ 200 ms |
| CLS (Cumulative Layout Shift) | Visual stability | ≤ 0.1 |

### 5.2 Techniques

- Code splitting by route and feature; lazy load heavy components.
- Performance budgets in CI (bundle size, Lighthouse scores).
- Optimise images (responsive sizes, AVIF/WebP, lazy loading).
- CDN with long-lived cache for hashed assets.
- Virtualise long lists and big grids.
- Avoid unnecessary re-renders; memoise expensive work.
- Prefetch data and routes on hover or idle.
- Measure real users (RUM), not only lab tests.

---

## 6. Frontend security

- **XSS:** rely on framework output encoding; never inject raw HTML without sanitising (DOMPurify); strict **Content Security Policy** and Trusted Types.
- **Tokens:** do not store access tokens in localStorage; use a BFF with HttpOnly, Secure, SameSite cookies.
- **CSRF:** SameSite cookies plus anti-forgery tokens for state-changing requests.
- **Dependencies:** scan npm packages; lock versions; watch for typosquatting.
- **Third-party scripts:** minimise; use subresource integrity; isolate.
- **Clickjacking:** `frame-ancestors` CSP directive.

---

## 7. Accessibility and internationalisation

- Target **WCAG 2.2 Level AA**; it is a legal requirement in many places (EU European Accessibility Act from June 2025, US ADA case law, public sector rules).
- Semantic HTML, keyboard navigation, focus management, colour contrast, screen-reader labels; test with axe and real assistive technology.
- Internationalisation: externalised strings (i18next, Angular i18n, FormatJS), locale-aware number, date and currency formatting, right-to-left support where needed, text expansion in layouts.

---

## 8. Mobile architecture

### 8.1 Approaches

| Approach | Examples | Strengths | Weaknesses |
| --- | --- | --- | --- |
| Native | Swift/SwiftUI (iOS), Kotlin/Jetpack Compose (Android) | Best performance and platform features | Two codebases |
| Cross-platform | React Native, Flutter, Kotlin Multiplatform, .NET MAUI | Shared code, faster delivery | Some native work still needed |
| Progressive Web App (PWA) | Web app installable with offline support | One codebase, no app store | Limited device APIs (especially on iOS) |
| Hybrid / WebView | Capacitor, Ionic | Reuse web skills | Weaker UX for complex apps |

### 8.2 Mobile-specific concerns

- **Offline-first:** local database (SQLite, Realm, WatermelonDB), sync queue, conflict resolution (last-write-wins, merge rules or CRDTs).
- **Unreliable networks:** retries, caching, small payloads, resumable uploads.
- **App store releases are slow:** use feature flags, remote configuration and server-driven UI for fast changes; support several app versions in the API at once.
- **Security:** secure storage (Keychain, Keystore), certificate pinning where justified, jailbreak/root detection for high-risk apps, OWASP MASVS.
- **Push notifications:** APNs and FCM through a notification service.
- **Battery and data use:** batch network calls, background task limits.
- **Observability:** crash reporting (Crashlytics, Sentry), mobile RUM.

---

## 9. Exercises

1. Choose a rendering model for: an internal claims-processing app, a public e-commerce catalog with 2 million products, a company blog, a global news site with personalisation. Justify each.
2. Restructure a sample React app from type-based folders to feature-based folders. List the shared components that belong in a design system.
3. Decide whether a bank's web platform with 8 teams should use micro-frontends. If yes, which approach? Write an ADR.
4. Design an offline-first field inspection mobile app: local storage, sync, conflict handling, photo uploads.
5. Run Lighthouse on a site you use daily. Identify the three biggest performance problems and their fixes.

## 10. Self-check questions

1. Compare CSR, SSR and SSG.
2. Why is server state different from client state?
3. When are micro-frontends worth their cost?
4. What are the three Core Web Vitals and their good thresholds?
5. Why should a browser app not store access tokens in localStorage?
6. What makes mobile releases different from web releases, and how do architects compensate?

## 11. Further reading

- web.dev (Google) on performance and Core Web Vitals
- *Micro Frontends in Action* (Michael Geers) and *Building Micro-Frontends*, 2nd edition (Luca Mezzalira)
- Patterns.dev (rendering and design patterns)
- OWASP Mobile Application Security (MASVS, MASTG)
- WCAG 2.2 and WAI-ARIA Authoring Practices
