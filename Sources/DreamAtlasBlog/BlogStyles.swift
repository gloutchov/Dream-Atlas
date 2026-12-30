let blogCSS = """
:root {
  color-scheme: light dark;
  --canvas: #f3efe5;
  --paper: #fffcf5;
  --ink: #252927;
  --muted: #545d58;
  --line: #c5c6b8;
  --accent: #894324;
  --haze: #dce7dc;
  --night: #172528;
  --night-ink: #fff6e3;
  --night-muted: #e0d6bb;
  --gold: #f5cd91;
  --serif: "Iowan Old Style", "Palatino Linotype", Palatino, Georgia, serif;
  --label: system-ui, sans-serif;
}
@media (prefers-color-scheme: dark) {
  :root {
    --canvas: #161a1b;
    --paper: #202827;
    --ink: #fbefda;
    --muted: #c4c9bd;
    --line: #4a5b56;
    --accent: #f3ba83;
    --haze: #253639;
    --night: #172528;
  }
}
*, *::before, *::after { box-sizing: border-box; }
body {
  margin: 0;
  min-height: 100vh;
  background: radial-gradient(ellipse at 86% 0, var(--haze), transparent 36rem),
              linear-gradient(var(--canvas), var(--paper) 60rem);
  color: var(--ink);
  font: 1.125rem/1.65 var(--serif);
  overflow-wrap: anywhere;
}
.shell { width: min(100% - 2rem, 76rem); margin: 0 auto; padding: 1.25rem 0 4rem; }
.masthead {
  display: flex;
  align-items: center;
  gap: .75rem;
  padding-bottom: 1rem;
  border-bottom: 1px solid var(--line);
}
.masthead-logo { flex: none; width: clamp(2.4rem, 5vw, 3.6rem); height: auto; border-radius: 20%; }
.masthead h1, .masthead-title { min-width: 0; font-size: clamp(1.65rem, 4vw, 2.85rem); }
.masthead-compact .masthead-logo { width: clamp(2rem, 5vw, 2.85rem); }
.masthead-title { margin: 0; line-height: 1.1; font-size: clamp(1.2rem, 3vw, 1.6rem); }
.site-link {
  display: grid;
  place-items: center;
  flex: none;
  width: 2.75rem;
  height: 2.75rem;
  margin-inline-start: auto;
  border: 1px solid var(--line);
  border-radius: 50%;
  background: var(--paper);
}
.site-link:hover { border-color: currentColor; }
.site-link svg {
  width: 1.25rem;
  height: 1.25rem;
  fill: none;
  stroke: currentColor;
  stroke-width: 1.7;
  stroke-linecap: round;
  stroke-linejoin: round;
}
h1, h2, h3 { margin: 0; line-height: 1.1; font-weight: normal; letter-spacing: -.025em; text-wrap: balance; }
a { color: var(--accent); text-underline-offset: .2em; }
a:hover { text-decoration-thickness: .14em; }
a:focus-visible { outline: 2px solid currentColor; outline-offset: .16em; }
time, .back { font: 550 .84rem/1.45 var(--label); }
time { display: block; color: var(--muted); margin-bottom: .65rem; }
.card {
  position: relative;
  min-width: 0;
  overflow: hidden;
  border: 1px solid var(--line);
  border-radius: .9rem;
  background: var(--paper);
}
.card:focus-within { outline: 2px solid var(--accent); outline-offset: .2rem; }
.card:hover { border-color: var(--accent); box-shadow: 0 .45rem 1.25rem #141e221c; }
.card-text { padding: clamp(1rem, 2.3vw, 1.55rem); }
.card h3 { font-size: clamp(1.55rem, 3vw, 2.2rem); }
.card p { position: relative; z-index: 2; font-size: 1rem; margin: .7rem 0 0; color: var(--muted); }
.story-link {
  display: flex;
  align-items: flex-start;
  justify-content: space-between;
  gap: .6rem;
  color: inherit;
  text-decoration: none;
}
.story-link::before { content: ""; position: absolute; z-index: 1; inset: 0; }
.story-link::after {
  content: "→" / "";
  display: grid;
  place-items: center;
  flex: none;
  width: 1.8rem;
  height: 1.8rem;
  margin-top: .13rem;
  border: 1px solid var(--line);
  border-radius: 50%;
  color: var(--accent);
  font: 1rem/1 var(--label);
}
.story-link:hover { color: var(--accent); }
.card-media {
  --art-shadow: #1d4446;
  --art-glow: #b7c8a9;
  --planet-left: 47%;
  --planet-width: 31%;
  --orbit-angle: -24deg;
  position: relative;
  aspect-ratio: 16/9;
  overflow: hidden;
  background:
    radial-gradient(circle at 14% 27%, #fff0c8 0 1px, transparent 2px),
    radial-gradient(circle at 34% 68%, #fff0c8 0 1px, transparent 2px),
    radial-gradient(circle at 76% 18%, #fff0c8 0 1px, transparent 2px),
    radial-gradient(circle at 91% 61%, #fff0c8 0 1px, transparent 2px),
    radial-gradient(ellipse at 70% 106%, var(--art-glow), transparent 64%),
    linear-gradient(147deg, var(--art-shadow), #142332 78%);
}
.post-list li:nth-child(3n + 2) .card-media {
  --art-shadow: #5a3746;
  --art-glow: #e3b89e;
  --planet-left: 33%;
  --orbit-angle: 19deg;
}
.post-list li:nth-child(3n) .card-media {
  --art-shadow: #2f4271;
  --art-glow: #a9badc;
  --planet-left: 37%;
  --planet-width: 38%;
  --orbit-angle: -11deg;
}
.card-media::before {
  content: "";
  position: absolute;
  inset: auto auto 15% var(--planet-left);
  width: min(var(--planet-width), 12rem);
  aspect-ratio: 1;
  border-radius: 50%;
  background: linear-gradient(140deg, #ffe1a0, #cd9a7a 50%, #a67e6724 85%);
  box-shadow: 0 0 2rem #f5d6a43b;
}
.card-media::after {
  content: "";
  position: absolute;
  inset: 20% 5% 21% 31%;
  border: 1px solid #fff4d476;
  border-radius: 50%;
  transform: rotate(var(--orbit-angle));
}
.card-media:has(.cover)::before, .card-media:has(.cover)::after { content: none; }
.cover { position: absolute; inset: 0; width: 100%; height: 100%; object-fit: cover; }
.featured {
  display: grid;
  align-items: center;
  isolation: isolate;
  min-height: clamp(21rem, 36vw, 33rem);
  margin-block: clamp(1.1rem, 3vw, 2.1rem) 0;
  border-color: #506761;
  border-radius: clamp(1.1rem, 3vw, 1.9rem);
  background: radial-gradient(ellipse at 0% 100%, #2a4141, var(--night) 69%);
  color: var(--night-ink);
}
.featured .card-media {
  position: absolute;
  inset: 0 0 0 38%;
  z-index: -1;
  aspect-ratio: auto;
  mask-image: linear-gradient(90deg, transparent, #000 43%);
}
.featured .card-media::before { width: min(46%, 21rem); inset: auto 15% 21% auto; }
.featured .card-media::after { inset: 17% 2% 16% 20%; }
.featured .cover { object-position: 64% center; }
.featured .card-text { width: 51%; padding: clamp(1.4rem, 4vw, 4rem); }
.featured h2 { font-size: clamp(2.2rem, 5.8vw, 5.3rem); line-height: .98; }
.featured time, .featured p { color: var(--night-muted); }
.featured time {
  display: flex;
  align-items: center;
  gap: .55rem;
  margin-bottom: clamp(.85rem, 2vw, 1.4rem);
}
.featured time::before { content: ""; flex: 0 0 1.25rem; height: 1px; background: var(--gold); }
.featured .story-link:hover { color: var(--gold); }
.featured .story-link::after {
  width: clamp(2.2rem, 4vw, 3rem);
  height: clamp(2.2rem, 4vw, 3rem);
  margin-top: .15em;
  border-color: #f5cd9170;
  color: var(--gold);
  font-size: clamp(1.2rem, 2vw, 1.5rem);
}
.featured p { font-size: clamp(1rem, 1.7vw, 1.25rem); max-width: 36ch; }
@supports not (mask-image: linear-gradient(transparent, black)) {
  .featured .card-media { inset-inline-start: 51%; }
}
.story-index { margin-top: clamp(2.1rem, 5vw, 4rem); }
.story-index > h2 {
  display: flex;
  align-items: center;
  gap: 1rem;
  margin-bottom: 1rem;
  font-size: clamp(1.55rem, 3.3vw, 2.25rem);
}
.story-index > h2::after { content: ""; flex: 1; height: 1px; background: var(--line); }
.post-list {
  list-style: none;
  padding: 0;
  margin: 0;
  display: grid;
  grid-template-columns: minmax(0, 1fr);
  grid-auto-rows: 1fr;
  gap: clamp(.9rem, 2.1vw, 1.55rem);
}
@media (min-width: 37rem) {
  .post-list { grid-template-columns: repeat(2, minmax(0, 1fr)); }
}
@media (min-width: 55rem) {
  .post-list { grid-template-columns: repeat(3, minmax(0, 1fr)); }
}
.edition-footer {
  display: flex;
  flex-wrap: wrap;
  justify-content: space-between;
  align-items: baseline;
  gap: .5rem 1.5rem;
  margin-top: clamp(1.4rem, 4vw, 3.25rem);
  padding-top: 1rem;
  border-top: 1px solid var(--line);
  font: 550 .85rem/1.5 var(--label);
}
.post-count { margin: 0; color: var(--muted); }
.article-shell > article, .article-shell > .page-nav, .archive { width: min(100%, 46rem); margin-inline: auto; }
.page-nav { margin-block: .9rem 0; }
.back { display: inline-flex; align-items: center; gap: .46rem; min-height: 2.75rem; }
.back::before {
  content: "";
  width: .43rem;
  height: .43rem;
  border-bottom: 1px solid;
  border-left: 1px solid;
  transform: rotate(45deg);
}
.article-header {
  padding: clamp(1.5rem, 6vw, 3.9rem) 0 clamp(1.15rem, 4vw, 2rem);
  border-bottom: 1px solid var(--line);
  margin-bottom: clamp(1.3rem, 4vw, 2.25rem);
}
.article-header time { color: var(--accent); }
.article-header h1 { font-size: clamp(2.5rem, 8.5vw, 5.4rem); }
.article-header p { color: var(--muted); margin: 1rem 0 0; }
.story { display: flow-root; }
.story p, .notes li { white-space: pre-wrap; }
.story p { margin: 0 0 .5rem; }
.story blockquote {
  margin: 1.2rem 0;
  border-inline-start: .2rem solid var(--accent);
  background: var(--canvas);
  padding: .8rem clamp(.85rem, 4vw, 1.55rem);
  font-style: italic;
}
.story blockquote p { margin: 0; }
.align-left { text-align: left; }
.align-center { text-align: center; }
.align-right { text-align: right; }
.align-justify { text-align: justify; }
.blank { height: .9rem; }
figure { clear: both; margin: 1.65rem 0; }
.figure-left, .figure-right { width: min(38%, 15rem); margin: .25rem 0 .75rem; }
.figure-left { float: left; margin-right: 1rem; }
.figure-right { float: right; margin-left: 1rem; }
figure img { display: block; max-width: 100%; height: auto; margin: 0 auto; border-radius: .7rem; }
figcaption { margin-top: .55rem; text-align: center; color: var(--muted); font: .9rem/1.5 var(--label); }
.notes { clear: both; margin-top: 2.45rem; padding-top: 1rem; border-top: 1px solid var(--line); }
.notes ol { padding-inline-start: 1.5rem; font-size: .95rem; }
.notes li + li { margin-top: .55rem; }
:target { outline: 2px solid var(--accent); outline-offset: .2em; }
.archive section {
  display: grid;
  grid-template-columns: minmax(4rem, 20%) minmax(0, 1fr);
  gap: .8rem 1.4rem;
  padding: 1.1rem 0;
  border-bottom: 1px solid var(--line);
}
.archive section h2 { font-size: 1.6rem; color: var(--accent); }
.archive ul { margin: 0; padding-inline-start: 1.2rem; }
.archive li + li { margin-top: .45rem; }
@media (max-width: 46rem) {
  .featured { min-height: 0; align-items: start; }
  .featured .card-media {
    position: relative;
    inset: auto;
    aspect-ratio: 2/1;
    mask-image: linear-gradient(#000 66%, transparent);
  }
  .featured .card-text { width: auto; padding-top: .75rem; }
  .featured h2 { font-size: clamp(2.2rem, 7.5vw, 3.8rem); }
}
@media (max-width: 34rem) {
  .figure-left, .figure-right { float: none; width: auto; margin: 1.15rem 0; }
  .shell { padding-top: .85rem; padding-bottom: 2.5rem; }
}
@media (prefers-reduced-motion: no-preference) {
  @keyframes arrive {
    from { transform: translateY(.65rem); }
    to { transform: translateY(0); }
  }
  .featured, .post-list .card:nth-child(-n + 3) { animation: arrive 360ms ease-out both; }
  .post-list .card:nth-child(2) { animation-delay: 50ms; }
  .post-list .card:nth-child(3) { animation-delay: 100ms; }
  .card { transition: border-color 180ms ease, box-shadow 230ms ease; }
  .cover, .story-link::after { transition: transform 390ms cubic-bezier(.2,.7,.25,1); }
  .card:focus-within .cover { transform: scale(1.045); }
  .card:focus-within .story-link::after { transform: translateX(.2rem); }
}
@media (hover: hover) and (prefers-reduced-motion: no-preference) {
  .card:hover .cover { transform: scale(1.045); }
  .card:hover .story-link::after { transform: translateX(.2rem); }
}
"""
