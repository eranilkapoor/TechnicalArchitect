# Deep Dive: React versus Angular

> Part of the [Solution Architect Study Guide](../README.md). Background: [chapter 13, frontend and mobile architecture](../13-Frontend-and-Mobile-Architecture.md).
>
> Updated December 2026 (React 19.x, Angular 21). Both evolve quickly; check release notes before deciding.

A detailed comparison between **React** and **Angular** across the dimensions an architect weighs when choosing a frontend stack.

---

## 1. Overview

| Feature | React | Angular |
| --- | --- | --- |
| **Type** | Library for building UI components; usually combined with a framework (Next.js, React Router) or a build tool (Vite) | Complete, opinionated framework: components, routing, forms, HTTP client, dependency injection, testing, build tooling |
| **Maintainer** | Meta and the React community | Google |
| **Language** | JavaScript or TypeScript (TypeScript is the norm in enterprise), JSX templates | TypeScript, HTML templates with Angular syntax |
| **First release** | 2013 | 2016 (Angular 2+); its predecessor AngularJS (2010) reached end of life in 2022 |
| **Release model** | Major releases when ready (React 19 in December 2024) | Major release every 6 months, with long-term support for each major for 18 months |

---

## 2. Architecture

| Feature | React | Angular |
| --- | --- | --- |
| **Core** | View layer; you choose routing, data fetching, forms and state libraries | Full application framework with built-in solutions for most needs |
| **Components** | Function components with hooks (class components are legacy) | Standalone components (the default since Angular 17), directives, pipes and services |
| **Dependency injection** | Not built in; use context, props or libraries | Built-in, hierarchical dependency injection |
| **Server rendering** | Server Components, streaming SSR through frameworks such as Next.js and React Router | Built-in SSR, hydration and incremental hydration |

---

## 3. Rendering and change detection

| Feature | React | Angular |
| --- | --- | --- |
| **DOM updates** | Virtual DOM diffing (reconciliation); the React Compiler can memoise components automatically | Compiles templates to efficient DOM update instructions (Ivy); no virtual DOM |
| **Change detection** | Re-renders when state changes (`useState`, `useReducer`, context) | **Signals** for fine-grained reactivity; **zoneless** change detection (stable since Angular 20, the default for new projects in Angular 21). Older apps use Zone.js |
| **Bundle size** | Small core; total size depends on chosen libraries | Larger baseline, but tree-shaking and deferrable views keep apps competitive |
| **Initial load** | Fast, especially with SSR or Server Components | Fast with SSR, deferrable views (`@defer`) and lazy routes |

---

## 4. Data binding

| Feature | React | Angular |
| --- | --- | --- |
| **Model** | One-way data flow: props down, events up | One-way binding by default (`[property]`, `(event)`); **two-way binding is opt-in** (`[(ngModel)]` or `model()` signals) |
| **Control** | Explicit and predictable; more code for forms | Less boilerplate for forms; must keep data flow clear in large apps |

---

## 5. State management

| Feature | React | Angular |
| --- | --- | --- |
| **Built-in** | `useState`, `useReducer`, context | Signals, services with dependency injection, RxJS observables |
| **Server state** | TanStack Query, RTK Query, SWR, Apollo Client | `httpResource` and `resource` APIs, TanStack Query for Angular, Apollo Angular |
| **Global client state** | Zustand, Redux Toolkit, Jotai, MobX | NgRx (Store or the lighter Signal Store), services with signals |

---

## 6. Learning curve and team fit

| Feature | React | Angular |
| --- | --- | --- |
| **Ease of learning** | Easier to start; harder to choose well among many libraries | Steeper at first (TypeScript, dependency injection, RxJS), then consistent |
| **Flexibility** | Very flexible; each team can choose its own stack, which can lead to inconsistency | Opinionated; consistent structure across teams and projects |
| **Good fit** | Teams wanting flexibility, strong JavaScript skills, public sites needing SSR/SEO | Large teams, backend-heavy developers (Java/C#) who like structure and dependency injection, long-lived enterprise apps |

---

## 7. Tooling

| Feature | React | Angular |
| --- | --- | --- |
| **Project setup** | Vite for SPAs, or a framework (Next.js, React Router). Create React App was deprecated in 2025 | Angular CLI (`ng new`, generators, `ng update` migrations) |
| **Build** | Vite, Rspack, Turbopack (Next.js) | Angular CLI with esbuild and Vite |
| **Debugging** | React Developer Tools | Angular DevTools |
| **Unit testing** | Vitest or Jest with React Testing Library (Enzyme is no longer maintained) | Vitest is the default runner for new projects in Angular 21; Jasmine and Karma remain in older projects |
| **End-to-end testing** | Playwright, Cypress | Playwright, Cypress (Protractor was retired in 2023) |

---

## 8. Community and ecosystem

| Feature | React | Angular |
| --- | --- | --- |
| **Popularity** | The most widely used frontend library; largest hiring pool | Strong in enterprises, banking, government and large internal systems |
| **Ecosystem** | Huge range of third-party libraries and UI kits (MUI, Ant Design, shadcn/ui, Radix) | Comprehensive first-party features plus Angular Material and enterprise UI kits (PrimeNG, Kendo, DevExtreme) |
| **Mobile** | React Native for native apps | Ionic or Capacitor; NativeScript |

---

## 9. Use cases

| React | Angular |
| --- | --- |
| Public websites and e-commerce needing SEO and fast first load (with Next.js) | Large enterprise applications with many teams and long life spans |
| Products that share code with React Native mobile apps | Form-heavy back-office and line-of-business systems |
| Teams that want to choose their own libraries | Organisations wanting one consistent, opinionated structure |
| Dashboards and interactive UIs | Regulated environments that value predictable upgrades and LTS |

---

## 10. Key advantages

**React**

- Lightweight core and very flexible.
- Largest community, ecosystem and hiring pool.
- Strong SSR story through frameworks and Server Components.
- Shares concepts and code with React Native.

**Angular**

- Batteries included: routing, forms, HTTP, dependency injection, testing, CLI.
- Consistent structure across teams; easier governance of large codebases.
- TypeScript first, strong tooling, automated upgrade migrations (`ng update`).
- Predictable release and LTS schedule.

---

## 11. Which to choose?

Ask these questions in order:

1. **What does the team already know?** Retraining a whole team is a cost and a risk.
2. **How many teams and how long will the app live?** Many teams and a 10-year horizon favour Angular's structure; React needs strong internal standards to match it.
3. **Is SEO or a fast first load critical?** Both can do SSR; React with Next.js has the larger ecosystem here.
4. **Is there a mobile app?** React Native favours React.
5. **What does the hiring market look like locally?**

**Summary**

- **React:** choose it when you want flexibility, a huge ecosystem and hiring pool, SSR-heavy public sites, or shared web and mobile skills. Set internal standards for routing, data fetching, forms and state.
- **Angular:** choose it for large, long-lived enterprise applications where consistency, built-in tooling and predictable upgrades matter more than freedom of choice.

Both are enterprise-ready. The important rule is to **pick one per product** and invest in a design system on top of it.

Record the decision as an ADR ([template](../templates/ADR-Template.md)).
